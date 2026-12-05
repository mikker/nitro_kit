# frozen_string_literal: true

class Settings::BaseController < ApplicationController
  private
    def render_settings(component, status: :ok)
      render component, status:
    end

    def account_deletion_allowed?
      true
    end
end
