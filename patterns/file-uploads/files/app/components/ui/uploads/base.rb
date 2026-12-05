# frozen_string_literal: true

module UI
  module Uploads
    class Base < Phlex::HTML
      include NitroKit
      include Phlex::Rails::Helpers::FormWith
      include Phlex::Rails::Helpers::Routes
      include Phlex::Rails::Helpers::TurboStreamFrom

      private
        def status_label(upload)
          upload.status.humanize
        end

        def status_color(upload)
          {
            "pending" => :neutral,
            "processing" => :info,
            "ready" => :success,
            "failed" => :destructive
          }.fetch(upload.status)
        end

        def formatted_size(bytes)
          ActiveSupport::NumberHelper.number_to_human_size(bytes)
        end
    end
  end
end
