Rails.application.routes.draw do
  resource :billing, only: :show, controller: "billing" do
    resource :checkout, only: %i[create show], module: :billing
    resource :portal, only: :create, module: :billing
  end

  namespace :webhooks do
    resource :stripe_event, only: :create
  end
end
