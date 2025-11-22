# app/controllers/api/v1/auth_controller.rb
module Api
  module V1
    class AuthController < ApplicationController
      skip_before_action :authenticate_request, only: [:register, :login, :logout]

      # POST /api/v1/auth/register
      def register
        user = User.new(user_params)
        user.role = 'PATIENT' # Force patient role for public registration
        patient = nil
        
        ActiveRecord::Base.transaction do
          if user.save
            patient = user.build_patient(patient_params)
            
            if patient.save
              token = JwtConfig.encode(user_id: user.id)
              render json: {
                data: {
                  user: user_response(user),
                  token: token
                },
                message: 'Registration successful'
              }, status: :created
              return
            end
          end
          
          # Transaction will rollback automatically
          raise ActiveRecord::Rollback
        end

        # If we reach here, validation failed
        errors = user.errors.full_messages
        errors += patient.errors.full_messages if patient&.errors&.any?
        
        render json: {
          errors: errors,
          message: 'Registration failed'
        }, status: :unprocessable_entity
      end

      # POST /api/v1/auth/login
      def login
        user = User.find_by('LOWER(email) = ?', params[:email].to_s.downcase)

        if user&.authenticate(params[:password])
          token = JwtConfig.encode(user_id: user.id)
          render json: {
            data: {
              user: user_response(user),
              token: token
            },
            message: 'Login successful'
          }, status: :ok
        else
          render json: {
            errors: ['Invalid email or password'],
            message: 'Authentication failed'
          }, status: :unauthorized
        end
      end

      # POST /api/v1/auth/logout
      def logout
        # For JWT, logout is primarily client-side (remove token)
        # Could implement token blacklist here if needed
        render json: {
          message: 'Logout successful'
        }, status: :ok
      end

      private

      def user_params
        params.require(:user).permit(:email, :password, :password_confirmation, :full_name)
      end

      def patient_params
        params.require(:patient).permit(:phone, :date_of_birth, :gender, :national_id)
      end

      def user_response(user)
        {
          id: user.id,
          email: user.email,
          full_name: user.full_name,
          role: user.role,
          created_at: user.created_at
        }
      end
    end
  end
end
