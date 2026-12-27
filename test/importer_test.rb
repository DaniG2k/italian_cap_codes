# frozen_string_literal: true

require "test_helper"
require "tempfile"

module ItalianCapCodes
  class ImporterTest < ActiveSupport::TestCase
    self.use_transactional_tests = false

    setup do
      Comune.delete_all
      Province.delete_all
      Region.delete_all
    end

    teardown do
      Comune.delete_all
      Province.delete_all
      Region.delete_all
    end

    test "imports full 2026 dataset idempotently while preserving primary keys" do
      queries = 0
      callback = lambda do |_name, _start, _finish, _id, payload|
        next if payload[:name] == "SCHEMA" || payload[:cached] || payload[:sql].start_with?("SAVEPOINT", "RELEASE", "BEGIN", "COMMIT")

        queries += 1
      end

      first_result = nil
      ActiveSupport::Notifications.subscribed(callback, "sql.active_record") do
        first_result = Importer.call
      end

      assert_equal 20, first_result.regions
      assert_equal 110, first_result.provinces
      assert_equal 8457, first_result.comunes
      assert_equal 0, first_result.pruned_comunes
      assert_operator queries, :<, 50, "Expected batched import to run under 50 SQL statements, ran #{queries}"

      assert_equal 20, Region.count
      assert_equal 110, Province.count
      assert_equal 8457, Comune.count
      assert_equal 7894, Comune.distinct.count(:istat_code)

      roma = Comune.find_by!(post_code: "00118")
      assert_equal "Roma", roma.name
      assert_equal "RM", roma.province.short_name
      assert_equal "LAZ", roma.region.short_name

      roma_id_before = roma.id
      cagliari_id_before = Comune.find_by!(post_code: "09121").id

      second_result = Importer.call
      assert_equal first_result, second_result
      assert_equal 8457, Comune.count
      assert_equal roma_id_before, Comune.find_by!(post_code: "00118").id
      assert_equal cagliari_id_before, Comune.find_by!(post_code: "09121").id
    end

    test "does not modify existing data when input file contains malformed rows" do
      valid_file = Tempfile.new(["valid_seed", ".txt"])
      valid_file.write("058091;Roma;RM;Roma;LAZ;Lazio;06;00118;H501\n")
      valid_file.close

      Importer.call(file_path: valid_file.path)
      assert_equal 1, Comune.count

      bad_file = Tempfile.new(["bad_seed", ".txt"])
      bad_file.write("058091;Roma;RM;Roma;LAZ;Lazio;06;00185;H501\n")
      bad_file.write("058091;Roma;RM;Roma;LAZ;Lazio;06;118;H501\n")
      bad_file.close

      error = assert_raises(Importer::InvalidDataError) do
        Importer.call(file_path: bad_file.path)
      end
      assert_match(/Line 2: invalid post_code/, error.message)
      assert_equal ["00118"], Comune.pluck(:post_code)
    ensure
      valid_file&.unlink
      bad_file&.unlink
    end

    test "prunes retired records in child-first order when prune: true" do
      initial = Tempfile.new(["initial_seed", ".txt"])
      initial.write(<<~CSV)
        058091;Roma;RM;Roma;LAZ;Lazio;06;00118;H501
        015146;Milano;MI;Milano;LOM;Lombardia;02;20121;F205
      CSV
      initial.close

      updated = Tempfile.new(["updated_seed", ".txt"])
      updated.write("058091;Roma;RM;Roma;LAZ;Lazio;06;00118;H501\n")
      updated.close

      Importer.call(file_path: initial.path)
      assert_equal 2, Comune.count
      assert_equal 2, Province.count
      assert_equal 2, Region.count

      result = Importer.call(file_path: updated.path, prune: true)
      assert_equal 1, result.pruned_comunes
      assert_equal ["00118"], Comune.pluck(:post_code)
      assert_equal ["RM"], Province.pluck(:short_name)
      assert_equal ["LAZ"], Region.pluck(:short_name)
    ensure
      initial&.unlink
      updated&.unlink
    end

    test "Engine.load_seed runs non-interactively without reading stdin or exiting" do
      original_stdin = $stdin
      $stdin = File.open(File::NULL, "r")
      Engine.load_seed
      assert_equal 8457, Comune.count
    ensure
      $stdin&.close if $stdin != original_stdin
      $stdin = original_stdin
    end
  end
end
