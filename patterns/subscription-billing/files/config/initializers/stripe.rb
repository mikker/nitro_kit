# frozen_string_literal: true

Stripe.api_key = Rails.application.credentials.dig(:stripe, :api_key) || ENV["STRIPE_API_KEY"]
Stripe.api_version = "2026-04-22.dahlia"
Stripe.max_network_retries = 2

Rails.application.config.x.billing.stripe_webhook_secret =
  Rails.application.credentials.dig(:stripe, :webhook_secret) || ENV["STRIPE_WEBHOOK_SECRET"]

Rails.application.config.x.billing.plans = [
  {
    key: :starter,
    name: "Starter",
    description: "For small teams shipping their first product.",
    price: "$19",
    interval: "month",
    stripe_price_id: Rails.application.credentials.dig(:stripe, :prices, :starter) ||
      ENV["STRIPE_STARTER_PRICE_ID"]
  },
  {
    key: :growth,
    name: "Growth",
    description: "For growing teams that need the full workflow.",
    price: "$49",
    interval: "month",
    stripe_price_id: Rails.application.credentials.dig(:stripe, :prices, :growth) ||
      ENV["STRIPE_GROWTH_PRICE_ID"]
  }
].select { |plan| plan[:stripe_price_id].present? }.freeze
