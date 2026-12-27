# frozen_string_literal: true

require "test_helper"

module ItalianCapCodes
  class ComuneTest < ActiveSupport::TestCase
    test "valid fixture and geography associations" do
      roma = italian_cap_codes_comunes(:roma_00118)
      assert_predicate roma, :valid?
      assert_equal italian_cap_codes_provinces(:roma), roma.province
      assert_equal italian_cap_codes_regions(:lazio), roma.region
    end

    test "validates formats with strict anchors and uniqueness on istat_code + post_code" do
      province = italian_cap_codes_provinces(:roma)

      bad_cap = Comune.new(
        name: "Roma",
        post_code: "118",
        istat_code: "058091",
        fiscal_code: "H501",
        phone_prefix: "06",
        province: province
      )
      assert_not bad_cap.valid?
      assert_predicate bad_cap.errors[:post_code], :any?

      multiline_cap = Comune.new(
        name: "Roma",
        post_code: "00119\n",
        istat_code: "058091",
        fiscal_code: "H501",
        phone_prefix: "06",
        province: province
      )
      assert_not multiline_cap.valid?

      duplicate_pair = Comune.new(
        name: "Roma Duplicate",
        post_code: "00118",
        istat_code: "058091",
        fiscal_code: "H501",
        phone_prefix: "06",
        province: province
      )
      assert_not duplicate_pair.valid?
      assert_includes duplicate_pair.errors[:post_code], "has already been taken"

      campione_prefix = Comune.new(
        name: "Campione d'Italia",
        post_code: "22061",
        istat_code: "013040",
        fiscal_code: "B513",
        phone_prefix: "004191",
        province: italian_cap_codes_provinces(:milano)
      )
      assert_predicate campione_prefix, :valid?
    end

    test "scopes filter by cap, name, province, region, and distinct municipalities" do
      assert_equal [italian_cap_codes_comunes(:roma_00118)], Comune.by_cap(" 00118 ").to_a
      assert_equal [italian_cap_codes_comunes(:roma_00118)], Comune.by_post_code("00118").to_a
      assert_equal 2, Comune.by_name("roma").count
      assert_equal 2, Comune.in_province("rm").count
      assert_equal 2, Comune.in_province(italian_cap_codes_provinces(:roma)).count
      assert_equal 2, Comune.in_region("lom").count
      assert_equal 2, Comune.in_region(italian_cap_codes_regions(:lombardia)).count
      assert_equal 1, Comune.in_province("RM").distinct_municipalities.count
      assert_equal 4, Comune.distinct_municipalities.count
    end

    test "with_geography avoids N+1 queries when traversing province and region" do
      queries = []
      callback = lambda do |_name, _start, _finish, _id, payload|
        next if payload[:name] == "SCHEMA" || payload[:cached]

        queries << payload[:sql]
      end

      ActiveSupport::Notifications.subscribed(callback, "sql.active_record") do
        comunes = Comune.with_geography.to_a
        comunes.each do |comune|
          comune.province.region.short_name
        end
      end

      assert_equal 3, queries.size, "Expected 3 preloaded queries, got #{queries.size}: #{queries.inspect}"
    end
  end
end
