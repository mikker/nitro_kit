# frozen_string_literal: true

class UploadRepairJob < ApplicationJob
  retry_on StandardError, wait: :polynomially_longer, attempts: 5

  def perform
    pending_cutoff = 5.minutes.ago
    processing_cutoff = 30.minutes.ago

    Upload.pending.where(updated_at: ...pending_cutoff).find_each do |upload|
      upload.repair!(expected_status: "pending", stale_before: pending_cutoff)
    end
    Upload.processing.where(processing_started_at: ...processing_cutoff).find_each do |upload|
      upload.repair!(expected_status: "processing", stale_before: processing_cutoff)
    end
  end
end
