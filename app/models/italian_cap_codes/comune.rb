# frozen_string_literal: true

module ItalianCapCodes
  class Comune < ApplicationRecord
    POST_CODE_FORMAT = /\A\d{5}\z/
    ISTAT_CODE_FORMAT = /\A\d{6}\z/
    FISCAL_CODE_FORMAT = /\A[A-Z]\d{3}\z/
    PHONE_PREFIX_FORMAT = /\A\d{2,6}\z/

    belongs_to :province, optional: false
    has_one :region, through: :province

    validates :name, presence: true
    validates :post_code, presence: true,
                          format: { with: POST_CODE_FORMAT },
                          uniqueness: { scope: :istat_code }
    validates :istat_code, presence: true, format: { with: ISTAT_CODE_FORMAT }
    validates :fiscal_code, presence: true, format: { with: FISCAL_CODE_FORMAT }
    validates :phone_prefix, presence: true, format: { with: PHONE_PREFIX_FORMAT }

    scope :by_post_code, ->(post_code) { where(post_code: post_code.to_s.strip) }
    scope :by_name, ->(name) { where(arel_table[:name].lower.eq(name.to_s.strip.downcase)) }
    scope :in_province, lambda { |province|
      case province
      when Province
        where(province: province)
      else
        joins(:province).where(italian_cap_codes_provinces: { short_name: province.to_s.strip.upcase })
      end
    }
    scope :in_region, lambda { |region|
      case region
      when Region
        joins(:province).where(italian_cap_codes_provinces: { region_id: region.id })
      else
        joins(province: :region).where(italian_cap_codes_regions: { short_name: region.to_s.strip.upcase })
      end
    }
    scope :with_geography, -> { preload(province: :region) }
    scope :distinct_municipalities, lambda {
      where(id: unscoped.select("MIN(id)").group(:istat_code))
    }

    class << self
      alias by_cap by_post_code
    end
  end
end
