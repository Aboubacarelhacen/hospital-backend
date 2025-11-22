Rails.application.routes.draw do
  # Health check endpoint
  get "up" => "rails/health#show", as: :rails_health_check

  # API v1 routes
  namespace :api do
    namespace :v1 do
      # Authentication routes
      post 'auth/register', to: 'auth#register'
      post 'auth/login', to: 'auth#login'
      post 'auth/logout', to: 'auth#logout'

      # Specialties routes
      resources :specialties, only: [:index, :show, :create, :update, :destroy]

      # Doctors routes
      resources :doctors, only: [:index, :show, :create, :update] do
        collection do
          get :available
        end
      end

      # Appointments routes
      resources :appointments, only: [:index, :show, :create, :update, :destroy]

      # Reports routes (admin only)
      namespace :reports do
        get :daily_summary
      end
    end
  end
end
