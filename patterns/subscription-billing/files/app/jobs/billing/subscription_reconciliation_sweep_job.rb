# frozen_string_literal: true

class Billing::SubscriptionReconciliationSweepJob < ApplicationJob
  def perform
    Team.where.not(stripe_customer_id: nil).find_each do |team|
      Billing::SubscriptionReconciliationJob.perform_later(team.id)
    end
  end
end
