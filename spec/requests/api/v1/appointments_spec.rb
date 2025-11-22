# spec/requests/api/v1/appointments_spec.rb
require 'rails_helper'

RSpec.describe 'Api::V1::Appointments', type: :request do
  # User fixtures
  let(:admin_user) { create(:user, :admin) }
  let(:patient_user) { create(:user, :patient) }
  let(:another_patient_user) { create(:user, :patient) }
  let(:doctor_user) { create(:user, :doctor) }
  let(:another_doctor_user) { create(:user, :doctor) }
  
  # Model fixtures
  let(:patient) { patient_user.patient }
  let(:another_patient) { another_patient_user.patient }
  let(:doctor) { doctor_user.doctor }
  let(:another_doctor) { another_doctor_user.doctor }
  
  let(:appointment) { create(:appointment, :future, :pending, patient: patient, doctor: doctor) }
  let(:another_appointment) { create(:appointment, :future, :confirmed, patient: another_patient, doctor: doctor) }

  describe 'GET /api/v1/appointments' do
    before do
      appointment
      another_appointment
    end

    context 'as patient' do
      it 'returns only their own appointments' do
        get '/api/v1/appointments', headers: auth_headers(patient_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data].size).to eq(1)
        expect(json_response[:data].first[:id]).to eq(appointment.id)
      end

      it 'includes patient, doctor, and specialty details' do
        get '/api/v1/appointments', headers: auth_headers(patient_user)
        
        appointment_data = json_response[:data].first
        expect(appointment_data).to have_key(:patient)
        expect(appointment_data).to have_key(:doctor)
        expect(appointment_data).to have_key(:status)
        expect(appointment_data).to have_key(:scheduled_at)
        expect(appointment_data[:doctor]).to have_key(:specialty)
      end
    end

    context 'as doctor' do
      it 'returns only their assigned appointments' do
        get '/api/v1/appointments', headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data].size).to eq(2)
      end

      it 'does not return other doctors appointments' do
        other_appointment = create(:appointment, :future, patient: patient, doctor: another_doctor)
        
        get '/api/v1/appointments', headers: auth_headers(doctor_user)
        
        appointment_ids = json_response[:data].map { |a| a[:id] }
        expect(appointment_ids).not_to include(other_appointment.id)
      end
    end

    context 'as admin' do
      it 'returns all appointments' do
        get '/api/v1/appointments', headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data].size).to eq(2)
      end
    end

    context 'with status filter' do
      it 'filters by pending status' do
        get '/api/v1/appointments?status=PENDING', headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data].size).to eq(1)
        expect(json_response[:data].first[:status]).to eq('PENDING')
      end

      it 'filters by confirmed status' do
        get '/api/v1/appointments?status=CONFIRMED', headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data].size).to eq(1)
        expect(json_response[:data].first[:status]).to eq('CONFIRMED')
      end
    end

    context 'with date filter' do
      let(:today) { Date.today }
      let(:tomorrow) { Date.tomorrow }
      
      before do
        appointment.update(scheduled_at: today.to_time + 10.hours)
        another_appointment.update(scheduled_at: tomorrow.to_time + 14.hours)
      end

      it 'filters appointments by date' do
        get "/api/v1/appointments?date=#{today}", headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data].size).to eq(1)
      end
    end

    context 'without authentication' do
      it 'returns 401 unauthorized' do
        get '/api/v1/appointments'
        
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/appointments/:id' do
    context 'as patient' do
      it 'returns their own appointment' do
        get "/api/v1/appointments/#{appointment.id}", headers: auth_headers(patient_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data][:id]).to eq(appointment.id)
      end

      it 'returns 403 for other patients appointments' do
        get "/api/v1/appointments/#{another_appointment.id}", headers: auth_headers(patient_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'as doctor' do
      it 'returns their assigned appointment' do
        get "/api/v1/appointments/#{appointment.id}", headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data][:id]).to eq(appointment.id)
      end

      it 'returns 403 for other doctors appointments' do
        other_appointment = create(:appointment, patient: patient, doctor: another_doctor)
        
        get "/api/v1/appointments/#{other_appointment.id}", headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'as admin' do
      it 'returns any appointment' do
        get "/api/v1/appointments/#{appointment.id}", headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data][:id]).to eq(appointment.id)
      end
    end

    it 'returns 404 for non-existent appointment' do
      get "/api/v1/appointments/#{SecureRandom.uuid}", headers: auth_headers(admin_user)
      
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /api/v1/appointments' do
    let(:valid_params) do
      {
        appointment: {
          doctor_id: doctor.id,
          scheduled_at: 2.days.from_now.change(hour: 10, min: 0),
          notes: 'Regular checkup'
        }
      }
    end

    context 'as patient' do
      it 'creates an appointment' do
        expect {
          post '/api/v1/appointments',
               params: valid_params,
               headers: auth_headers(patient_user)
        }.to change(Appointment, :count).by(1)
      end

      it 'returns status 201' do
        post '/api/v1/appointments',
             params: valid_params,
             headers: auth_headers(patient_user)
        
        expect(response).to have_http_status(:created)
      end

      it 'sets status to PENDING by default' do
        post '/api/v1/appointments',
             params: valid_params,
             headers: auth_headers(patient_user)
        
        expect(json_response[:data][:status]).to eq('PENDING')
      end

      it 'associates appointment with the current patient' do
        post '/api/v1/appointments',
             params: valid_params,
             headers: auth_headers(patient_user)
        
        expect(json_response[:data][:patient][:id]).to eq(patient.id)
      end

      context 'with invalid params' do
        it 'returns error for missing doctor_id' do
          invalid_params = valid_params.deep_dup
          invalid_params[:appointment][:doctor_id] = nil
          
          post '/api/v1/appointments',
               params: invalid_params,
               headers: auth_headers(patient_user)
          
          expect(response).to have_http_status(:unprocessable_entity)
          expect(json_response[:errors]).to be_present
        end

        it 'returns error for missing scheduled_at' do
          invalid_params = valid_params.deep_dup
          invalid_params[:appointment][:scheduled_at] = nil
          
          post '/api/v1/appointments',
               params: invalid_params,
               headers: auth_headers(patient_user)
          
          expect(response).to have_http_status(:unprocessable_entity)
          expect(json_response[:errors]).to be_present
        end

        it 'returns error for past date' do
          invalid_params = valid_params.deep_dup
          invalid_params[:appointment][:scheduled_at] = 1.day.ago
          
          post '/api/v1/appointments',
               params: invalid_params,
               headers: auth_headers(patient_user)
          
          expect(response).to have_http_status(:unprocessable_entity)
          expect(json_response[:errors]).to include(/must be in the future/)
        end
      end

      context 'with conflicting appointment' do
        let(:scheduled_time) { 2.days.from_now.change(hour: 14, min: 0) }
        
        before do
          # Create a confirmed appointment
          create(:appointment, :confirmed,
                 doctor: doctor,
                 patient: another_patient,
                 scheduled_at: scheduled_time)
        end

        it 'returns error for overlapping time slot' do
          conflict_params = valid_params.deep_dup
          conflict_params[:appointment][:scheduled_at] = scheduled_time + 15.minutes
          
          post '/api/v1/appointments',
               params: conflict_params,
               headers: auth_headers(patient_user)
          
          expect(response).to have_http_status(:unprocessable_entity)
          expect(json_response[:errors]).to include(/doctor has a conflicting appointment/)
        end

        it 'allows booking if more than 30 minutes apart' do
          non_conflict_params = valid_params.deep_dup
          non_conflict_params[:appointment][:scheduled_at] = scheduled_time + 35.minutes
          
          post '/api/v1/appointments',
               params: non_conflict_params,
               headers: auth_headers(patient_user)
          
          expect(response).to have_http_status(:created)
        end
      end
    end

    context 'as doctor' do
      it 'cannot create appointments' do
        post '/api/v1/appointments',
             params: valid_params,
             headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'as admin' do
      it 'can create appointments for any patient' do
        admin_params = valid_params.deep_dup
        admin_params[:appointment][:patient_id] = another_patient.id
        
        post '/api/v1/appointments',
             params: admin_params,
             headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:created)
        expect(json_response[:data][:patient][:id]).to eq(another_patient.id)
      end
    end

    context 'without authentication' do
      it 'returns 401 unauthorized' do
        post '/api/v1/appointments', params: valid_params
        
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'PATCH /api/v1/appointments/:id' do
    context 'as patient' do
      context 'updating their own appointment' do
        it 'can update notes' do
          patch "/api/v1/appointments/#{appointment.id}",
                params: { appointment: { notes: 'Updated notes' } },
                headers: auth_headers(patient_user)
          
          expect(response).to have_http_status(:ok)
          expect(json_response[:data][:notes]).to eq('Updated notes')
        end

        it 'can cancel their appointment' do
          patch "/api/v1/appointments/#{appointment.id}",
                params: { appointment: { status: 'CANCELLED' } },
                headers: auth_headers(patient_user)
          
          expect(response).to have_http_status(:ok)
          expect(json_response[:data][:status]).to eq('CANCELLED')
        end

        it 'cannot change to CONFIRMED status' do
          patch "/api/v1/appointments/#{appointment.id}",
                params: { appointment: { status: 'CONFIRMED' } },
                headers: auth_headers(patient_user)
          
          expect(response).to have_http_status(:ok)
          # Status should remain PENDING (patients can't confirm)
          appointment.reload
          expect(appointment.status).to eq('PENDING')
        end

        it 'cannot update doctor_id' do
          patch "/api/v1/appointments/#{appointment.id}",
                params: { appointment: { doctor_id: another_doctor.id } },
                headers: auth_headers(patient_user)
          
          appointment.reload
          expect(appointment.doctor_id).to eq(doctor.id)
        end
      end

      it 'returns 403 for other patients appointments' do
        patch "/api/v1/appointments/#{another_appointment.id}",
              params: { appointment: { notes: 'Hack attempt' } },
              headers: auth_headers(patient_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'as doctor' do
      it 'can confirm their assigned appointments' do
        patch "/api/v1/appointments/#{appointment.id}",
              params: { appointment: { status: 'CONFIRMED' } },
              headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data][:status]).to eq('CONFIRMED')
      end

      it 'can cancel their assigned appointments' do
        patch "/api/v1/appointments/#{appointment.id}",
              params: { appointment: { status: 'CANCELLED' } },
              headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data][:status]).to eq('CANCELLED')
      end

      it 'can update notes' do
        patch "/api/v1/appointments/#{appointment.id}",
              params: { appointment: { notes: 'Doctor notes added' } },
              headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data][:notes]).to eq('Doctor notes added')
      end

      it 'returns 403 for other doctors appointments' do
        other_appointment = create(:appointment, patient: patient, doctor: another_doctor)
        
        patch "/api/v1/appointments/#{other_appointment.id}",
              params: { appointment: { status: 'CONFIRMED' } },
              headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'as admin' do
      it 'can update any appointment' do
        patch "/api/v1/appointments/#{appointment.id}",
              params: { appointment: { status: 'CONFIRMED' } },
              headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:ok)
        expect(json_response[:data][:status]).to eq('CONFIRMED')
      end
    end

    context 'with conflict detection on reschedule' do
      let(:new_time) { 3.days.from_now.change(hour: 15, min: 0) }
      
      before do
        create(:appointment, :confirmed,
               doctor: doctor,
               patient: another_patient,
               scheduled_at: new_time)
      end

      it 'returns error if rescheduled time conflicts' do
        # Only admins can reschedule appointments (change scheduled_at)
        patch "/api/v1/appointments/#{appointment.id}",
              params: { appointment: { scheduled_at: new_time + 10.minutes } },
              headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:unprocessable_entity)
        expect(json_response[:errors]).to include(/doctor has a conflicting appointment/)
      end
    end
  end

  describe 'DELETE /api/v1/appointments/:id' do
    context 'as patient' do
      it 'can delete their own pending appointment' do
        appointment_id = appointment.id
        
        expect {
          delete "/api/v1/appointments/#{appointment_id}",
                 headers: auth_headers(patient_user)
        }.to change(Appointment, :count).by(-1)
        
        expect(response).to have_http_status(:ok)
      end

      it 'returns 403 for other patients appointments' do
        delete "/api/v1/appointments/#{another_appointment.id}",
               headers: auth_headers(patient_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'as doctor' do
      it 'cannot delete appointments' do
        delete "/api/v1/appointments/#{appointment.id}",
               headers: auth_headers(doctor_user)
        
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'as admin' do
      it 'can delete any appointment' do
        appointment_id = appointment.id
        
        expect {
          delete "/api/v1/appointments/#{appointment_id}",
                 headers: auth_headers(admin_user)
        }.to change(Appointment, :count).by(-1)
        
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
