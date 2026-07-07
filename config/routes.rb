Rails.application.routes.draw do
  devise_for :users, controllers: {
    registrations: "users/registrations"
  }

  root "pages#home"

  resources :companies, only: [:show, :edit, :update]

  resources :documents, only: [:index, :show, :new, :create, :destroy] do
    member do
      get :download_pdf
      get :status
    end
  end

  resources :comparisons, only: [:new, :create]

  # Health check
  get "/up", to: proc { [200, {}, ["OK"]] }

  # Sidekiq Web UI (protected)
  require "sidekiq/web"
  authenticate :user, ->(u) { u.owner? } do
    mount Sidekiq::Web => "/sidekiq"
  end
end
