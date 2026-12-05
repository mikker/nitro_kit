# frozen_string_literal: true

class Uploads::DirectUploadsController < Uploads::BaseController
  InvalidBlobMetadata = Class.new(StandardError)

  rate_limit to: 30, within: 1.minute, by: -> { Current.user&.id || request.remote_ip }

  def create
    blob = ActiveStorage::Blob.create_before_direct_upload!(
      **blob_attributes,
      metadata: upload_metadata
    )
    blob.update!(analyzed: true)

    render json: blob.as_json(root: false).merge(
      signed_id: blob.signed_id(purpose: :file_upload_intake, expires_in: 2.hours),
      direct_upload: {
        url: blob.service_url_for_direct_upload,
        headers: blob.service_headers_for_direct_upload
      }
    )
  rescue ActionController::ParameterMissing, InvalidBlobMetadata => error
    render json: { error: error.message }, status: :unprocessable_entity
  end

  private
    def blob_attributes
      attributes = params.expect(blob: %i[filename byte_size checksum content_type]).to_h.symbolize_keys
      filename = attributes.fetch(:filename).to_s
      checksum = attributes.fetch(:checksum).to_s
      byte_size = Integer(attributes.fetch(:byte_size))
      content_type = attributes.fetch(:content_type)
      raise InvalidBlobMetadata, "Filename is required" if filename.blank?
      raise InvalidBlobMetadata, "Filename is too long" if filename.bytesize > 255
      raise InvalidBlobMetadata, "Checksum is required" if checksum.blank?
      raise InvalidBlobMetadata, "Checksum is invalid" if checksum.bytesize > 128
      raise InvalidBlobMetadata, "File is empty" unless byte_size.positive?
      raise InvalidBlobMetadata, "File is larger than 10 MB" if byte_size > Upload::MAX_BYTES
      unless content_type.in?(Upload::ACCEPTED_CONTENT_TYPES)
        raise InvalidBlobMetadata, "File must be a JPEG or PNG image"
      end

      attributes.merge(filename:, checksum:, byte_size:)
    rescue KeyError, ArgumentError, TypeError => error
      raise InvalidBlobMetadata, error.message
    end

    def upload_metadata
      {
        upload_pattern: "file_uploads",
        upload_team_id: Current.team.id.to_s,
        upload_user_id: Current.user.id.to_s
      }
    end
end
