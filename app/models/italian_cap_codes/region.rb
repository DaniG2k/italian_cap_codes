# frozen_string_literal: true

module ItalianCapCodes
  class Region < ApplicationRecord
    SHORT_NAME_FORMAT = /\A[A-Z]{3}\z/

    has_many :provinces, dependent: :destroy
    has_many :comunes, through: :provinces

    alias comuni comunes

    validates :full_name, presence: true
    validates :short_name, presence: true, uniqueness: true, format: { with: SHORT_NAME_FORMAT }

    scope :by_code, ->(code) { where(short_name: code.to_s.strip.upcase) }
  end
end
