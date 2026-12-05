# frozen_string_literal: true

module Team::Uploadable
  extend ActiveSupport::Concern

  included do
    has_many :uploads, dependent: :destroy, inverse_of: :team
  end
end
