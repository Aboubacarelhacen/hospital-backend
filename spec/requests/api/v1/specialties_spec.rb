# spec/requests/api/v1/specialties_spec.rb
require 'rails_helper'

RSpec.describe 'Api::V1::Specialties', type: :request do
  let(:admin_user) { create(:user, :admin) }
  let(:patient_user) { create(:user, :patient) }
  let(:admin_headers) { auth_headers(admin_user) }
  let(:patient_headers) { auth_headers(patient_user) }

  describe 'GET /api/v1/specialties' do
    let!(:specialties) { create_list(:specialty, 3) }

    it 'returns all specialties' do
      get '/api/v1/specialties'
      expect(response).to have_http_status(:ok)
      
      json = json_response
      expect(json[:data].length).to eq(3)
    end

    it 'returns specialties without authentication' do
      get '/api/v1/specialties'
      expect(response).to have_http_status(:ok)
    end

    it 'includes specialty details' do
      get '/api/v1/specialties'
      json = json_response
      
      specialty = json[:data].first
      expect(specialty).to have_key(:id)
      expect(specialty).to have_key(:name)
      expect(specialty).to have_key(:description)
    end
  end

  describe 'GET /api/v1/specialties/:id' do
    let(:specialty) { create(:specialty, :cardiology) }

    it 'returns the specialty' do
      get "/api/v1/specialties/#{specialty.id}"
      expect(response).to have_http_status(:ok)
      
      json = json_response
      expect(json[:data][:name]).to eq('Cardiology')
    end

    it 'returns 404 for non-existent specialty' do
      get "/api/v1/specialties/00000000-0000-0000-0000-000000000000"
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST /api/v1/specialties' do
    let(:valid_attributes) do
      {
        specialty: {
          name: 'Neurology',
          description: 'Brain and nervous system specialists'
        }
      }
    end

    context 'as admin' do
      it 'creates a new specialty' do
        expect {
          post '/api/v1/specialties', params: valid_attributes, headers: admin_headers
        }.to change(Specialty, :count).by(1)
      end

      it 'returns status 201' do
        post '/api/v1/specialties', params: valid_attributes, headers: admin_headers
        expect(response).to have_http_status(:created)
      end

      it 'returns the created specialty' do
        post '/api/v1/specialties', params: valid_attributes, headers: admin_headers
        json = json_response
        
        expect(json[:data][:name]).to eq('Neurology')
        expect(json[:message]).to eq('Specialty created successfully')
      end

      it 'returns error for duplicate name' do
        create(:specialty, name: 'Neurology')
        post '/api/v1/specialties', params: valid_attributes, headers: admin_headers
        
        expect(response).to have_http_status(:unprocessable_entity)
        json = json_response
        expect(json[:errors]).to include(/already been taken/i)
      end
    end

    context 'as patient' do
      it 'returns 403 forbidden' do
        post '/api/v1/specialties', params: valid_attributes, headers: patient_headers
        expect(response).to have_http_status(:forbidden)
      end
    end

    context 'without authentication' do
      it 'returns 401 unauthorized' do
        post '/api/v1/specialties', params: valid_attributes
        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'PATCH /api/v1/specialties/:id' do
    let(:specialty) { create(:specialty, name: 'Cardiology') }
    let(:update_attributes) do
      {
        specialty: {
          description: 'Updated description'
        }
      }
    end

    context 'as admin' do
      it 'updates the specialty' do
        patch "/api/v1/specialties/#{specialty.id}", params: update_attributes, headers: admin_headers
        expect(response).to have_http_status(:ok)
        
        json = json_response
        expect(json[:data][:description]).to eq('Updated description')
        expect(json[:message]).to eq('Specialty updated successfully')
      end
    end

    context 'as patient' do
      it 'returns 403 forbidden' do
        patch "/api/v1/specialties/#{specialty.id}", params: update_attributes, headers: patient_headers
        expect(response).to have_http_status(:forbidden)
      end
    end
  end

  describe 'DELETE /api/v1/specialties/:id' do
    let!(:specialty) { create(:specialty) }

    context 'as admin' do
      it 'deletes the specialty' do
        expect {
          delete "/api/v1/specialties/#{specialty.id}", headers: admin_headers
        }.to change(Specialty, :count).by(-1)
      end

      it 'returns status 200' do
        delete "/api/v1/specialties/#{specialty.id}", headers: admin_headers
        expect(response).to have_http_status(:ok)
        
        json = json_response
        expect(json[:message]).to eq('Specialty deleted successfully')
      end

      context 'with associated doctors' do
        let!(:doctor) { create(:doctor, specialty: specialty) }

        it 'returns error and does not delete' do
          expect {
            delete "/api/v1/specialties/#{specialty.id}", headers: admin_headers
          }.not_to change(Specialty, :count)
          
          expect(response).to have_http_status(:unprocessable_entity)
        end
      end
    end

    context 'as patient' do
      it 'returns 403 forbidden' do
        delete "/api/v1/specialties/#{specialty.id}", headers: patient_headers
        expect(response).to have_http_status(:forbidden)
      end
    end
  end
end
