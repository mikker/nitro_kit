# frozen_string_literal: true

# Draw from config/routes.rb with: draw :onboarding
resource :onboarding, only: :show do
  scope module: :onboarding do
    resource :branch, only: :update
    resource :details, only: :update
    resource :invitation_plan, only: :update
    resource :completion, only: :create
  end
end
