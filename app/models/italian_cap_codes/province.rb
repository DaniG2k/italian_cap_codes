# frozen_string_literal: true

module ItalianCapCodes
  class Province < ApplicationRecord
    SHORT_NAME_FORMAT = /\A[A-Z]{2}\z/

    belongs_to :region, optional: false
    has_many :comunes, dependent: :destroy

    alias comuni comunes

    validates :full_name, presence: true
    validates :short_name, presence: true, uniqueness: true, format: { with: SHORT_NAME_FORMAT }

    scope :by_code, ->(code) { where(short_name: code.to_s.strip.upcase) }
    scope :in_region, lambda { |region|
      case region
      when Region
        where(region: region)
      else
        joins(:region).where(italian_cap_codes_regions: { short_name: region.to_s.strip.upcase })
      end
    }
  end
end
