# frozen_string_literal: true

module UI
  module Authentication
    class Page < Base
      def initialize(title:, description: nil, status: nil, back: nil)
        @title = title
        @description = description
        @status = status
        @back = back
      end

      def view_template(&content)
        raise ArgumentError, "Authentication page requires content" unless content

        AuthShell(aria: { label: @title }) do
          header(data: { ui: "authentication-brand" }) do
            a(href: root_path) { strong { product_name } }
          end
          Card do |card|
            card.title(@title, level: 1)
            card.description(@description) if @description.present?
            card.body do
              Flex(dir: :col, gap: 4, align: :stretch) do
                render_status if @status
                render(content)
              end
            end
            if @back
              card.divider
              card.footer do
                Button(@back.fetch(:label), href: @back.fetch(:href))
              end
            end
          end
        end
      end

      private
        def product_name
          Rails.application.class.module_parent_name.titleize
        end

        def render_status
          Alert(variant: @status.fetch(:variant)) do |alert|
            alert.icon NitroKit::Icon.new(@status.fetch(:icon)) if @status[:icon]
            alert.title(@status.fetch(:title))
            alert.description(@status[:description]) if @status[:description]
          end
        end
    end
  end
end
