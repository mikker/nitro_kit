require "test_helper"

class SafeReturnNavigationTest < ActionController::TestCase
  tests SessionsController

  test "accepts local destinations and rejects external or looping destinations" do
    assert_equal "/projects?state=active", safe_destination("/projects?state=active")
    assert_nil safe_destination("https://attacker.example/projects")
    assert_nil safe_destination("//attacker.example/projects")
    assert_nil safe_destination(new_session_path)
    assert_nil safe_destination(new_password_reset_path)
  end

  private
    def safe_destination(value)
      @controller.send(:safe_destination, value)
    end
end
