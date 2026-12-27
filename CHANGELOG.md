# Changelog

## 0.1.0 (2026-12-28)

* Support Ruby 3.3 through 4.1.0 and Rails 8.0 / 8.1 (`activerecord` and `railties` only; explicit `csv` dependency).
* Refresh bundled dataset to 2026 ISTAT administrative records (7,894 active municipalities, 110 provinces including the 2026 Sardinia recoding, 20 regions) paired with updated multi-CAP postal assignments (8,457 rows).
* Fix 111 truncated postal codes in Roma, Cagliari, and Perugia that were missing leading zeros, and exclude Vatican City (`00120`) from Roma.
* Add deterministic `bin/update_data` generator with provenance tracking in `db/seeds/METADATA.json`.
* Replace interactive destructive seeding with atomic, idempotent, batched `ItalianCapCodes::Importer` that preserves primary keys and validates all rows before writing.
* Add additive hardening migration (`HardenItalianCapCodesSchema`) with truncated-CAP backfill, `bigint` foreign key columns, `NOT NULL` constraints, foreign keys, unique natural-key indexes, and lookup indexes.
* Add model validations, `Region#comuni` alias, `Comune#region` association, and lookup scopes (`by_cap`, `by_post_code`, `by_name`, `in_province`, `in_region`, `with_geography`, `distinct_municipalities`).
* Remove unused web scaffolding, dummy secrets, and test files from the packaged gem.
* Add comprehensive Minitest suite, RuboCop configuration, and GitHub Actions CI.

## 0.0.3

* Update migrations and configuration for Rails 5.1.

## 0.0.2

* Add `Region#comunes` relation via `has_many :comunes, through: :provinces`.

## 0.0.1

* Initial release.
