# frozen_string_literal: true

require "test_helper"

module ItalianCapCodes
  class ProvinceTest < ActiveSupport::TestCase
    test "valid fixture and comuni alias" do
      province = italian_cap_codes_provinces(:roma)
      assert_predicate province, :valid?
      assert_equal italian_cap_codes_regions(:lazio), province.region
      assert_equal province.comunes.pluck(:id), province.comuni.pluck(:id)
    end

    test "requires region and valid unique short_name" do
      orphan = Province.new(full_name: "Orphan", short_name: "ZZ")
      assert_not orphan.valid?
      assert_includes orphan.errors[:region], "must exist"

      multiline = Province.new(full_name: "Bad", short_name: "TO\n", region: italian_cap_codes_regions(:lazio))
      assert_not multiline.valid?

      duplicate = Province.new(full_name: "Duplicate", short_name: "RM", region: italian_cap_codes_regions(:lazio))
      assert_not duplicate.valid?
      assert_includes duplicate.errors[:short_name], "has already been taken"
    end

    test "scopes by_code and in_region" do
      assert_equal [italian_cap_codes_provinces(:roma)], Province.by_code(" rm ").to_a
      assert_equal %w[BG MI], Province.in_region("lom").order(:short_name).pluck(:short_name)
      assert_equal %w[BG MI], Province.in_region(italian_cap_codes_regions(:lombardia)).order(:short_name).pluck(:short_name)
    end
  end
end
