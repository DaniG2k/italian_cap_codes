# frozen_string_literal: true

require "test_helper"

class ItalianCapCodesTest < ActiveSupport::TestCase
  test "exposes version and engine" do
    assert_kind_of Module, ItalianCapCodes
    assert_match(/\A\d+\.\d+\.\d+\z/, ItalianCapCodes::VERSION)
    assert_equal ItalianCapCodes, ItalianCapCodes::Engine.railtie_namespace
  end
end
