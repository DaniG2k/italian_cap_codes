# frozen_string_literal: true

source "https://rubygems.org"

gemspec

if ENV["RAILS_VERSION"]
  gem "activerecord", ENV["RAILS_VERSION"]
  gem "railties", ENV["RAILS_VERSION"]
end

group :development, :test do
  gem "bundler-audit", ">= 0.9"
  gem "rake", ">= 13.0"
  gem "rubocop", ">= 1.70", require: false
  gem "rubocop-minitest", ">= 0.36", require: false
  gem "rubocop-rails", ">= 2.27", require: false
  gem "sqlite3", ">= 2.1"
end
