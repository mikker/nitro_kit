# frozen_string_literal: true

class WebhookEndpoints::SecretsController < Webhooks::BaseController
  before_action :set_endpoint
  rate_limit to: 5, within: 1.hour, only: :create

  def new
  end

  def create
    token = @endpoint.with_lock do
      @endpoint.rotate_secret!
      _reveal, issued_token = Webhook::SecretReveal.issue!(endpoint: @endpoint)
      issued_token
    end
    protect_revealed_secret
    redirect_to webhook_endpoint_secret_reveal_path(@endpoint, token:), status: :see_other
  end

  def show
    @revealed_secret = Webhook::SecretReveal.consume!(endpoint: @endpoint, token: params[:token])
    @deliveries = @endpoint.deliveries.includes(:event).recent_first.limit(50)
    protect_revealed_secret
    render "webhook_endpoints/show"
  rescue Webhook::SecretReveal::Unavailable => error
    @deliveries = @endpoint.deliveries.includes(:event).recent_first.limit(50)
    flash.now[:alert] = error.message
    protect_revealed_secret
    render "webhook_endpoints/show", status: :gone
  end

  private
    def protect_revealed_secret
    response.set_header("Cache-Control", "no-store")
    response.set_header("Referrer-Policy", "no-referrer")
    end

    def set_endpoint
      @endpoint = Current.team.webhook_endpoints.find(params[:webhook_endpoint_id])
    end
end
