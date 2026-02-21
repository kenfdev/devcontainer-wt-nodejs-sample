#!/bin/bash
set -euo pipefail

# =============================================================================
# CUSTOMIZE — Cleanup hook for worktree removal
#
# This script runs on the HOST before a worktree's container is removed.
# It is called by `./worktree.sh remove` and `./worktree.sh prune`.
#
# Available environment variables:
#   WORKTREE_NAME   — sanitized worktree directory name (e.g., myapp-feature-x)
#   PROJECT_NAME    — project name (e.g., myapp)
#   BRANCH_NAME     — sanitized branch name (e.g., feature-x), may be empty for orphans
#
# Add project-specific cleanup below (e.g., dropping databases, clearing caches).
# If this script has no active commands, cleanup proceeds silently.
# =============================================================================

POSTGRES_CONTAINER="postgres-${PROJECT_NAME}"
DB_USER="dev"
DB_PREFIX="${PROJECT_NAME}_"

# --- Check that the PostgreSQL container is running ---
if ! docker exec "${POSTGRES_CONTAINER}" pg_isready -U "${DB_USER}" > /dev/null 2>&1; then
  echo "[on-remove] PostgreSQL container '${POSTGRES_CONTAINER}' is not running. Skipping database cleanup."
  exit 0
fi

# --- Build the set of active worktree names (excluding the one being removed) ---
active_names=()
while IFS= read -r line; do
  case "$line" in
    "worktree "*)
      wt_path="${line#worktree }"
      wt_dir=$(basename "$wt_path")
      wt_name=$(echo "$wt_dir" | sed 's/[^a-zA-Z0-9-]/_/g' | tr '[:upper:]' '[:lower:]')
      if [ "$wt_name" != "${WORKTREE_NAME}" ]; then
        active_names+=("$wt_name")
      fi
      ;;
  esac
done < <(git worktree list --porcelain 2>/dev/null)

# --- List all per-worktree databases and drop orphaned ones ---
databases=$(docker exec "${POSTGRES_CONTAINER}" psql -U "${DB_USER}" -Atc \
  "SELECT datname FROM pg_database WHERE starts_with(datname, '${DB_PREFIX}')" 2>/dev/null) || true

for db in $databases; do
  wt_name="${db#"${DB_PREFIX}"}"

  is_active=false
  for name in ${active_names[@]+"${active_names[@]}"}; do
    if [ "$wt_name" = "$name" ]; then
      is_active=true
      break
    fi
  done

  if [ "$is_active" = false ]; then
    echo "[on-remove] Dropping orphaned database: ${db}"
    docker exec "${POSTGRES_CONTAINER}" dropdb -U "${DB_USER}" --if-exists "${db}" 2>/dev/null || true
  fi
done
