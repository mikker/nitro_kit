require "application_system_test_case"
require "base64"
require "tmpdir"

class FileUploadsTest < ApplicationSystemTestCase
  test "selects and removes an image before native multipart submission" do
    sign_in users(:ada)
    visit uploads_path

    Dir.mktmpdir do |directory|
      image = Pathname(directory).join("workspace.png")
      image.binwrite(Base64.decode64(file_fixture("workspace.png.base64").read))

      attach_file "Choose an image", image, make_visible: true
      assert_text "workspace.png"
      assert_text "Ready"

      click_button "Remove workspace.png"
      assert_text "No files selected"
    end
  end

  test "retries a transient processing failure" do
    sign_in users(:ada)
    visit uploads_path

    within("tr", text: "damaged.jpg") { click_button "Retry" }
    assert_text "Upload queued for another attempt."
  end
end
