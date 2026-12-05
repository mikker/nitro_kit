# frozen_string_literal: true

class UploadsController < Uploads::BaseController
  rate_limit to: 10, within: 1.minute, by: -> { Current.user&.id || request.remote_ip }, only: :create

  def index
    render UI::Uploads::Index.new(
      uploads: current_team_uploads.includes(file_attachment: :blob).recent_first,
      notice:,
      alert:,
      stream: Current.team,
      context_key: Current.team.id
    )
  end

  def create
    Upload.receive!(team: Current.team, user: Current.user, upload: upload_param)
    redirect_to uploads_path, status: :see_other, notice: "Upload received and queued for processing."
  rescue Upload::MissingFile,
    Upload::FileTooLarge,
    Upload::BlobAlreadyAttached,
    Upload::BlobNotOwned,
    ActiveSupport::MessageVerifier::InvalidSignature => error
    redirect_to uploads_path, status: :see_other, alert: error.message
  rescue ActiveRecord::RecordNotFound
    redirect_to uploads_path,
      status: :see_other,
      alert: "Upload expired or no longer exists. Choose the file again."
  end

  def destroy
    current_team_uploads.find(params[:id]).destroy!
    redirect_to uploads_path, status: :see_other, notice: "Upload removed."
  end

  private
    def upload_param
      params.dig(:upload, :file)
    end
end
