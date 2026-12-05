# frozen_string_literal: true

module UI
  module Onboarding
    class Show < Base
      def initialize(onboarding, exit_path:)
        @onboarding = onboarding
        @exit_path = exit_path
      end

      def view_template
        render Page.new(
          onboarding: @onboarding,
          title: ::Onboarding::STEP_TITLES.fetch(@onboarding.step),
          exit_path: @exit_path
        ) do
          render step_component
        end
      end

      private
        def step_component
          case @onboarding.step
          when :branch then BranchForm.new(@onboarding)
          when :details then DetailsForm.new(@onboarding)
          when :invitations then InvitationPlanForm.new(@onboarding)
          when :review then Review.new(@onboarding)
          end
        end
    end
  end
end
