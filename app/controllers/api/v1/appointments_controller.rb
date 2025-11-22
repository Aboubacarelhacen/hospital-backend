# app/controllers/api/v1/appointments_controller.rb
module Api
  module V1
    class AppointmentsController < ApplicationController
      before_action :set_appointment, only: [:show, :update, :destroy]

      # GET /api/v1/appointments
      def index
        return render_unauthorized unless current_user
        
        appointments = scope_appointments_by_role
        
        # Apply filters
        appointments = appointments.where(status: params[:status]) if params[:status].present?
        appointments = appointments.for_date(params[:date]) if params[:date].present?
        
        # Order by scheduled_at
        appointments = appointments.includes(:patient, :doctor, doctor: :specialty).order(scheduled_at: :asc)
        
        render json: {
          data: appointments.map { |a| appointment_response(a) }
        }, status: :ok
      end

      # GET /api/v1/appointments/:id
      def show
        authorize @appointment
        
        render json: {
          data: appointment_response(@appointment)
        }, status: :ok
      end

      # POST /api/v1/appointments
      def create
        return render_unauthorized unless current_user
        
        appointment = build_appointment
        authorize appointment
        
        if appointment.save
          render json: {
            data: appointment_response(appointment),
            message: 'Appointment created successfully'
          }, status: :created
        else
          render json: {
            errors: appointment.errors.full_messages,
            message: 'Appointment creation failed'
          }, status: :unprocessable_entity
        end
      end

      # PATCH /api/v1/appointments/:id
      def update
        authorize @appointment
        
        # Filter params based on role
        filtered_params = filter_update_params
        
        if @appointment.update(filtered_params)
          render json: {
            data: appointment_response(@appointment),
            message: 'Appointment updated successfully'
          }, status: :ok
        else
          render json: {
            errors: @appointment.errors.full_messages,
            message: 'Appointment update failed'
          }, status: :unprocessable_entity
        end
      end

      # DELETE /api/v1/appointments/:id
      def destroy
        authorize @appointment
        
        if @appointment.destroy
          render json: {
            message: 'Appointment deleted successfully'
          }, status: :ok
        else
          render json: {
            errors: @appointment.errors.full_messages,
            message: 'Appointment deletion failed'
          }, status: :unprocessable_entity
        end
      end

      private

      def set_appointment
        @appointment = Appointment.includes(:patient, :doctor, doctor: :specialty).find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: {
          errors: ['Appointment not found'],
          message: 'Resource not found'
        }, status: :not_found
      end

      def scope_appointments_by_role
        case current_user.role
        when 'PATIENT'
          # Patients see only their own appointments
          current_user.patient.appointments
        when 'DOCTOR'
          # Doctors see only their assigned appointments
          current_user.doctor.appointments
        when 'ADMIN'
          # Admins see all appointments
          Appointment.all
        else
          Appointment.none
        end
      end

      def build_appointment
        appointment = Appointment.new(appointment_params)
        
        # Set patient based on role
        if current_user.patient?
          appointment.patient = current_user.patient
        elsif current_user.admin? && params[:appointment][:patient_id].present?
          appointment.patient_id = params[:appointment][:patient_id]
        end
        
        # Set default status
        appointment.status ||= 'PENDING'
        
        appointment
      end

      def filter_update_params
        filtered = appointment_params.dup
        
        # Patients can only update notes and cancel (set to CANCELLED)
        if current_user.patient?
          filtered = filtered.slice(:notes, :status)
          # Prevent patients from setting status to CONFIRMED
          filtered.delete(:status) if filtered[:status] == 'CONFIRMED'
        end
        
        # Doctors can update status and notes, but not change patient/doctor/scheduled_at
        if current_user.doctor?
          filtered = filtered.slice(:status, :notes)
        end
        
        # Admins can update everything (no filtering)
        
        filtered
      end

      def appointment_params
        params.require(:appointment).permit(
          :patient_id,
          :doctor_id,
          :scheduled_at,
          :status,
          :notes
        )
      end

      def appointment_response(appointment)
        {
          id: appointment.id,
          scheduled_at: appointment.scheduled_at,
          status: appointment.status,
          notes: appointment.notes,
          patient: {
            id: appointment.patient.id,
            user: {
              id: appointment.patient.user.id,
              full_name: appointment.patient.user.full_name,
              email: appointment.patient.user.email
            },
            phone: appointment.patient.phone,
            date_of_birth: appointment.patient.date_of_birth
          },
          doctor: {
            id: appointment.doctor.id,
            user: {
              id: appointment.doctor.user.id,
              full_name: appointment.doctor.user.full_name,
              email: appointment.doctor.user.email
            },
            specialty: {
              id: appointment.doctor.specialty.id,
              name: appointment.doctor.specialty.name
            },
            room_number: appointment.doctor.room_number
          },
          created_at: appointment.created_at,
          updated_at: appointment.updated_at
        }
      end
    end
  end
end
