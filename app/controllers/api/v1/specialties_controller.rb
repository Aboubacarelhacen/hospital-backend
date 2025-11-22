# app/controllers/api/v1/specialties_controller.rb
module Api
  module V1
    class SpecialtiesController < ApplicationController
      skip_before_action :authenticate_request, only: [:index, :show]
      before_action :set_specialty, only: [:show, :update, :destroy]
      before_action :require_authentication, except: [:index, :show]

      # GET /api/v1/specialties
      def index
        specialties = Specialty.all
        render json: {
          data: specialties.map { |s| specialty_response(s) }
        }, status: :ok
      end

      # GET /api/v1/specialties/:id
      def show
        render json: {
          data: specialty_response(@specialty)
        }, status: :ok
      end

      # POST /api/v1/specialties
      def create
        authorize Specialty
        
        specialty = Specialty.new(specialty_params)
        
        if specialty.save
          render json: {
            data: specialty_response(specialty),
            message: 'Specialty created successfully'
          }, status: :created
        else
          render_error(specialty, message: 'Specialty creation failed')
        end
      end

      # PATCH /api/v1/specialties/:id
      def update
        authorize @specialty
        
        if @specialty.update(specialty_params)
          render json: {
            data: specialty_response(@specialty),
            message: 'Specialty updated successfully'
          }, status: :ok
        else
          render_error(@specialty, message: 'Specialty update failed')
        end
      end

      # DELETE /api/v1/specialties/:id
      def destroy
        authorize @specialty
        
        if @specialty.destroy
          render json: {
            message: 'Specialty deleted successfully'
          }, status: :ok
        else
          render json: {
            errors: @specialty.errors.full_messages,
            message: 'Specialty deletion failed'
          }, status: :unprocessable_entity
        end
      end

      private

      def set_specialty
        @specialty = Specialty.find(params[:id])
      rescue ActiveRecord::RecordNotFound
        render json: {
          errors: ['Specialty not found'],
          message: 'Resource not found'
        }, status: :not_found
      end

      def specialty_params
        params.require(:specialty).permit(:name, :description)
      end

      def specialty_response(specialty)
        {
          id: specialty.id,
          name: specialty.name,
          description: specialty.description,
          created_at: specialty.created_at,
          updated_at: specialty.updated_at
        }
      end
    end
  end
end
