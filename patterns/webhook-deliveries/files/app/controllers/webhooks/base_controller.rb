# frozen_string_literal: true

class Webhooks::BaseController < ApplicationController
  before_action :authorize_webhook_management

  private
    def authorize_webhook_management
      membership = Current.membership
      authorized = Current.team && Current.user && membership &&
        membership.team_id == Current.team.id &&
        membership.user_id == Current.user.id &&
        membership.manager?
      head :forbidden unless authorized
    end
end
