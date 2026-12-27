# ItalianCapCodes

A lightweight Rails engine providing Active Record models, migrations, lookup scopes, and an idempotent importer for Italian regions, provinces, municipalities (*comuni*), ISTAT/cadastral codes, phone prefixes, and CAP postal codes.

## Requirements

* Ruby `>= 3.3` (tested on Ruby 3.3, 3.4, 4.0, and 4.1.0)
* Rails `>= 8.0`, `< 9.0` (`activerecord` and `railties`)

## Installation

Add the gem to your `Gemfile`:

```ruby
gem "italian_cap_codes", github: "DaniG2k/italian_cap_codes"
```

Copy the migrations and migrate:

```bash
bin/rails italian_cap_codes:install:migrations
bin/rails db:migrate
```

Load the seed data from your `db/seeds.rb` (safe to run repeatedly in CI and production deploys; it is non-interactive, transactional, and preserves primary keys):

```ruby
ItalianCapCodes::Engine.load_seed
```

Then run:

```bash
bin/rails db:seed
```

To also remove retired municipalities/provinces/regions after a dataset refresh:

```ruby
ItalianCapCodes::Importer.call(prune: true)
```

## Models & Usage

The engine exposes three namespaced Active Record models:

* `ItalianCapCodes::Region` (`has_many :provinces`, `has_many :comunes`, aliased as `comuni`)
* `ItalianCapCodes::Province` (`belongs_to :region`, `has_many :comunes`, aliased as `comuni`)
* `ItalianCapCodes::Comune` (`belongs_to :province`, `has_one :region, through: :province`)

Because multi-CAP cities (such as Roma, Milano, Napoli, Cagliari, and Perugia) have one row per `(istat_code, post_code)` pair, use `distinct_municipalities` when counting or listing unique municipalities.

```ruby
# Lookup municipalities by 5-digit CAP (with geography preloaded to avoid N+1 queries)
ItalianCapCodes::Comune.by_cap("00185").with_geography.each do |comune|
  puts "#{comune.name} (#{comune.province.short_name}, #{comune.region.full_name})"
end

# Lookup by name, province code, or region code
ItalianCapCodes::Comune.by_name("Sappada").in_province("UD")
ItalianCapCodes::Comune.in_region("SAR").distinct_municipalities.count

# Region and province lookups
ItalianCapCodes::Region.by_code("LAZ").first
ItalianCapCodes::Province.in_region("LOM")
```

## Dataset & Provenance

Metadata for the bundled dataset (snapshot date, row counts, SHA-256 checksum, and source URLs) is stored in `db/seeds/METADATA.json`.

Sources and attribution:

* Administrative units, ISTAT codes, cadastral codes, and official Italian names: **ISTAT** (`Elenco-comuni-italiani.xlsx`, CC-BY-4.0).
* Multi-CAP postal assignments: **Garda Informatica** (`gi_db_comuni`, MIT License). Note that Poste Italiane does not publish a freely redistributable street-level CAP registry; for street-level validation in multi-CAP cities, use Poste Italiane's licensed CAP Professional database.
* Telephone district prefixes: **ItaDatasets/comuni** (CC0-1.0 / CC-BY-4.0) supplemented with verified AGCOM district prefixes.

To regenerate `db/seeds/seed_file.txt` and `db/seeds/METADATA.json` from fresh upstream sources (or local files via `--istat`, `--cap-zip`, `--phone-csv`):

```bash
ruby bin/update_data
```

## Development

```bash
bundle install
RAILS_ENV=test bundle exec rails db:test:prepare
bundle exec rake test
bundle exec rubocop
```

## Disclaimer

The original idea for this gem was inspired by [dbraga/italian-cap-codes](https://github.com/dbraga/italian-cap-codes).

## License

Released under the [MIT License](MIT-LICENSE).
