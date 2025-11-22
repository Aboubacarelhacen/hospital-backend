# spec/requests/api/v1/doctors_spec.rb
require 'rails_helper'

RSpec.describe 'Api::V1::Doctors', type: :request do
  # User fixtures
  let(:admin_user) { create(:user, :admin) }
  let(:patient_user) { create(:user, :patient) }
  let(:doctor_user) { create(:user, :doctor) }
  
  # Model fixtures
  let(:specialty) { create(:specialty, name: 'Cardiology') }
  let(:doctor) { create(:doctor, specialty: specialty) }
  let(:another_doctor) { create(:doctor, specialty: specialty) }

  describe 'GET /api/v1/doctors' do
    before do
      doctor
      another_doctor
    end

    context 'returns all doctors' do
      it 'returns status 200' do
        get '/api/v1/doctors'
        expect(response).to have_http_status(:ok)
      end

      it 'returns all doctors' do
        get '/api/v1/doctors'
        expect(json_response[:data].size).to eq(2)
      end

      it 'includes doctor details with user and specialty' do
        get '/api/v1/doctors'
        doctor_data = json_response[:data].first
        
        expect(doctor_data).to have_key(:id)
        expect(doctor_data).to have_key(:bio)
        expect(doctor_data).to have_key(:room_number)
        expect(doctor_data).to have_key(:user)
        expect(doctor_data).to have_key(:specialty)
        
        expect(doctor_data[:user]).to have_key(:full_name)
        expect(doctor_data[:user]).to have_key(:email)
        expect(doctor_data[:specialty]).to have_key(:name)
      end
    end

    context 'with specialty filter' do
      let(:neurology) { create(:specialty, name: 'Neurology') }
      let(:neurologist) { create(:doctor, specialty: neurology) }

      before { neurologist }

      it 'filters doctors by specialty_id' do
        get "/api/v1/doctors?specialty_id=#{neurology.id}"
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data].size).to eq(1)
        expect(json_response[:data].first[:specialty][:name]).to eq('Neurology')
      end
    end

    it 'works without authentication' do
      get '/api/v1/doctors'
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'GET /api/v1/doctors/:id' do
    it 'returns the doctor' do
      get "/api/v1/doctors/#{doctor.id}"
      
      expect(response).to have_http_status(:ok)
      expect(json_response[:data][:id]).to eq(doctor.id)
    end

    it 'includes user and specialty information' do
      get "/api/v1/doctors/#{doctor.id}"
      
      expect(json_response[:data][:user][:full_name]).to eq(doctor.user.full_name)
      expect(json_response[:data][:specialty][:name]).to eq(doctor.specialty.name)
    end

    it 'returns 404 for non-existent doctor' do
      get "/api/v1/doctors/#{SecureRandom.uuid}"
      
      expect(response).to have_http_status(:not_found)
      expect(json_response[:errors]).to include('Doctor not found')
    end

    it 'works without authentication' do
      get "/api/v1/doctors/#{doctor.id}"
      expect(response).to have_http_status(:ok)
    end
  end

  describe 'POST /api/v1/doctors' do
    let(:valid_doctor_params) do
      {
        user: {
          email: 'newdoctor@example.com',
          password: 'Password123',
          password_confirmation: 'Password123',
          full_name: 'Dr. John Smith'
        },
        doctor: {
          specialty_id: specialty.id,
          bio: 'Experienced cardiologist',
          room_number: '301'
        }
      }
    end

    context 'as admin' do
      it 'creates a new doctor with user' do
        admin_user # Create admin user before the expect block
        
        expect {
          post '/api/v1/doctors',
               params: valid_doctor_params,
               headers: auth_headers(admin_user)
        }.to change(Doctor, :count).by(1)
                                    .and change(User, :count).by(1)
      end

      it 'returns status 201' do
        post '/api/v1/doctors',
             params: valid_doctor_params,
             headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:created)
      end

      it 'returns the created doctor' do
        post '/api/v1/doctors',
             params: valid_doctor_params,
             headers: auth_headers(admin_user)
        
        expect(json_response[:data][:user][:email]).to eq('newdoctor@example.com')
        expect(json_response[:data][:specialty][:id]).to eq(specialty.id)
      end

      it 'creates user with DOCTOR role' do
        post '/api/v1/doctors',
             params: valid_doctor_params,
             headers: auth_headers(admin_user)
        
        created_user = User.find_by(email: 'newdoctor@example.com')
        expect(created_user.role).to eq('DOCTOR')
      end

      context 'with invalid params' do
        it 'returns error for missing email' do
          invalid_params = valid_doctor_params.dup
          invalid_params[:user][:email] = nil
          
          post '/api/v1/doctors',
               params: invalid_params,
               headers: auth_headers(admin_user)
          
          expect(response).to have_http_status(:unprocessable_entity)
          expect(json_response[:errors]).to be_present
        end

        it 'returns error for missing specialty' do
          invalid_params = valid_doctor_params.dup
          invalid_params[:doctor][:specialty_id] = nil
          
          post '/api/v1/doctors',
               params: invalid_params,
               headers: auth_headers(admin_user)
          
          expect(response).to have_http_status(:unprocessable_entity)
          expect(json_response[:errors]).to be_present
        end

        it 'returns error for duplicate email' do
          post '/api/v1/doctors',
               params: valid_doctor_params,
               headers: auth_headers(admin_user)
          
          post '/api/v1/doctors',
               params: valid_doctor_params,
               headers: auth_headers(admin_user)
          
          expect(response).to have_http_status(:unprocessable_entity)
          expect(json_response[:errors]).to include('Email has already been taken')
        end
      end
    end

    context 'as patient' do
      it 'returns 403 forbidden' do
        post '/api/v1/doctors',
             params: valid_doctor_params,
             headers: auth_headers(patient_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'as doctor' do
      it 'returns 403 forbidden' do
        post '/api/v1/doctors',
             params: valid_doctor_params,
             headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'without authentication' do
      it 'returns 401 unauthorized' do
        post '/api/v1/doctors', params: valid_doctor_params
        
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'PATCH /api/v1/doctors/:id' do
    let(:update_params) do
      {
        doctor: {
          bio: 'Updated bio',
          room_number: '401'
        }
      }
    end

    context 'as admin' do
      it 'updates the doctor' do
        patch "/api/v1/doctors/#{doctor.id}",
              params: update_params,
              headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data][:bio]).to eq('Updated bio')
        expect(json_response[:data][:room_number]).to eq('401')
      end
    end

    context 'as the doctor themselves' do
      it 'allows doctor to update their own profile' do
        patch "/api/v1/doctors/#{doctor.id}",
              params: update_params,
              headers: auth_headers(doctor.user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data][:bio]).to eq('Updated bio')
      end
    end

    context 'as another doctor' do
      it 'returns 403 forbidden' do
        patch "/api/v1/doctors/#{doctor.id}",
              params: update_params,
              headers: auth_headers(another_doctor.user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'as patient' do
      it 'returns 403 forbidden' do
        patch "/api/v1/doctors/#{doctor.id}",
              params: update_params,
              headers: auth_headers(patient_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe 'GET /api/v1/doctors/available' do
    let(:future_date) { 2.days.from_now.to_date }
    let(:patient) { create(:patient, user: patient_user) }
    
    before do
      # Doctor with no appointments - should be available
      doctor
      
      # Another doctor with a confirmed appointment - should still appear
      # (business logic: doctors manage their own availability)
      another_doctor
      create(:appointment, :confirmed, 
             doctor: another_doctor, 
             patient: patient,
             scheduled_at: future_date.to_time + 10.hours)
    end

    it 'returns all doctors (availability logic TBD)' do
      get "/api/v1/doctors/available?date=#{future_date}"
      
      expect(response).to have_http_status(:ok)
      expect(json_response[:data].size).to be >= 1
    end

    it 'filters by specialty if provided' do
      get "/api/v1/doctors/available?date=#{future_date}&specialty_id=#{specialty.id}"
      
      expect(response).to have_http_status(:ok)
      expect(json_response[:data]).to all(include(specialty: include(id: specialty.id)))
    end

    it 'requires date parameter' do
      get '/api/v1/doctors/available'
      
      expect(response).to have_http_status(:unprocessable_entity)
      expect(json_response[:errors]).to include('Date parameter is required')
    end

    it 'works without authentication' do
      get "/api/v1/doctors/available?date=#{future_date}"
      expect(response).to have_http_status(:ok)
    end
  end
end
