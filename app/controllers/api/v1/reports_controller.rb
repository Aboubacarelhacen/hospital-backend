# frozen_string_literal: true

module Api
  module V1
    class ReportsController < ApplicationController
      before_action :require_authentication
      before_action :authorize_admin!

      def daily_summary
        date = parse_date(params[:date])
        return unless date # Error response already rendered by parse_date

        appointments = Appointment.includes(doctor: [:user, :specialty])
                                  .for_date(date)

        render json: {
          data: {
            date: date.to_s,
            total_appointments: appointments.count,
            confirmed_count: appointments.confirmed.count,
            pending_count: appointments.pending.count,
            cancelled_count: appointments.cancelled.count,
            by_specialty: specialty_breakdown(appointments),
            by_doctor: doctor_breakdown(appointments)
          }
        }, status: :ok
      end

      private

      def parse_date(date_param)
        if date_param.blank?
          return Date.today
        end

        Date.parse(date_param)
      rescue ArgumentError
        render json: {
          error: 'Invalid date format. Please use YYYY-MM-DD'
        }, status: :bad_request
        nil
      end

      def authorize_admin!
        unless current_user&.admin?
          render json: {
            error: 'You are not authorized to perform this action'
          }, status: :forbidden
        end
      end

      def specialty_breakdown(appointments)
        appointments.group_by { |a| a.doctor.specialty }
                   .map do |specialty, appts|
          {
            specialty_id: specialty.id,
            specialty_name: specialty.name,
            total: appts.count,
            confirmed: appts.count { |a| a.status == 'CONFIRMED' },
            pending: appts.count { |a| a.status == 'PENDING' },
            cancelled: appts.count { |a| a.status == 'CANCELLED' }
          }
        end
      end

      def doctor_breakdown(appointments)
        appointments.group_by(&:doctor)
                   .map do |doctor, appts|
          {
            doctor_id: doctor.id,
            doctor_name: doctor.user.full_name,
            specialty_name: doctor.specialty.name,
            total: appts.count,
            confirmed: appts.count { |a| a.status == 'CONFIRMED' },
            pending: appts.count { |a| a.status == 'PENDING' },
            cancelled: appts.count { |a| a.status == 'CANCELLED' }
          }
        end
      end
    end
  end
end
