# Draw with: draw :account_settings
namespace :settings do
  root to: redirect("/settings/profile")
  resource :profile, only: %i[show update]
  resource :security, only: %i[show update]
  resource :preferences, only: %i[show update]
  resources :sessions, only: %i[index destroy]
  resource :other_sessions, only: :destroy
  resource :account_deletion, only: %i[show destroy]
end
