# frozen_string_literal: true

class Billing::Checkout < ApplicationRecord
  self.table_name = "billing_checkouts"
  PlanConflict = Class.new(StandardError)
  SubscriptionExists = Class.new(StandardError)

  belongs_to :team, inverse_of: :billing_checkout

  validates :plan_key, :stripe_price_id, presence: true

  def self.start!(team:, plan:)
    team.with_lock do
      subscription = Billing::Subscription.find_by(team:)
      raise SubscriptionExists, "Team already has a current subscription" if subscription && !subscription.terminal?

      checkout = find_or_initialize_by(team:)
      if checkout.persisted? && checkout.active? && checkout.expires_at.future?
        raise PlanConflict, "Another plan checkout is already open" if checkout.plan_key != plan.key.to_s

        return checkout
      end

      checkout.update!(
        plan_key: plan.key,
        stripe_price_id: plan.stripe_price_id,
        stripe_session_id: nil,
        stripe_session_url: nil,
        expires_at: 1.hour.from_now,
        active: true
      )
      checkout
    end
  end

  def attach!(stripe_session)
    update!(
      stripe_session_id: stripe_session.id,
      stripe_session_url: stripe_session.url,
      expires_at: Time.zone.at(stripe_session.expires_at)
    )
  end

  def attached?
    stripe_session_id.present? && stripe_session_url.present?
  end

  def attach_stripe_session!
    with_lock do
      attach!(yield) unless attached?
    end
    self
  end

  def complete!
    update!(active: false)
  end
end
