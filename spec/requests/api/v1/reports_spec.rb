# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Api::V1::Reports', type: :request do
  include RequestHelpers

  let(:admin_user) { create(:user, :admin) }
  let(:doctor_user) { create(:user, :doctor) }
  let(:patient_user) { create(:user, :patient) }

  let(:specialty1) { create(:specialty, name: 'Cardiology') }
  let(:specialty2) { create(:specialty, name: 'Dermatology') }
  
  let(:doctor1) { create(:doctor, user: doctor_user, specialty: specialty1) }
  let(:doctor2) { create(:doctor, specialty: specialty2) }
  
  let(:patient1) { create(:patient, user: patient_user) }
  let(:patient2) { create(:patient) }

  let(:report_date) { Date.tomorrow }

  describe 'GET /api/v1/reports/daily_summary' do
    context 'with appointments on the report date' do
      before do
        # Create appointments for the report date (using future dates to pass validation)
        create(:appointment, :confirmed, 
               doctor: doctor1, 
               patient: patient1,
               scheduled_at: report_date.to_time.change(hour: 9, min: 0))
        
        create(:appointment, :confirmed, 
               doctor: doctor1, 
               patient: patient2,
               scheduled_at: report_date.to_time.change(hour: 10, min: 0))
        
        create(:appointment, :pending, 
               doctor: doctor2, 
               patient: patient1,
               scheduled_at: report_date.to_time.change(hour: 11, min: 0))
        
        create(:appointment, :cancelled, 
               doctor: doctor2, 
               patient: patient2,
               scheduled_at: report_date.to_time.change(hour: 14, min: 0))
        
        # Create appointment on different date (should not appear)
        create(:appointment, :confirmed, 
               doctor: doctor1, 
               patient: patient1,
               scheduled_at: (report_date + 1.day).to_time.change(hour: 9, min: 0))
      end

      context 'as admin' do
        it 'returns daily summary with overall statistics' do
          get "/api/v1/reports/daily_summary?date=#{report_date}",
              headers: auth_headers(admin_user)
          
          expect(response).to have_http_status(:ok)
          
          data = json_response[:data]
          expect(data[:date]).to eq(report_date.to_s)
          expect(data[:total_appointments]).to eq(4)
          expect(data[:confirmed_count]).to eq(2)
          expect(data[:pending_count]).to eq(1)
          expect(data[:cancelled_count]).to eq(1)
        end

        it 'includes breakdown by specialty' do
          get "/api/v1/reports/daily_summary?date=#{report_date}",
              headers: auth_headers(admin_user)
          
          expect(response).to have_http_status(:ok)
          
          by_specialty = json_response[:data][:by_specialty]
          expect(by_specialty).to be_an(Array)
          expect(by_specialty.length).to eq(2)
          
          # Check Cardiology (2 confirmed)
          cardiology = by_specialty.find { |s| s[:specialty_name] == 'Cardiology' }
          expect(cardiology[:total]).to eq(2)
          expect(cardiology[:confirmed]).to eq(2)
          expect(cardiology[:pending]).to eq(0)
          expect(cardiology[:cancelled]).to eq(0)
          
          # Check Dermatology (1 pending, 1 cancelled)
          dermatology = by_specialty.find { |s| s[:specialty_name] == 'Dermatology' }
          expect(dermatology[:total]).to eq(2)
          expect(dermatology[:confirmed]).to eq(0)
          expect(dermatology[:pending]).to eq(1)
          expect(dermatology[:cancelled]).to eq(1)
        end

        it 'includes breakdown by doctor' do
          get "/api/v1/reports/daily_summary?date=#{report_date}",
              headers: auth_headers(admin_user)
          
          expect(response).to have_http_status(:ok)
          
          by_doctor = json_response[:data][:by_doctor]
          expect(by_doctor).to be_an(Array)
          expect(by_doctor.length).to eq(2)
          
          # Check doctor1 (2 confirmed)
          doctor1_report = by_doctor.find { |d| d[:doctor_id] == doctor1.id }
          expect(doctor1_report[:doctor_name]).to eq(doctor1.user.full_name)
          expect(doctor1_report[:specialty_name]).to eq('Cardiology')
          expect(doctor1_report[:total]).to eq(2)
          expect(doctor1_report[:confirmed]).to eq(2)
          expect(doctor1_report[:pending]).to eq(0)
          expect(doctor1_report[:cancelled]).to eq(0)
          
          # Check doctor2 (1 pending, 1 cancelled)
          doctor2_report = by_doctor.find { |d| d[:doctor_id] == doctor2.id }
          expect(doctor2_report[:doctor_name]).to eq(doctor2.user.full_name)
          expect(doctor2_report[:specialty_name]).to eq('Dermatology')
          expect(doctor2_report[:total]).to eq(2)
          expect(doctor2_report[:confirmed]).to eq(0)
          expect(doctor2_report[:pending]).to eq(1)
          expect(doctor2_report[:cancelled]).to eq(1)
        end

        it 'returns empty data when no appointments for date' do
          empty_date = Date.today + 10.days
          get "/api/v1/reports/daily_summary?date=#{empty_date}",
              headers: auth_headers(admin_user)
          
          expect(response).to have_http_status(:ok)
          
          data = json_response[:data]
          expect(data[:total_appointments]).to eq(0)
          expect(data[:confirmed_count]).to eq(0)
          expect(data[:pending_count]).to eq(0)
          expect(data[:cancelled_count]).to eq(0)
          expect(data[:by_specialty]).to eq([])
          expect(data[:by_doctor]).to eq([])
        end

        it 'defaults to today when date param is missing' do
          get '/api/v1/reports/daily_summary',
              headers: auth_headers(admin_user)
          
          expect(response).to have_http_status(:ok)
          expect(json_response[:data][:date]).to eq(Date.today.to_s)
        end
      end

      context 'as doctor' do
        it 'returns 403 forbidden' do
          get "/api/v1/reports/daily_summary?date=#{report_date}",
              headers: auth_headers(doctor_user)
          
          expect(response).to have_http_status(:forbidden)
          expect(json_response[:error]).to eq('You are not authorized to perform this action')
        end
      end

      context 'as patient' do
        it 'returns 403 forbidden' do
          get "/api/v1/reports/daily_summary?date=#{report_date}",
              headers: auth_headers(patient_user)
          
          expect(response).to have_http_status(:forbidden)
          expect(json_response[:error]).to eq('You are not authorized to perform this action')
        end
      end

      context 'without authentication' do
        it 'returns 401 unauthorized' do
          get "/api/v1/reports/daily_summary?date=#{report_date}"
          
          expect(response).to have_http_status(:unauthorized)
        end
      end
    end

    context 'with invalid date format' do
      it 'returns 400 bad request' do
        get '/api/v1/reports/daily_summary?date=invalid-date',
            headers: auth_headers(admin_user)
        
        expect(response).to have_http_status(:bad_request)
        expect(json_response[:error]).to include('Invalid date format')
      end
    end
  end
end
