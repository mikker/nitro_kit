# frozen_string_literal: true

resources :webhook_endpoints, path: "webhooks" do
  resource :secret, only: %i[new create], module: :webhook_endpoints
  get "secret-reveal/:token", to: "webhook_endpoints/secrets#show", as: :secret_reveal
end

resources :webhook_deliveries, only: :show do
  resource :replay, only: :create, module: :webhook_deliveries
end
