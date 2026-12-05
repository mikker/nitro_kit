# frozen_string_literal: true

class AccountSettings::SessionSummary
  BROWSERS = {
    "Edg/" => "Edge",
    "Chrome/" => "Chrome",
    "Firefox/" => "Firefox",
    "Safari/" => "Safari"
  }.freeze
  PLATFORMS = {
    "iPhone" => "iPhone",
    "iPad" => "iPad",
    "Android" => "Android",
    "Macintosh" => "macOS",
    "Windows" => "Windows",
    "Linux" => "Linux"
  }.freeze

  attr_reader :session, :current_session

  def initialize(session, current_session:)
    @session = session
    @current_session = current_session
  end

  def id = session.id
  def current? = session == current_session
  def ip_address = session.ip_address.presence || "Unknown IP"
  def last_active_at = session.updated_at || session.created_at

  def label
    [ browser, platform ].compact.join(" on ").presence || "Unknown browser"
  end

  private
    def browser
      BROWSERS.find { |token, _| user_agent.include?(token) }&.last
    end

    def platform
      PLATFORMS.find { |token, _| user_agent.include?(token) }&.last
    end

    def user_agent = session.user_agent.to_s
end
