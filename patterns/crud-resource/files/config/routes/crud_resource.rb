# frozen_string_literal: true

resources :projects do
  resource :archival,
    only: %i[create destroy],
    module: :projects
end
