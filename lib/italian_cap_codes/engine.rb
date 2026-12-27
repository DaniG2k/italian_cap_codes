# frozen_string_literal: true

require "rails"
require "active_record/railtie"

module ItalianCapCodes
  class Engine < ::Rails::Engine
    isolate_namespace ItalianCapCodes
  end
end
