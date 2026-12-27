# frozen_string_literal: true

require_relative "lib/italian_cap_codes/version"

Gem::Specification.new do |s|
  s.name        = "italian_cap_codes"
  s.version     = ItalianCapCodes::VERSION
  s.authors     = ["Daniele Pestilli"]
  s.email       = ["byakugan.87@gmail.com"]
  s.homepage    = "https://github.com/DaniG2k/italian_cap_codes"
  s.summary     = "Rails engine providing Italian regions, provinces, municipalities, and CAP postal codes"
  s.description = "A lightweight Rails engine bundling Active Record models, migrations, scopes, and an idempotent importer " \
                  "for Italian regions, provinces, municipalities (comuni), ISTAT/cadastral codes, phone prefixes, and CAP postal codes."
  s.license     = "MIT"

  s.required_ruby_version = ">= 3.3"

  s.metadata = {
    "source_code_uri" => s.homepage,
    "changelog_uri" => "#{s.homepage}/blob/master/CHANGELOG.md",
    "bug_tracker_uri" => "#{s.homepage}/issues",
    "rubygems_mfa_required" => "true"
  }

  s.files = Dir["{app,db,lib}/**/*", "CHANGELOG.md", "MIT-LICENSE", "README.md"]

  s.add_dependency "activerecord", ">= 8.0", "< 9.0"
  s.add_dependency "csv", ">= 3.3"
  s.add_dependency "railties", ">= 8.0", "< 9.0"
end
