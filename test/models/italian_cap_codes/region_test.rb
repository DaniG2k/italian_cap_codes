# frozen_string_literal: true

require "test_helper"

module ItalianCapCodes
  class RegionTest < ActiveSupport::TestCase
    test "valid fixture" do
      region = italian_cap_codes_regions(:lazio)
      assert_predicate region, :valid?
      assert_equal 1, region.provinces.count
      assert_equal 2, region.comunes.count
      assert_equal region.comunes.pluck(:id), region.comuni.pluck(:id)
    end

    test "validates presence, uniqueness, and format of short_name" do
      invalid = Region.new
      assert_not invalid.valid?
      assert_includes invalid.errors[:full_name], "can't be blank"
      assert_includes invalid.errors[:short_name], "can't be blank"

      multiline = Region.new(full_name: "Test", short_name: "TOS\n")
      assert_not multiline.valid?

      duplicate = Region.new(full_name: "Lazio Copy", short_name: "LAZ")
      assert_not duplicate.valid?
      assert_includes duplicate.errors[:short_name], "has already been taken"
    end

    test "by_code normalizes input" do
      assert_equal [italian_cap_codes_regions(:lazio)], Region.by_code(" laz ").to_a
    end
  end
end
