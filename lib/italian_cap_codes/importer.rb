# frozen_string_literal: true

require "csv"

module ItalianCapCodes
  class Importer
    class InvalidDataError < StandardError; end

    Result = Data.define(:regions, :provinces, :comunes, :pruned_comunes)

    DEFAULT_BATCH_SIZE = 500

    ISTAT_CODE_FORMAT = /\A\d{6}\z/
    POST_CODE_FORMAT = /\A\d{5}\z/
    FISCAL_CODE_FORMAT = /\A[A-Z]\d{3}\z/
    PROVINCE_SHORT_FORMAT = /\A[A-Z]{2}\z/
    REGION_SHORT_FORMAT = /\A[A-Z]{3}\z/
    PHONE_PREFIX_FORMAT = /\A\d{2,6}\z/

    def self.default_seed_path
      Engine.root.join("db/seeds/seed_file.txt")
    end

    def self.call(file_path: default_seed_path, prune: false, batch_size: DEFAULT_BATCH_SIZE)
      new(file_path: file_path, prune: prune, batch_size: batch_size).call
    end

    def initialize(file_path: self.class.default_seed_path, prune: false, batch_size: DEFAULT_BATCH_SIZE)
      @file_path = file_path
      @prune = prune
      @batch_size = batch_size
    end

    def call
      parsed = parse_and_validate!
      now = Time.current
      pruned_comunes = 0

      ApplicationRecord.transaction do
        region_ids = upsert_regions!(parsed[:regions], now)
        province_ids = upsert_provinces!(parsed[:provinces], region_ids, now)
        upsert_comunes!(parsed[:comunes], province_ids, now)
        pruned_comunes = prune_stale_records!(parsed) if @prune
      end

      Result.new(
        regions: parsed[:regions].size,
        provinces: parsed[:provinces].size,
        comunes: parsed[:comunes].size,
        pruned_comunes: pruned_comunes
      )
    end

    private

    def parse_and_validate!
      raise InvalidDataError, "Seed file not found: #{@file_path}" unless File.exist?(@file_path)

      state = { regions: {}, provinces: {}, comunes: [], seen_pairs: {} }
      line_number = 0

      CSV.foreach(@file_path, col_sep: ";", encoding: "BOM|UTF-8") do |row|
        line_number += 1
        next if row.empty? || row.all? { |cell| cell.nil? || cell.strip.empty? }

        ingest_row!(state, validate_row!(row, line_number), line_number)
      end

      raise InvalidDataError, "Seed file is empty: #{@file_path}" if state[:comunes].empty?

      state
    end

    def ingest_row!(state, record, line_number)
      pair = [record[:istat_code], record[:post_code]]
      raise InvalidDataError, "Line #{line_number}: duplicate (istat_code, post_code) #{pair.inspect}" if state[:seen_pairs][pair]

      state[:seen_pairs][pair] = true
      record_region!(state[:regions], record, line_number)
      record_province!(state[:provinces], record, line_number)
      state[:comunes] << record
    end

    def record_region!(regions, record, line_number)
      short_name = record[:region_short_name]
      full_name = record[:region_full_name]
      existing = regions[short_name]
      raise InvalidDataError, "Line #{line_number}: conflicting region name for #{short_name}" if existing && existing != full_name

      regions[short_name] = full_name
    end

    def record_province!(provinces, record, line_number)
      short_name = record[:province_short_name]
      info = { full_name: record[:province_full_name], region_short_name: record[:region_short_name] }
      existing = provinces[short_name]
      raise InvalidDataError, "Line #{line_number}: conflicting province metadata for #{short_name}" if existing && existing != info

      provinces[short_name] = info
    end

    def validate_row!(row, line_number)
      raise InvalidDataError, "Line #{line_number}: expected 9 columns, got #{row.size}" unless row.size == 9

      istat_code, name, province_short_name, province_full_name,
        region_short_name, region_full_name, phone_prefix, post_code, fiscal_code = row.map { |v| v.to_s.strip }

      validate_format!(istat_code, ISTAT_CODE_FORMAT, "istat_code", line_number)
      raise InvalidDataError, "Line #{line_number}: blank name" if name.empty?

      validate_format!(province_short_name, PROVINCE_SHORT_FORMAT, "province_short_name", line_number)
      raise InvalidDataError, "Line #{line_number}: blank province_full_name" if province_full_name.empty?

      validate_format!(region_short_name, REGION_SHORT_FORMAT, "region_short_name", line_number)
      raise InvalidDataError, "Line #{line_number}: blank region_full_name" if region_full_name.empty?

      validate_format!(phone_prefix, PHONE_PREFIX_FORMAT, "phone_prefix", line_number)
      validate_format!(post_code, POST_CODE_FORMAT, "post_code", line_number)
      validate_format!(fiscal_code, FISCAL_CODE_FORMAT, "fiscal_code", line_number)

      {
        istat_code: istat_code, name: name,
        province_short_name: province_short_name, province_full_name: province_full_name,
        region_short_name: region_short_name, region_full_name: region_full_name,
        phone_prefix: phone_prefix, post_code: post_code, fiscal_code: fiscal_code
      }
    end

    def validate_format!(value, pattern, field, line_number)
      return if value.match?(pattern)

      raise InvalidDataError, "Line #{line_number}: invalid #{field} #{value.inspect}"
    end

    def upsert_regions!(regions, now)
      payload = regions.map { |short, full| { short_name: short, full_name: full, created_at: now, updated_at: now } }
      upsert_records!(Region, payload, unique_by: :short_name, update_only: %i[full_name updated_at])
      Region.where(short_name: regions.keys).pluck(:short_name, :id).to_h
    end

    def upsert_provinces!(provinces, region_ids, now)
      payload = provinces.map do |short_name, info|
        {
          short_name: short_name, full_name: info[:full_name],
          region_id: region_ids.fetch(info[:region_short_name]),
          created_at: now, updated_at: now
        }
      end

      upsert_records!(Province, payload, unique_by: :short_name, update_only: %i[full_name region_id updated_at])
      Province.where(short_name: provinces.keys).pluck(:short_name, :id).to_h
    end

    def upsert_comunes!(comunes, province_ids, now)
      comunes.each_slice(@batch_size) do |slice|
        payload = slice.map do |record|
          {
            istat_code: record[:istat_code], post_code: record[:post_code],
            name: record[:name], fiscal_code: record[:fiscal_code],
            phone_prefix: record[:phone_prefix],
            province_id: province_ids.fetch(record[:province_short_name]),
            created_at: now, updated_at: now
          }
        end

        upsert_records!(
          Comune, payload,
          unique_by: %i[istat_code post_code],
          update_only: %i[name fiscal_code phone_prefix province_id updated_at]
        )
      end
    end

    def upsert_records!(model, payload, unique_by:, update_only:)
      options = { update_only: update_only }
      options[:unique_by] = unique_by if model.connection.supports_insert_conflict_target?
      # All rows are strictly validated during preflight parse_and_validate!
      model.upsert_all(payload, **options) # rubocop:disable Rails/SkipsModelValidations
    end

    def prune_stale_records!(parsed)
      valid_pairs = parsed[:seen_pairs]
      stale_comune_ids = Comune.pluck(:id, :istat_code, :post_code).filter_map do |id, istat_code, post_code|
        id unless valid_pairs[[istat_code, post_code]]
      end

      stale_comune_ids.each_slice(@batch_size) { |ids| Comune.where(id: ids).delete_all }
      Province.where.not(short_name: parsed[:provinces].keys).delete_all
      Region.where.not(short_name: parsed[:regions].keys).delete_all

      stale_comune_ids.size
    end
  end
end
