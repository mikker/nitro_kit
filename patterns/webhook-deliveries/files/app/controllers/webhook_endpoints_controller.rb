# frozen_string_literal: true

class WebhookEndpointsController < Webhooks::BaseController
  before_action :set_endpoint, only: %i[show edit update destroy]

  def index
    @endpoints = Current.team.webhook_endpoints.alphabetically
    @deliveries = Current.team.webhook_deliveries.includes(:endpoint, :event).recent_first.limit(20)
  end

  def show
    @deliveries = @endpoint.deliveries.includes(:event).recent_first.limit(50)
  end

  def new
    @endpoint = Current.team.webhook_endpoints.new(enabled: true, event_types: Webhook::Event::TYPES)
  end

  def create
    @endpoint = Current.team.webhook_endpoints.new(endpoint_params.merge(creator: Current.user))
    @endpoint.assign_new_secret
    token = Webhook::Endpoint.transaction do
      if @endpoint.save
        _reveal, issued_token = Webhook::SecretReveal.issue!(endpoint: @endpoint)
        issued_token
      else
        raise ActiveRecord::Rollback
      end
    end
    if token
      protect_revealed_secret
      redirect_to webhook_endpoint_secret_reveal_path(@endpoint, token:), status: :see_other
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @endpoint.update(endpoint_params)
      redirect_to @endpoint, notice: "Webhook endpoint updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @endpoint.destroy!
    redirect_to webhook_endpoints_path, notice: "Webhook endpoint removed.", status: :see_other
  end

  private
    def set_endpoint
      @endpoint = Current.team.webhook_endpoints.find(params[:id])
    end

    def endpoint_params
      params.expect(webhook_endpoint: [ :name, :url, :enabled, event_types: [] ])
    end

    def protect_revealed_secret
      response.set_header("Cache-Control", "no-store")
      response.set_header("Referrer-Policy", "no-referrer")
    end
end
