#!/bin/bash
# scripts/setup.sh
#
# Build bcfishobs from scratch on any PostgreSQL database with fwapg loaded.
# Idempotent — safe to re-run.
#
# Prerequisites:
#   - PostgreSQL with fwapg loaded (fwa_stream_networks_sp, etc.)
#   - psql on PATH
#   - ogr2ogr on PATH (GDAL >= 3.4)
#   - DATABASE_URL environment variable set
#
# Usage:
#   export DATABASE_URL=postgresql://postgres:postgres@localhost:5432/fwapg
#   ./scripts/setup.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# ---------------------------------------------------------------
# 1. Validate environment
# ---------------------------------------------------------------
echo "=== Step 1: Validate environment ==="

if [ -z "${DATABASE_URL:-}" ]; then
  echo "ERROR: DATABASE_URL is not set" >&2
  exit 1
fi

PSQL=(psql "${DATABASE_URL}" -v ON_ERROR_STOP=1)

if ! command -v psql &> /dev/null; then
  echo "ERROR: psql not found on PATH" >&2
  echo "  macOS: brew install libpq && brew link --force libpq" >&2
  echo "  Ubuntu: apt install postgresql-client" >&2
  exit 1
fi

if ! command -v ogr2ogr &> /dev/null; then
  echo "ERROR: ogr2ogr not found on PATH" >&2
  echo "  macOS: brew install gdal" >&2
  echo "  Ubuntu: apt install gdal-bin" >&2
  exit 1
fi

# Test database connection
if ! "${PSQL[@]}" -c "SELECT 1" > /dev/null 2>&1; then
  echo "ERROR: Cannot connect to database (check DATABASE_URL)" >&2
  exit 1
fi

# Check fwapg is loaded
if ! "${PSQL[@]}" -t -c "SELECT 1 FROM information_schema.tables WHERE table_schema = 'whse_basemapping' AND table_name = 'fwa_stream_networks_sp'" | grep -q 1; then
  echo "ERROR: fwapg not loaded (whse_basemapping.fwa_stream_networks_sp not found)" >&2
  exit 1
fi

echo "  DATABASE_URL: OK"
echo "  psql: $(psql --version | head -1)"
echo "  ogr2ogr: $(ogr2ogr --version | head -1)"
echo "  fwapg: loaded"

# ---------------------------------------------------------------
# 2. Create prerequisites
# ---------------------------------------------------------------
echo ""
echo "=== Step 2: Create prerequisites ==="

"${PSQL[@]}" -c "CREATE EXTENSION IF NOT EXISTS pgcrypto"
"${PSQL[@]}" -c "CREATE EXTENSION IF NOT EXISTS intarray"
echo "  Extensions: pgcrypto, intarray"

# Create empty source table (equivalent to bcdata bc2pg -e -c 1)
"${PSQL[@]}" -f "$SCRIPT_DIR/source_table.sql"
echo "  Source table: whse_fish.fiss_fish_obsrvtn_pnt_sp"

# ---------------------------------------------------------------
# 3. Run DB migrations
# ---------------------------------------------------------------
echo ""
echo "=== Step 3: Run DB migrations ==="

for migration in "$REPO_DIR"/db/v*.sql; do
  fname="$(basename "$migration")"
  # Check if migration has already been applied by looking for bcfishobs schema
  # v0.2.0 creates the schema, later migrations modify tables
  if [ "$fname" = "v0.2.0.sql" ]; then
    if "${PSQL[@]}" -t -c "SELECT 1 FROM information_schema.schemata WHERE schema_name = 'bcfishobs'" | grep -q 1; then
      echo "  $fname: already applied (bcfishobs schema exists)"
      continue
    fi
  fi
  if [ "$fname" = "v0.3.0.sql" ]; then
    if "${PSQL[@]}" -t -c "SELECT 1 FROM information_schema.tables WHERE table_schema = 'bcfishobs' AND table_name = 'observations'" | grep -q 1; then
      echo "  $fname: already applied (observations table exists)"
      continue
    fi
  fi
  echo "  Running $fname..."
  "${PSQL[@]}" -f "$migration"
done
echo "  Migrations: complete"

# ---------------------------------------------------------------
# 4. Load supporting data
# ---------------------------------------------------------------
echo ""
echo "=== Step 4: Load supporting data ==="

cd "$REPO_DIR"
./load_supporting_data.sh
echo "  Supporting data: loaded"

# ---------------------------------------------------------------
# 5. Process observations
# ---------------------------------------------------------------
echo ""
echo "=== Step 5: Process observations ==="

cd "$REPO_DIR"
./process.sh
echo "  Observations: processed"

# ---------------------------------------------------------------
# 6. Verify
# ---------------------------------------------------------------
echo ""
echo "=== Step 6: Verify ==="

n_obs=$("${PSQL[@]}" -t -c "SELECT count(*) FROM bcfishobs.observations")
n_species=$("${PSQL[@]}" -t -c "SELECT count(DISTINCT species_code) FROM bcfishobs.observations")
echo "  Observations: $(echo $n_obs | xargs)"
echo "  Species: $(echo $n_species | xargs)"

echo ""
"${PSQL[@]}" -c "SELECT species_code, count(*) AS n FROM bcfishobs.observations GROUP BY species_code ORDER BY n DESC LIMIT 15"

echo ""
echo "=== bcfishobs setup complete ==="
