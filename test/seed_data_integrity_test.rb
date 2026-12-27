# frozen_string_literal: true

require "test_helper"
require "csv"
require "digest"
require "json"

module ItalianCapCodes
  class SeedDataIntegrityTest < ActiveSupport::TestCase
    SEED_PATH = Engine.root.join("db/seeds/seed_file.txt")
    METADATA_PATH = Engine.root.join("db/seeds/METADATA.json")

    test "seed file matches metadata checksum and counts with valid canonical formats" do
      content = File.read(SEED_PATH, encoding: "UTF-8")
      metadata = JSON.parse(File.read(METADATA_PATH, encoding: "UTF-8"))

      assert_equal metadata.fetch("seed_file_sha256"), Digest::SHA256.hexdigest(content)

      rows = CSV.parse(content, col_sep: ";")
      assert_equal metadata.dig("counts", "rows"), rows.size
      assert_equal 7894, rows.pluck(0).uniq.size
      assert_equal 110, rows.pluck(2).uniq.size
      assert_equal 20, rows.pluck(4).uniq.size

      pairs = {}
      rows.each_with_index do |row, idx|
        line = idx + 1
        assert_equal 9, row.size, "Line #{line} must have 9 columns"
        assert_match(/\A\d{6}\z/, row[0], "Line #{line} invalid istat_code")
        assert_not_empty row[1], "Line #{line} blank name"
        assert_match(/\A[A-Z]{2}\z/, row[2], "Line #{line} invalid province short_name")
        assert_not_empty row[3], "Line #{line} blank province full_name"
        assert_match(/\A[A-Z]{3}\z/, row[4], "Line #{line} invalid region short_name")
        assert_not_empty row[5], "Line #{line} blank region full_name"
        assert_match(/\A\d{2,6}\z/, row[6], "Line #{line} invalid phone_prefix")
        assert_match(/\A\d{5}\z/, row[7], "Line #{line} invalid post_code")
        assert_match(/\A[A-Z]\d{3}\z/, row[8], "Line #{line} invalid fiscal_code")

        pair = [row[0], row[7]]
        assert_not pairs.key?(pair), "Line #{line} duplicate pair #{pair.inspect}"
        pairs[pair] = true
      end
    end

    test "includes repaired CAPs, 2026 administrative updates, and homonym municipalities" do
      rows = CSV.read(SEED_PATH, col_sep: ";", encoding: "UTF-8")
      by_istat = rows.group_by { |r| r[0] }

      roma_caps = by_istat.fetch("058091").pluck(7)
      assert_includes roma_caps, "00118"
      assert_includes roma_caps, "00185"
      assert_not_includes roma_caps, "00120"

      cagliari_caps = by_istat.fetch("118006").pluck(7)
      assert_includes cagliari_caps, "09121"
      assert_equal "CA", by_istat.fetch("118006").first[2]

      perugia_caps = by_istat.fetch("054039").pluck(7)
      assert_includes perugia_caps, "06121"

      carbonia = by_istat.fetch("119003").first
      assert_equal "Carbonia", carbonia[1]
      assert_equal "CI", carbonia[2]

      sappada = by_istat.fetch("030189").first
      assert_equal "Sappada", sappada[1]
      assert_equal "UD", sappada[2]
      assert_equal "33012", sappada[7]

      assert_equal ["10079"], by_istat.fetch("001316").pluck(7) # Mappano
      assert_equal ["22061"], by_istat.fetch("013040").pluck(7) # Campione d'Italia
      assert_equal %w[36020 36024], by_istat.fetch("024129").pluck(7).sort # Castegnero Nanto (Feb 2026)

      # All 5 official Italian homonym pairs exist
      assert_equal %w[BG LE], rows.select { |r| r[1] == "Castro" }.pluck(2).uniq.sort
      assert_equal %w[CO TN], rows.select { |r| r[1] == "Livo" }.pluck(2).uniq.sort
      assert_equal %w[CO PU], rows.select { |r| r[1] == "Peglio" }.pluck(2).uniq.sort
      assert_equal %w[TN TO], rows.select { |r| r[1] == "Samone" }.pluck(2).uniq.sort
      assert_equal %w[ME OT], rows.select { |r| r[1] == "San Teodoro" }.pluck(2).uniq.sort
    end
  end
end
