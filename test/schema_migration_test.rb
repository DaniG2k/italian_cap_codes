# frozen_string_literal: true

require "test_helper"

module ItalianCapCodes
  class SchemaMigrationTest < ActiveSupport::TestCase
    class LegacyMigrationConnection < ApplicationRecord
      self.abstract_class = true
    end

    test "database enforces unique constraints and foreign keys" do
      roma = italian_cap_codes_comunes(:roma_00118)

      assert_raises(ActiveRecord::RecordNotUnique) do
        Comune.connection.execute(<<~SQL.squish)
          INSERT INTO italian_cap_codes_comunes
            (name, post_code, istat_code, fiscal_code, phone_prefix, province_id, created_at, updated_at)
          VALUES
            ('Roma', '00118', '058091', 'H501', '06', #{roma.province_id}, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
        SQL
      end

      assert_raises(ActiveRecord::InvalidForeignKey) do
        Comune.connection.execute(<<~SQL.squish)
          INSERT INTO italian_cap_codes_comunes
            (name, post_code, istat_code, fiscal_code, phone_prefix, province_id, created_at, updated_at)
          VALUES
            ('Orphan', '99999', '999999', 'Z999', '06', 999999999, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
        SQL
      end
    end

    test "hardening migration pads legacy truncated post_codes on upgrade" do
      migration_file = Engine.root.join("db/migrate/20261228000000_harden_italian_cap_codes_schema.rb")
      require migration_file

      LegacyMigrationConnection.establish_connection(adapter: "sqlite3", database: ":memory:")
      conn = LegacyMigrationConnection.connection

      conn.create_table :italian_cap_codes_regions do |t|
        t.string :full_name
        t.string :short_name
        t.timestamps null: false
      end
      conn.create_table :italian_cap_codes_provinces do |t|
        t.string :full_name
        t.string :short_name
        t.integer :region_id
        t.timestamps null: false
      end
      conn.create_table :italian_cap_codes_comunes do |t|
        t.string :post_code
        t.integer :province_id
        t.string :fiscal_code
        t.string :istat_code
        t.string :name
        t.string :phone_prefix
        t.timestamps null: false
      end

      conn.execute(<<~SQL.squish)
        INSERT INTO italian_cap_codes_regions (id, full_name, short_name, created_at, updated_at)
        VALUES (1, 'Lazio', 'LAZ', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      SQL
      conn.execute(<<~SQL.squish)
        INSERT INTO italian_cap_codes_provinces (id, full_name, short_name, region_id, created_at, updated_at)
        VALUES (1, 'Roma', 'RM', 1, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      SQL
      conn.execute(<<~SQL.squish)
        INSERT INTO italian_cap_codes_comunes
          (id, post_code, province_id, fiscal_code, istat_code, name, phone_prefix, created_at, updated_at)
        VALUES (1, '118', 1, 'H501', '058091', 'Roma', '06', CURRENT_TIMESTAMP, CURRENT_TIMESTAMP)
      SQL

      migration = HardenItalianCapCodesSchema.new
      migration.define_singleton_method(:connection) { conn }
      migration.suppress_messages { migration.migrate(:up) }

      padded = conn.select_value("SELECT post_code FROM italian_cap_codes_comunes WHERE id = 1")
      assert_equal "00118", padded
      assert conn.index_exists?(:italian_cap_codes_comunes, :post_code)
      assert conn.index_exists?(:italian_cap_codes_comunes, %i[istat_code post_code], unique: true)

      migration.suppress_messages { migration.migrate(:down) }
      assert_not conn.index_exists?(:italian_cap_codes_comunes, :post_code)
    ensure
      LegacyMigrationConnection.remove_connection
    end
  end
end
