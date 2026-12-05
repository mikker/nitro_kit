# frozen_string_literal: true

module Team::Billable
  extend ActiveSupport::Concern

  included do
    has_one :billing_subscription,
      class_name: "Billing::Subscription",
      dependent: :destroy,
      inverse_of: :team
    has_one :billing_checkout,
      class_name: "Billing::Checkout",
      dependent: :destroy,
      inverse_of: :team
  end

  def stripe_customer_id!
    return stripe_customer_id if stripe_customer_id.present?

    with_lock do
      self.stripe_customer_id ||= Stripe::Customer.create(
        {
          name:,
          metadata: { team_id: id }
        },
        { idempotency_key: "billing_customer_#{id}" }
      ).id
      save! if stripe_customer_id_changed?
      stripe_customer_id
    end
  end

  def billing_entitled?
    billing_subscription&.entitled? || false
  end
end
