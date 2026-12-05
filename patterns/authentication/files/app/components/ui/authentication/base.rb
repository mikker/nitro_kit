# frozen_string_literal: true

module UI
  module Authentication
    class Base < Phlex::HTML
      include NitroKit
      include Phlex::Rails::Helpers::FormWith
      include Phlex::Rails::Helpers::Routes
    end
  end
end
