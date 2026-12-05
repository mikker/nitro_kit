# frozen_string_literal: true

module UI
  module AccountSettings
    class Base < Phlex::HTML
      include NitroKit
      include Phlex::Rails::Helpers::FormWith
      include Phlex::Rails::Helpers::Routes

      private
        def add_status(section, message, variant: :success)
          section.status NitroKit::Alert.new(variant:) do |alert|
            alert.title(message)
          end
        end

        def add_errors(section, record)
          section.status NitroKit::Alert.new(variant: :destructive) do |alert|
            alert.title("Check the highlighted fields")
            alert.description(record.errors.full_messages.to_sentence)
          end
        end

        def render_status(message, variant: :success)
          Alert(variant:) do |alert|
            alert.title(message)
          end
        end

        def render_errors(record)
          Alert(variant: :destructive) do |alert|
            alert.title("Check the highlighted fields")
            alert.description(record.errors.full_messages.to_sentence)
          end
        end

        def submit_toolbar(&block)
          Toolbar do |toolbar|
            toolbar.leading(&block)
          end
        end
    end
  end
end
