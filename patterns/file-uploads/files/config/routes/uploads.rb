post "/rails/active_storage/direct_uploads", to: "uploads/direct_uploads#create"

resources :uploads, only: %i[index create destroy] do
  resource :retry, only: :create, module: :uploads
end
