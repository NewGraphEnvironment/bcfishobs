# Findings: bcfishobs Setup

## Upstream architecture (smnorris/bcfishobs v0.3.2)

- Makefile removed, replaced by `load_supporting_data.sh` + `process.sh`
- Source data from **parquet on NRS object storage** via ogr2ogr `/vsicurl/`
- No bcdata dependency for the main pipeline (bcdata only needed for initial empty table)
- Single `sql/process.sql` — all snapping logic in one transaction
- Output: `bcfishobs.observations` table (replaces old `fiss_fish_obsrvtn_events_vw`)

## DB requirements

- pgcrypto extension (for observation_key hashing)
- intarray extension (for obs_ids arrays in legacy v0.2.0 schema)
- whse_fish schema with:
  - fiss_fish_obsrvtn_pnt_sp (source, can be empty for schema creation)
  - wdic_waterbodies (50k→FWA lookup, loaded by load_supporting_data.sh)
  - species_cd (species codes, loaded by load_supporting_data.sh)
- bcfishobs schema (created by v0.2.0 migration)

## Migration order matters

v0.2.0 creates a VIEW that references fiss_fish_obsrvtn_pnt_sp — table must exist (even empty) before migration. This is the gap the setup script fills.

## Empty table DDL

Extracted from `bcdata bc2pg -e -c 1` output. The source table schema matches the BC Data Catalogue WFS layer definition. We ship the DDL directly to avoid the bcdata dependency for setup.
