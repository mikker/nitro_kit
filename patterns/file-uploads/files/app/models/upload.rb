# frozen_string_literal: true

require "tempfile"

class Upload < ApplicationRecord
  ACCEPTED_CONTENT_TYPES = %w[image/jpeg image/png].freeze
  MAX_BYTES = 10.megabytes
  MAX_PIXELS = 40_000_000
  AUTOMATIC_ATTEMPTS = 5
  MAX_ATTEMPTS = 8
  VARIANT_PIXELS = [ 48, 320, 640 ].freeze
  FAILURE_CODES = %w[too_large unsupported_type invalid_dimensions too_many_pixels processing_failed].freeze

  RejectedBlob = Class.new(StandardError)
  BlobAlreadyAttached = Class.new(StandardError)
  BlobNotOwned = Class.new(StandardError)
  FileTooLarge = Class.new(StandardError)
  MissingFile = Class.new(StandardError)
  NotRetryable = Class.new(StandardError)

  belongs_to :team, inverse_of: :uploads
  belongs_to :user, optional: true
  has_one_attached :file

  enum :status, {
    pending: "pending",
    processing: "processing",
    ready: "ready",
    failed: "failed"
  }, default: :pending, validate: true

  validates :failure_code, inclusion: { in: FAILURE_CODES }, allow_nil: true
  validate :file_is_attached

  scope :recent_first, -> { order(created_at: :desc) }
  broadcasts_refreshes_to ->(upload) { [ upload.team, :uploads ] }

  class << self
    def receive!(team:, user:, upload:)
      raise MissingFile, "Choose an image to upload" if upload.blank?

      blob = blob_for(upload, team:, user:)
      record = new(team:, user:)

      transaction do
        blob.with_lock do
          if blob.attachments.exists? || blob.metadata["upload_consumed_at"].present?
            raise BlobAlreadyAttached, "This upload has already been used"
          end
          unless owned_blob?(blob, team:, user:)
            raise BlobNotOwned, "This upload does not belong to the current workspace"
          end

          blob.update!(metadata: blob.metadata.merge(upload_consumed_at: Time.current.iso8601))
          record.save!(validate: false)
          record.file.attach(blob)
          record.save!
        end
      end

      UploadProcessingJob.perform_later(record.id)
      record
    rescue
      if blob&.attachments&.none? && owned_blob?(blob, team:, user:)
        blob.purge_later
      end
      raise
    end

    private
      def blob_for(upload, team:, user:)
        if upload.is_a?(String)
          return ActiveStorage::Blob.find_signed!(upload, purpose: :file_upload_intake)
        end
        unless upload.respond_to?(:tempfile) && upload.respond_to?(:original_filename)
          raise MissingFile, "Choose an image to upload"
        end

        upload.tempfile.rewind
        raise MissingFile, "File is empty" unless upload.tempfile.size.positive?
        if upload.tempfile.size > MAX_BYTES
          raise FileTooLarge, "File is larger than 10 MB"
        end
        ActiveStorage::Blob.create_and_upload!(
          io: upload.tempfile,
          filename: upload.original_filename,
          content_type: upload.content_type,
          metadata: upload_metadata(team:, user:),
          identify: false
        ).tap { |blob| blob.update!(analyzed: true) }
      end

      def owned_blob?(blob, team:, user:)
        metadata = blob.metadata
        metadata["upload_pattern"] == "file_uploads" &&
          metadata["upload_team_id"] == team.id.to_s &&
          metadata["upload_user_id"] == user.id.to_s
      end

      def upload_metadata(team:, user:)
        {
          upload_pattern: "file_uploads",
          upload_team_id: team.id.to_s,
          upload_user_id: user.id.to_s
        }
      end
  end

  def process!
    token = SecureRandom.uuid
    claimed = with_lock do
      if attempts_count >= MAX_ATTEMPTS
        if pending? || processable_failure?
          update!(
            status: :failed,
            failure_code: "processing_failed",
            processing_token: nil,
            processing_started_at: nil,
            processed_at: nil
          )
        end
        next false
      end
      next false unless pending? || processable_failure?

      update!(
        status: :processing,
        failure_code: nil,
        processing_token: token,
        processing_started_at: Time.current,
        processed_at: nil,
        attempts_count: attempts_count + 1
      )
      true
    end
    return unless claimed

    inspect_blob!
    file.blob.analyze
    inspect_dimensions!
    process_variant!
    with_lock do
      if processing? && processing_token == token
        update!(
          status: :ready,
          failure_code: nil,
          processing_token: nil,
          processing_started_at: nil,
          processed_at: Time.current
        )
      end
    end
  rescue RejectedBlob => error
    fail_with!(error.message, token:)
  rescue
    fail_with!("processing_failed", token:) if token
    raise
  end

  def retry!
    with_lock do
      unless retryable?
        raise NotRetryable, "Only transient processing failures can be retried"
      end

      update!(
        status: :pending,
        failure_code: nil,
        processing_token: nil,
        processing_started_at: nil,
        processed_at: nil
      )
    end
    UploadProcessingJob.perform_later(id)
  end

  def repair!(expected_status:, stale_before:)
    outcome = with_lock do
      timestamp = pending? ? updated_at : processing_started_at
      next false unless status == expected_status && timestamp && timestamp < stale_before

      if attempts_count >= MAX_ATTEMPTS
        update!(
          status: :failed,
          failure_code: "processing_failed",
          processing_token: nil,
          processing_started_at: nil,
          processed_at: nil
        )
        next :exhausted
      end

      update!(
        status: :pending,
        failure_code: nil,
        processing_token: nil,
        processing_started_at: nil,
        processed_at: nil
      )
      :repaired
    end
    return unless outcome == :repaired

    UploadProcessingJob.perform_later(id)
  end

  def retryable?
    failed? &&
      failure_code == "processing_failed" &&
      attempts_count >= AUTOMATIC_ATTEMPTS &&
      attempts_count < MAX_ATTEMPTS
  end

  def filename = file.filename.to_s
  def byte_size = file.byte_size

  def failure_message
    {
      "too_large" => "The stored image is larger than 10 MB.",
      "unsupported_type" => "The stored file is not a JPEG or PNG image.",
      "invalid_dimensions" => "The image has invalid dimensions.",
      "too_many_pixels" => "The decoded image is too large to process safely.",
      "processing_failed" => processing_failure_message
    }.fetch(failure_code, "The image could not be processed.")
  end

  private
    def inspect_blob!
      actual_size = 0
      detected_type = Tempfile.create([ "upload-inspection", ".bin" ]) do |io|
        io.binmode
        file.blob.download do |chunk|
          actual_size += chunk.bytesize
          raise RejectedBlob, "too_large" if actual_size > MAX_BYTES

          io.write(chunk)
        end
        io.rewind
        Marcel::MimeType.for(io)
      end

      raise RejectedBlob, "unsupported_type" unless detected_type.in?(ACCEPTED_CONTENT_TYPES)

      file.blob.update!(content_type: detected_type, byte_size: actual_size, identified: true)
    end

    def processable_failure?
      failed? && failure_code == "processing_failed" && attempts_count < MAX_ATTEMPTS
    end

    def processing_failure_message
      if attempts_count < AUTOMATIC_ATTEMPTS
        "Image processing failed and will retry automatically."
      elsif retryable?
        "The image could not be processed. Retry, or remove it and upload another file."
      else
        "The image could not be processed after several attempts. Remove it and upload another file."
      end
    end

    def process_variant!
      VARIANT_PIXELS.each do |pixels|
        file.variant(resize_to_limit: [ pixels, pixels ]).processed
      end
    end

    def inspect_dimensions!
      width = file.blob.metadata["width"]
      height = file.blob.metadata["height"]
      unless width.is_a?(Numeric) && width.positive? && height.is_a?(Numeric) && height.positive?
        raise RejectedBlob, "invalid_dimensions"
      end
      raise RejectedBlob, "too_many_pixels" if width * height > MAX_PIXELS
    end

    def fail_with!(code, token: processing_token)
      record = self.class.find_by(id:)
      record&.with_lock do
        if record.processing_token == token
          record.update!(
            status: :failed,
            failure_code: code,
            processing_token: nil,
            processing_started_at: nil,
            processed_at: nil
          )
        end
      end
      reload if self.class.exists?(id)
    end

    def file_is_attached
      errors.add(:file, "must be attached") unless file.attached?
    end
end
