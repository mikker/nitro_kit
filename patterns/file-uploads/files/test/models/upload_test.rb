require "test_helper"
require "base64"
require "stringio"

class UploadTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test "attaches an unused signed blob and queues processing" do
    blob = create_file_blob("workspace.png", "image/png")

    assert_enqueued_with(job: UploadProcessingJob) do
      upload = Upload.receive!(
        team: teams(:analytical_engines),
        user: users(:ada),
        upload: blob.signed_id(purpose: :file_upload_intake)
      )

      assert_predicate upload, :pending?
      assert_predicate upload.file, :attached?
    end
  end

  test "does not let a signed blob be attached twice" do
    blob = create_file_blob("workspace.png", "image/png")
    signed_id = blob.signed_id(purpose: :file_upload_intake)
    Upload.receive!(team: teams(:analytical_engines), user: users(:ada), upload: signed_id)

    assert_raises(Upload::BlobAlreadyAttached) do
      Upload.receive!(team: teams(:analytical_engines), user: users(:ada), upload: signed_id)
    end
  end

  test "only transient processing failures can retry" do
    upload = uploads(:failed_processing)
    assert_enqueued_with(job: UploadProcessingJob) { upload.retry! }
    assert_predicate upload, :pending?

    assert_raises(Upload::NotRetryable) { uploads(:rejected_type).retry! }
  end

  private
    def create_file_blob(filename, content_type)
      ActiveStorage::Blob.create_and_upload!(
        io: StringIO.new(Base64.decode64(file_fixture("workspace.png.base64").read)),
        filename:,
        content_type:,
        metadata: {
          upload_pattern: "file_uploads",
          upload_team_id: teams(:analytical_engines).id.to_s,
          upload_user_id: users(:ada).id.to_s,
          analyzed: true
        }
      )
    end
end
