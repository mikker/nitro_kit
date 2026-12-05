# frozen_string_literal: true

module Team::Onboardable
  extend ActiveSupport::Concern

  included do
    has_one :onboarding, dependent: :destroy
  end

  class_methods do
    def start_onboarding_for!(user:, name: "New workspace")
      transaction do
        create_for!(user:, name:).tap do |team|
          team.create_onboarding!(started_by: user)
        end
      end
    end
  end

  def onboarding_finished?
    onboarding.nil? || onboarding.finished?
  end
end
