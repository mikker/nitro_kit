# frozen_string_literal: true

class UploadBlobCleanupJob < ApplicationJob
  retry_on StandardError, wait: :polynomially_longer, attempts: 5

  def perform
    ActiveStorage::Blob.unattached.where(created_at: ...24.hours.ago).find_each(&:purge_later)
  end
end
