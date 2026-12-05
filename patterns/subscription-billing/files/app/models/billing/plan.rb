# frozen_string_literal: true

class Billing::Plan
  Definition = Data.define(:key, :name, :description, :price, :interval, :stripe_price_id)

  class << self
    def all
      Rails.application.config.x.billing.plans.map { |attributes| Definition.new(**attributes) }
    end

    def find(key)
      all.find { |plan| plan.key.to_s == key.to_s }
    end

    def find!(key)
      find(key) || raise(ActiveRecord::RecordNotFound, "Unknown billing plan")
    end
  end
end
