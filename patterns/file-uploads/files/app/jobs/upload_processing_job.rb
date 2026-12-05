# frozen_string_literal: true

class UploadProcessingJob < ApplicationJob
  retry_on StandardError, wait: :polynomially_longer, attempts: 5
  discard_on ActiveRecord::RecordNotFound

  def perform(upload_id)
    Upload.find(upload_id).process!
  end
end
