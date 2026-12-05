# frozen_string_literal: true

class Uploads::RetriesController < Uploads::BaseController
  rate_limit to: 5, within: 1.hour, by: -> { Current.user&.id || request.remote_ip }

  before_action :set_upload

  def create
    @upload.retry!
    redirect_to uploads_path, status: :see_other, notice: "Upload queued for another attempt."
  rescue Upload::NotRetryable => error
    redirect_to uploads_path, status: :see_other, alert: error.message
  end
end
