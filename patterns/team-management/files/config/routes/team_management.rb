# frozen_string_literal: true

resources :teams, only: %i[index create] do
  scope module: :teams do
    resources :memberships, only: %i[index edit update destroy]
    resources :invitations, only: %i[new create destroy]
  end
end

get "invitations/:token/accept", to: "invitations/acceptances#show", as: :invitation_acceptance
post "invitations/:token/accept", to: "invitations/acceptances#create"
