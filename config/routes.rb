Rails.application.routes.draw do
  # Health check
  get "up" => "rails/health#show", as: :rails_health_check

  # Public pages
  root "pages#home"
  get "showcase" => "showcase#index", as: :showcase
  post "showcase/compile" => "showcase#compile"

  # Auth
  get "signup" => "users#new", as: :signup
  post "signup" => "users#create"
  get "login" => "sessions#new", as: :login
  post "login" => "sessions#create"
  delete "logout" => "sessions#destroy", as: :logout

  # Dashboard + API keys
  get "dashboard" => "dashboard#show", as: :dashboard
  resources :api_keys, only: [:create, :destroy]

  # Billing
  get "billing" => "billing#index", as: :billing
  post "billing/checkout" => "billing#checkout"
  post "billing/portal" => "billing#portal"

  # Webhooks
  post "webhooks/stripe" => "webhooks#stripe"

  # API (v1)
  namespace :api do
    namespace :v1 do
      post "compile" => "compiles#create"
      get "usage" => "compiles#usage"
    end
  end
end
