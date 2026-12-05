# Draw this file from config/routes.rb with:
#   draw :authentication
#
# Also add :token, :password, :password_confirmation, and :email_address to
# config.filter_parameters.

resource :session, only: %i[new create destroy]
resource :password_reset, only: %i[new create]
resources :passwords, param: :token, only: %i[edit update]
resource :verification_email, only: %i[new create]
resources :email_verifications, param: :token, only: %i[show update]
