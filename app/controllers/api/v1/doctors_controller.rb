# app/controllers/api/v1/doctors_controller.rb
module Api
  module V1
    class DoctorsController < ApplicationController
      skip_before_action :authenticate_request, only: [:index, :show, :available]
      before_action :set_doctor, only: [:show, :update]

      # GET /api/v1/doctors
      def index
        doctors = Doctor.includes(:user, :specialty)
        
        # Filter by specialty if provided
        if params[:specialty_id].present?
          doctors = doctors.where(specialty_id: params[:specialty_id])
        end
        
        render json: {
          data: doctors.map { |d| doctor_response(d) }
        }, status: :ok
      end

      # GET /api/v1/doctors/:id
      def show
        render json: {
          data: doctor_response(@doctor)
        }, status: :ok
      end

      # POST /api/v1/doctors
      def create
        return render_unauthorized unless current_user
        authorize Doctor
        
        user = User.new(user_params.merge(role: 'DOCTOR'))
        doctor = user.build_doctor(doctor_params)
        
        # Validate both user and doctor before saving
        user_valid = user.valid?
        doctor_valid = doctor.valid?
        
        if user_valid && doctor_valid
          ActiveRecord::Base.transaction do
            user.save!
            render json: {
              data: doctor_response(doctor),
              message: 'Doctor created successfully'
            }, status: :created
          end
        else
          # Collect errors from both user and doctor
          errors = user.errors.full_messages + doctor.errors.full_messages
          
          render json: {
            errors: errors.uniq,
            message: 'Doctor creation failed'
          }, status: :unprocessable_entity
        end
      end

      # PATCH /api/v1/doctors/:id
      def update
        authorize @doctor
        
        if @doctor.update(doctor_params)
          render json: {
            data: doctor_response(@doctor),
            message: 'Doctor updated successfully'
          }, status: :ok
        else
          render_error(@doctor, message: 'Doctor update failed')
        end
      end

      # GET /api/v1/doctors/available
      def available
        unless params[:date].present?
          render json: {
            errors: ['Date parameter is required'],
            message: 'Validation failed'
          }, status: :unprocessable_entity
          return
        end
        
        doctors = Doctor.includes(:user, :specialty)
        
        # Filter by specialty if provided
        if params[:specialty_id].present?
          doctors = doctors.where(specialty_id: params[:specialty_id])
        end
        
        # Note: Actual availability logic would require comparing appointment schedules
        # For now, returning all doctors (business logic: doctors manage their own schedules)
        
        render json: {
          data: doctors.map { |d| doctor_response(d) },
          date: params[:date]
        }, status: :ok
      end

      private

      def set_doctor
        @doctor = Doctor.includes(:user, :specialty).find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: {
          errors: ['Doctor not found'],
          message: 'Resource not found'
        }, status: :not_found
      end

      def user_params
        params.require(:user).permit(:email, :password, :password_confirmation, :full_name)
      end

      def doctor_params
        params.require(:doctor).permit(:specialty_id, :bio, :room_number)
      end

      def doctor_response(doctor)
        response = {
          id: doctor.id,
          specialty_id: doctor.specialty_id,
          bio: doctor.bio,
          room_number: doctor.room_number,
          user: {
            id: doctor.user.id,
            email: doctor.user.email,
            full_name: doctor.user.full_name
          },
          created_at: doctor.created_at,
          updated_at: doctor.updated_at
        }
        
        if doctor.specialty.present?
          response[:specialty] = {
            id: doctor.specialty.id,
            name: doctor.specialty.name,
            description: doctor.specialty.description
          }
        end
        
        response
      end
    end
  end
end
