require "test_helper"
require "capybara/rails"
require "selenium/webdriver"
require_relative "system/support/browser_helpers"

# Chrome 158 rejects Capybara 3.40's wildcard `Storage.clearDataForOrigin(origin: "*")`
# when resetting sessions. Clear cookies and the app origin's storage instead, so
# tests that persist preferences in localStorage still start clean.
module ChromeWildcardStorageClearFallback
  private
    def execute_cdp(cmd, params = {})
      super
    rescue Selenium::WebDriver::Error::InvalidArgumentError
      raise unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

      super("Network.clearBrowserCookies")
      if (origin = Capybara.current_session.server&.base_url)
        super(cmd, params.merge(origin: origin))
      end
    end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeWildcardStorageClearFallback)

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  include BrowserHelpers

  BROWSER = ENV.fetch("BROWSER", "chrome").downcase.to_sym
  SUPPORTED_BROWSERS = %i[chrome firefox safari].freeze
  raise ArgumentError, "BROWSER must be one of #{SUPPORTED_BROWSERS.join(", ")}" unless SUPPORTED_BROWSERS.include?(BROWSER)

  driven_by :selenium, using: BROWSER, screen_size: [ 1440, 1200 ] do |options|
    case BROWSER
    when :chrome
      options.add_argument("--headless=new") unless ENV["HEADLESS"] == "false"
      options.add_argument("--no-sandbox")
      options.add_argument("--disable-dev-shm-usage")
      options.add_argument("--disable-background-networking")
      options.logging_prefs = { browser: "ALL" }
    when :firefox
      options.add_argument("-headless") unless ENV["HEADLESS"] == "false"
    end
  end

  setup do
    if BROWSER == :chrome
      browser.execute_cdp("Emulation.clearDeviceMetricsOverride")
      # Headless Chrome otherwise reports document.hasFocus() == false for a
      # backgrounded target and silently drops focus/focusin events.
      browser.execute_cdp("Emulation.setFocusEmulationEnabled", enabled: true)
    end
    resize_viewport(width: 1440, height: 1200)
  end

  Capybara.default_max_wait_time = 5
end
