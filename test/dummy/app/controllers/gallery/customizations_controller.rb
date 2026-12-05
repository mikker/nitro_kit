# frozen_string_literal: true

module Gallery
  class CustomizationsController < ApplicationController
    def show
      result = ThemePreset.parse(request.query_parameters)

      render CustomizePage.new(
        preset: result.preset,
        errors: result.errors,
        nonce: content_security_policy_nonce
      )
    end

    # Deterministic brand ramp for the customizer's live preview.
    def brand
      hex = BrandRamp.normalize(params[:color])
      return head :unprocessable_entity unless hex

      expires_in 1.day, public: true
      render json: BrandRamp.new(hex)
    end
  end
end
