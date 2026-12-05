# frozen_string_literal: true

class Billing::BaseController < ApplicationController
  before_action :ensure_can_manage_billing

  private
    def ensure_can_manage_billing
      membership = Current.team&.membership_for(Current.user) if Current.user
      head :forbidden unless membership&.manager?
    end

    def render_billing(component, status: :ok)
      response.set_header("Cache-Control", "no-store")
      render component, status:
    end
end
