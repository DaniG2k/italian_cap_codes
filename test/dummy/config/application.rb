# frozen_string_literal: true

require_relative "boot"

require "rails"
require "active_record/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)
require "italian_cap_codes"

module Dummy
  class Application < Rails::Application
    config.root = File.expand_path("..", __dir__)
    config.load_defaults Rails::VERSION::STRING.to_f
    config.eager_load = false
  end
end
