# frozen_string_literal: true

class HardenItalianCapCodesSchema < ActiveRecord::Migration[8.0]
  def up
    pad_truncated_post_codes!

    change_column :italian_cap_codes_provinces, :region_id, :bigint
    change_column :italian_cap_codes_comunes, :province_id, :bigint

    change_column_null :italian_cap_codes_regions, :full_name, false
    change_column_null :italian_cap_codes_regions, :short_name, false

    change_column_null :italian_cap_codes_provinces, :full_name, false
    change_column_null :italian_cap_codes_provinces, :short_name, false
    change_column_null :italian_cap_codes_provinces, :region_id, false

    change_column_null :italian_cap_codes_comunes, :post_code, false
    change_column_null :italian_cap_codes_comunes, :province_id, false
    change_column_null :italian_cap_codes_comunes, :fiscal_code, false
    change_column_null :italian_cap_codes_comunes, :istat_code, false
    change_column_null :italian_cap_codes_comunes, :name, false
    change_column_null :italian_cap_codes_comunes, :phone_prefix, false

    add_foreign_key :italian_cap_codes_provinces, :italian_cap_codes_regions, column: :region_id
    add_foreign_key :italian_cap_codes_comunes, :italian_cap_codes_provinces, column: :province_id

    add_index :italian_cap_codes_regions, :short_name, unique: true
    add_index :italian_cap_codes_provinces, :short_name, unique: true

    add_index :italian_cap_codes_comunes, %i[istat_code post_code],
              unique: true,
              name: "index_italian_cap_codes_comunes_on_istat_and_post_code"
    add_index :italian_cap_codes_comunes, :post_code
    add_index :italian_cap_codes_comunes, :istat_code
    add_index :italian_cap_codes_comunes, :fiscal_code
    add_index :italian_cap_codes_comunes, :name
    add_index :italian_cap_codes_comunes, %i[province_id name]
  end

  def down
    remove_index :italian_cap_codes_comunes, %i[province_id name]
    remove_index :italian_cap_codes_comunes, :name
    remove_index :italian_cap_codes_comunes, :fiscal_code
    remove_index :italian_cap_codes_comunes, :istat_code
    remove_index :italian_cap_codes_comunes, :post_code
    remove_index :italian_cap_codes_comunes, name: "index_italian_cap_codes_comunes_on_istat_and_post_code"

    remove_index :italian_cap_codes_provinces, :short_name
    remove_index :italian_cap_codes_regions, :short_name

    remove_foreign_key :italian_cap_codes_comunes, :italian_cap_codes_provinces, column: :province_id
    remove_foreign_key :italian_cap_codes_provinces, :italian_cap_codes_regions, column: :region_id

    change_column_null :italian_cap_codes_comunes, :phone_prefix, true
    change_column_null :italian_cap_codes_comunes, :name, true
    change_column_null :italian_cap_codes_comunes, :istat_code, true
    change_column_null :italian_cap_codes_comunes, :fiscal_code, true
    change_column_null :italian_cap_codes_comunes, :province_id, true
    change_column_null :italian_cap_codes_comunes, :post_code, true

    change_column_null :italian_cap_codes_provinces, :region_id, true
    change_column_null :italian_cap_codes_provinces, :short_name, true
    change_column_null :italian_cap_codes_provinces, :full_name, true

    change_column_null :italian_cap_codes_regions, :short_name, true
    change_column_null :italian_cap_codes_regions, :full_name, true

    change_column :italian_cap_codes_comunes, :province_id, :integer
    change_column :italian_cap_codes_provinces, :region_id, :integer
  end

  private

  def pad_truncated_post_codes!
    rows = select_all(<<~SQL.squish)
      SELECT id, post_code
      FROM italian_cap_codes_comunes
      WHERE post_code IS NOT NULL AND LENGTH(post_code) < 5
    SQL

    rows.each do |row|
      raw = row["post_code"].to_s.strip
      next unless raw.match?(/\A\d{1,4}\z/)

      padded = raw.rjust(5, "0")
      exec_update(
        "UPDATE italian_cap_codes_comunes SET post_code = #{connection.quote(padded)} WHERE id = #{connection.quote(row["id"])}",
        "Pad truncated post_code"
      )
    end
  end
end
