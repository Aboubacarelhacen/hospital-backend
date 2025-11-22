# spec/requests/api/v1/auth_spec.rb
require 'rails_helper'

RSpec.describe 'Api::V1::Auth', type: :request do
  describe 'POST /api/v1/auth/register' do
    let(:valid_attributes) do
      {
        user: {
          email: 'newpatient@example.com',
          password: 'SecurePass123',
          password_confirmation: 'SecurePass123',
          full_name: 'John Doe'
        },
        patient: {
          phone: '+1234567890',
          date_of_birth: '1990-05-15',
          gender: 'MALE',
          national_id: 'A123456789'
        }
      }
    end

    context 'with valid parameters' do
      it 'creates a new user' do
        expect {
          post '/api/v1/auth/register', params: valid_attributes
        }.to change(User, :count).by(1)
      end

      it 'creates a new patient' do
        expect {
          post '/api/v1/auth/register', params: valid_attributes
        }.to change(Patient, :count).by(1)
      end

      it 'returns status 201' do
        post '/api/v1/auth/register', params: valid_attributes
        expect(response).to have_http_status(:created)
      end

      it 'returns user data and JWT token' do
        post '/api/v1/auth/register', params: valid_attributes
        json = JSON.parse(response.body)

        expect(json['data']).to have_key('user')
        expect(json['data']).to have_key('token')
        expect(json['data']['user']['email']).to eq('newpatient@example.com')
        expect(json['data']['user']['role']).to eq('PATIENT')
        expect(json['data']['token']).to be_present
      end

      it 'returns success message' do
        post '/api/v1/auth/register', params: valid_attributes
        json = JSON.parse(response.body)
        expect(json['message']).to eq('Registration successful')
      end
    end

    context 'with invalid user data' do
      it 'returns error for missing email' do
        invalid_attrs = valid_attributes.deep_dup
        invalid_attrs[:user][:email] = ''
        
        post '/api/v1/auth/register', params: invalid_attrs
        expect(response).to have_http_status(:unprocessable_entity)
        
        json = JSON.parse(response.body)
        expect(json['errors']).to be_present
      end

      it 'returns error for duplicate email' do
        create(:user, email: 'existing@example.com')
        invalid_attrs = valid_attributes.deep_dup
        invalid_attrs[:user][:email] = 'existing@example.com'
        
        post '/api/v1/auth/register', params: invalid_attrs
        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'returns error for short password' do
        invalid_attrs = valid_attributes.deep_dup
        invalid_attrs[:user][:password] = '123'
        invalid_attrs[:user][:password_confirmation] = '123'
        
        post '/api/v1/auth/register', params: invalid_attrs
        expect(response).to have_http_status(:unprocessable_entity)
        
        json = JSON.parse(response.body)
        expect(json['errors']).to include(/password/i)
      end

      it 'returns error for password mismatch' do
        invalid_attrs = valid_attributes.deep_dup
        invalid_attrs[:user][:password_confirmation] = 'DifferentPass123'
        
        post '/api/v1/auth/register', params: invalid_attrs
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end

    context 'with invalid patient data' do
      it 'returns error for underage patient' do
        invalid_attrs = valid_attributes.deep_dup
        invalid_attrs[:patient][:date_of_birth] = 10.years.ago.to_date
        
        post '/api/v1/auth/register', params: invalid_attrs
        expect(response).to have_http_status(:unprocessable_entity)
        
        json = JSON.parse(response.body)
        expect(json['errors']).to include(/18 years old/i)
      end

      it 'returns error for missing phone' do
        invalid_attrs = valid_attributes.deep_dup
        invalid_attrs[:patient][:phone] = ''
        
        post '/api/v1/auth/register', params: invalid_attrs
        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe 'POST /api/v1/auth/login' do
    let!(:user) { create(:user, :patient, email: 'patient@example.com', password: 'SecurePass123') }

    context 'with valid credentials' do
      let(:valid_credentials) do
        {
          email: 'patient@example.com',
          password: 'SecurePass123'
        }
      end

      it 'returns status 200' do
        post '/api/v1/auth/login', params: valid_credentials
        expect(response).to have_http_status(:ok)
      end

      it 'returns user data and JWT token' do
        post '/api/v1/auth/login', params: valid_credentials
        json = JSON.parse(response.body)

        expect(json['data']).to have_key('user')
        expect(json['data']).to have_key('token')
        expect(json['data']['user']['email']).to eq('patient@example.com')
        expect(json['data']['user']['role']).to eq('PATIENT')
        expect(json['data']['token']).to be_present
      end

      it 'returns success message' do
        post '/api/v1/auth/login', params: valid_credentials
        json = JSON.parse(response.body)
        expect(json['message']).to eq('Login successful')
      end

      it 'token can be decoded' do
        post '/api/v1/auth/login', params: valid_credentials
        json = JSON.parse(response.body)
        token = json['data']['token']

        decoded = JwtConfig.decode(token)
        expect(decoded['user_id']).to eq(user.id)
      end
    end

    context 'with invalid credentials' do
      it 'returns error for wrong password' do
        post '/api/v1/auth/login', params: { email: 'patient@example.com', password: 'WrongPassword' }
        expect(response).to have_http_status(:unauthorized)
        
        json = JSON.parse(response.body)
        expect(json['errors']).to include('Invalid email or password')
        expect(json['message']).to eq('Authentication failed')
      end

      it 'returns error for non-existent email' do
        post '/api/v1/auth/login', params: { email: 'nonexistent@example.com', password: 'SecurePass123' }
        expect(response).to have_http_status(:unauthorized)
        
        json = JSON.parse(response.body)
        expect(json['errors']).to include('Invalid email or password')
      end

      it 'returns error for missing email' do
        post '/api/v1/auth/login', params: { password: 'SecurePass123' }
        expect(response).to have_http_status(:unauthorized)
      end

      it 'returns error for missing password' do
        post '/api/v1/auth/login', params: { email: 'patient@example.com' }
        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'with case-insensitive email' do
      it 'allows login with uppercase email' do
        post '/api/v1/auth/login', params: { email: 'PATIENT@EXAMPLE.COM', password: 'SecurePass123' }
        expect(response).to have_http_status(:ok)
      end
    end
  end

  describe 'POST /api/v1/auth/logout' do
    let(:user) { create(:user, :patient) }
    let(:token) { JwtConfig.encode(user_id: user.id) }
    let(:headers) { { 'Authorization' => "Bearer #{token}" } }

    it 'returns status 200' do
      post '/api/v1/auth/logout', headers: headers
      expect(response).to have_http_status(:ok)
    end

    it 'returns success message' do
      post '/api/v1/auth/logout', headers: headers
      json = JSON.parse(response.body)
      expect(json['message']).to eq('Logout successful')
    end

    context 'without token' do
      it 'still returns success (client-side logout)' do
        post '/api/v1/auth/logout'
        expect(response).to have_http_status(:ok)
      end
    end
  end
end
