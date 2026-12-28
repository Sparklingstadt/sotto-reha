Rails.application.routes.draw do
  get "up" => "rails/health#show", as: :rails_health_check

  root to: redirect("/calendar", status: 302)

  get "signin" => "sessions#new"
  post "signin" => "password_sessions#create"
  delete "signout" => "sessions#destroy"
  get "auth/github/callback" => "sessions#create"
  get "auth/failure" => "sessions#failure"

  resource :setup, only: %i[show update]
  resource :password, only: %i[show update]

  resources :passkeys, only: :create do
    post :options, on: :collection
  end
  resource :passkey_session, only: :create do
    post :options
  end

  get "calendar" => "calendars#show"
  get "plan" => "plans#show"
  get "trends" => "trends#show"
  get "visit" => "visits#show"
  patch "visit" => "visits#update"

  resources :menus, only: %i[index create destroy]
  resources :records, only: %i[update destroy], param: :date, constraints: { date: /\d{4}-\d{2}-\d{2}/ } do
    patch :appointment, on: :member
  end
end
