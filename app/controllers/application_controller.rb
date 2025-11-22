class ApplicationController < ActionController::API
  include Pundit::Authorization
  
  before_action :authenticate_request
  attr_reader :current_user

  # Pundit authorization error handling
  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  private

  def authenticate_request
    header = request.headers['Authorization']
    header = header.split(' ').last if header
    
    begin
      decoded = JwtConfig.decode(header)
      @current_user = User.find(decoded['user_id']) if decoded
    rescue ActiveRecord::RecordNotFound, JWT::DecodeError
      @current_user = nil
    end
  end

  def require_authentication
    render_unauthorized unless @current_user
  end

  def render_unauthorized
    render json: { 
      errors: ['Authentication required'],
      message: 'Please log in to continue'
    }, status: :unauthorized
  end

  def render_forbidden
    render json: { 
      errors: ['Access denied'],
      message: 'You do not have permission to perform this action'
    }, status: :forbidden
  end

  def render_error(resource, message: 'Operation failed')
    render json: { 
      errors: resource.errors.full_messages,
      message: message
    }, status: :unprocessable_entity
  end

  def user_not_authorized
    render_forbidden
  end
end
