# frozen_string_literal: true

class Uploads::BaseController < ApplicationController
  before_action :require_upload_context

  private
    def require_upload_context
      return if upload_member?

      head :forbidden
    end

    def upload_member?
      return false unless Current.user && Current.team && Current.respond_to?(:membership)

      membership = Current.membership
      membership &&
        membership.user_id == Current.user.id &&
        membership.team_id == Current.team.id
    end

    def current_team_uploads
      Current.team.uploads
    end

    def set_upload
      @upload = current_team_uploads.find(params[:upload_id] || params[:id])
    end
end
