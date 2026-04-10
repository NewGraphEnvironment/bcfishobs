# Task Plan: Automated bcfishobs Setup (#1)

## Goal
Single script to build bcfishobs from scratch on any PostgreSQL with fwapg loaded.

## Phases

### Phase 1: Setup script
- [ ] Create `scripts/setup.sh` with prerequisite validation
- [ ] Add empty table DDL for `whse_fish.fiss_fish_obsrvtn_pnt_sp` in `scripts/source_table.sql`
- [ ] Wire up: prereqs → migrations → load_supporting_data.sh → process.sh
- [ ] Add verification step (count observations, report species)

### Phase 2: Test on local Docker
- [ ] Run setup.sh against Docker fwapg (DATABASE_URL=postgresql://postgres:postgres@localhost:5432/fwapg)
- [ ] Verify bcfishobs.observations populated with ADMS data
- [ ] Verify species counts match expectations

### Phase 3: Code-check and commit
- [ ] Code-check all diffs
- [ ] Commit setup script + CLAUDE.md + planning files
- [ ] Push nge-setup branch

## Prerequisites
- Docker fwapg running on port 5432
- psql on PATH (brew install libpq or via Docker)
- ogr2ogr on PATH (GDAL >= 3.4)
- DATABASE_URL set
