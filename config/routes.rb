# frozen_string_literal: true

Rails.application.routes.draw do
  # Render のヘルスチェック用。起動していれば 200 を返す（DB には接続しない）
  get '/up', to: 'rails/health#show', as: :rails_health_check

  get '/login', to: 'sessions#new'
  post '/login', to: 'sessions#create'
  delete '/logout', to: 'sessions#destroy'
  namespace :api do
    namespace :v1 do
      resource :session, only: :create
      resources :tasks, only: %i[show update destroy]
    end
  end
  namespace :admin do
    resources :users do
      get :confirm_destroy
    end
  end
  root to: 'tasks#index'
  resources :tasks do
    get :confirm_destroy
    post :import, on: :collection
  end
end
