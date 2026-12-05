# frozen_string_literal: true

module UI
  module Onboarding
    class Base < Phlex::HTML
      include NitroKit
      include Phlex::Rails::Helpers::FormWith
      include Phlex::Rails::Helpers::Routes
    end
  end
end
