# frozen_string_literal: true

class Billing::Subscription < ApplicationRecord
  self.table_name = "billing_subscriptions"

  ACTIVE_STATUSES = %w[active trialing].freeze
  RECOVERY_STATUSES = %w[past_due unpaid].freeze
  TERMINAL_STATUSES = %w[canceled incomplete_expired].freeze
  STATUSES = %w[incomplete incomplete_expired trialing active past_due canceled unpaid paused].freeze
  ENTITLEMENT_GRACE_PERIOD = 3.days
  MultipleSubscriptions = Class.new(StandardError)

  belongs_to :team, inverse_of: :billing_subscription

  validates :stripe_subscription_id, :stripe_price_id, presence: true
  validates :stripe_subscription_id, uniqueness: true
  validates :status, inclusion: { in: STATUSES }

  class << self
    def reconcile!(team:, stripe_subscription_id: nil)
      team.with_lock do
        candidates = stripe_subscription_id ?
          [ Stripe::Subscription.retrieve(stripe_subscription_id) ] :
          listed_subscriptions(team)
        candidates.select! { |candidate| owned_by?(candidate, team:) }
        return if candidates.empty?

        current = current_candidate(candidates)
        synchronize!(team:, stripe_subscription: current)
      end
    end

    def synchronize!(team:, stripe_subscription:)
      items = stripe_subscription.items.data
      raise ArgumentError, "Stripe subscription must have exactly one Price" unless items.one?

      subscription = team.billing_subscription || team.build_billing_subscription
      if subscription.persisted? &&
          subscription.stripe_subscription_id != stripe_subscription.id &&
          !subscription.terminal?
        return subscription if TERMINAL_STATUSES.include?(stripe_subscription.status)

        raise MultipleSubscriptions, "Team has more than one current Stripe subscription"
      end

      item = items.first
      subscription.update!(
        stripe_subscription_id: stripe_subscription.id,
        stripe_price_id: item.price.id,
        status: stripe_subscription.status,
        current_period_ends_at: Time.zone.at(item.current_period_end),
        cancel_at_period_end: stripe_subscription.cancel_at_period_end
      )
      subscription
    end

    private
      def listed_subscriptions(team)
        Stripe::Subscription.list(
          customer: team.stripe_customer_id,
          status: "all",
          limit: 100
        ).auto_paging_each.to_a
      end

      def owned_by?(stripe_subscription, team:)
        customer = stripe_subscription.customer
        customer_id = customer.respond_to?(:id) ? customer.id : customer
        metadata_team_id = stripe_subscription.metadata["team_id"] || stripe_subscription.metadata[:team_id]

        customer_id == team.stripe_customer_id && metadata_team_id.to_s == team.id.to_s
      end

      def current_candidate(candidates)
        current = candidates.reject { |candidate| TERMINAL_STATUSES.include?(candidate.status) }
        raise MultipleSubscriptions, "Team has more than one current Stripe subscription" if current.many?

        current.first || candidates.max_by(&:created)
      end
  end

  def entitled?
    ACTIVE_STATUSES.include?(status) && plan.present? && paid_through?
  end

  def recovery_required?
    RECOVERY_STATUSES.include?(status)
  end

  def canceling?
    entitled? && cancel_at_period_end?
  end

  def terminal?
    TERMINAL_STATUSES.include?(status)
  end

  def plan
    Billing::Plan.all.find { |candidate| candidate.stripe_price_id == stripe_price_id }
  end

  private
    def paid_through?
      current_period_ends_at.present? && current_period_ends_at >= ENTITLEMENT_GRACE_PERIOD.ago
    end
end
