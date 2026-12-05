# frozen_string_literal: true

module User::AccountConfigurable
  extend ActiveSupport::Concern

  APPEARANCES = %w[system light dark].freeze
  LOCALES = %w[en da de].freeze

  included do
    normalizes :name, with: ->(name) { name.to_s.squish }

    validates :name, presence: true, length: { maximum: 80 }
    validates :time_zone, presence: true, inclusion: { in: ->(_) { ActiveSupport::TimeZone.all.map(&:name) } }
    validates :locale, inclusion: { in: LOCALES }
    validates :appearance, inclusion: { in: APPEARANCES }
    validates :email_notifications, inclusion: { in: [ true, false ] }
  end
end
