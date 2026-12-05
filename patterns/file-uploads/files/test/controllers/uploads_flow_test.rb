require "test_helper"

class UploadsFlowTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper

  setup do
    sign_in users(:ada)
    switch_team teams(:analytical_engines)
  end

  test "creates a team-owned upload from a direct-upload blob" do
    blob = ActiveStorage::Blob.create_before_direct_upload!(
      filename: "workspace.png",
      byte_size: 68,
      checksum: Digest::MD5.base64digest("image bytes"),
      content_type: "image/png",
      metadata: {
        upload_pattern: "file_uploads",
        upload_team_id: teams(:analytical_engines).id.to_s,
        upload_user_id: users(:ada).id.to_s,
        analyzed: true
      }
    )

    assert_difference("teams(:analytical_engines).uploads.count") do
      post uploads_path, params: {
        upload: { file: blob.signed_id(purpose: :file_upload_intake) }
      }
    end

    assert_redirected_to uploads_path
  end

  test "direct upload metadata is authorized bounded and stamped by the server" do
    assert_difference("ActiveStorage::Blob.count") do
      post "/rails/active_storage/direct_uploads", params: {
        blob: {
          filename: "workspace.png",
          byte_size: 68,
          checksum: Digest::MD5.base64digest("image bytes"),
          content_type: "image/png",
          metadata: { upload_team_id: teams(:secondary).id }
        }
      }
    end

    assert_response :success
    assert_equal teams(:analytical_engines).id.to_s, ActiveStorage::Blob.last.metadata["upload_team_id"]
    assert_equal users(:ada).id.to_s, ActiveStorage::Blob.last.metadata["upload_user_id"]
    assert_predicate ActiveStorage::Blob.last, :analyzed?

    assert_no_difference("ActiveStorage::Blob.count") do
      post "/rails/active_storage/direct_uploads", params: {
        blob: {
          filename: "workspace.zip",
          byte_size: 68,
          checksum: Digest::MD5.base64digest("archive bytes"),
          content_type: "application/zip"
        }
      }
    end
    assert_response :unprocessable_entity
  end

  test "never removes another team's upload" do
    assert_raises(ActiveRecord::RecordNotFound) do
      delete upload_path(uploads(:other_team))
    end
  end

  test "returns missing files to a recoverable form" do
    post uploads_path, params: { upload: { file: "" } }

    assert_redirected_to uploads_path
    assert_equal "Choose an image to upload", flash[:alert]
  end
end
