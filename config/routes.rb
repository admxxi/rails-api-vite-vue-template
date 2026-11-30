Rails.application.routes.draw do
  devise_for :users, skip: :all
  get "up" => "rails/health#show", as: :rails_health_check

  namespace :api do
    namespace :v1 do
      devise_scope :user do
        post   "auth/sign_up",  to: "auth/registrations#create"
        post   "auth/sign_in",  to: "auth/sessions#create"
        delete "auth/sign_out", to: "auth/sessions#destroy"
      end

      resource :me, only: %i[show update], controller: "users"
    end
  end
end
