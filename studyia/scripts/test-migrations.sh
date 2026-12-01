#!/usr/bin/env bash
# Applique les migrations + le seed sur un PostgreSQL éphémère et exécute les tests RLS.
# Prérequis : binaires PostgreSQL (initdb, pg_ctl, psql). Usage : npm run test:db
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PGBIN="${PGBIN:-$(ls -d /usr/lib/postgresql/*/bin 2>/dev/null | sort -V | tail -1)}"
PGBIN="${PGBIN:-$(dirname "$(command -v initdb)")}"
WORK="$(mktemp -d)"
PORT="${PGPORT_TEST:-55432}"
RUN_AS=""
if [ "$(id -u)" = "0" ]; then
  RUN_AS="runuser -u postgres --"
  chown postgres "$WORK"
fi

cleanup() { $RUN_AS "$PGBIN/pg_ctl" -D "$WORK/data" -m immediate stop >/dev/null 2>&1 || true; }
trap cleanup EXIT

$RUN_AS "$PGBIN/initdb" -D "$WORK/data" -U postgres -A trust >/dev/null
$RUN_AS "$PGBIN/pg_ctl" -D "$WORK/data" -o "-p $PORT -k $WORK -c listen_addresses=''" -l "$WORK/log" start >/dev/null

PSQL=(psql -h "$WORK" -p "$PORT" -U postgres -v ON_ERROR_STOP=1 -q)
"${PSQL[@]}" -d postgres -c "create database studyia_test" >/dev/null
"${PSQL[@]}" -d studyia_test -f "$ROOT/supabase/tests/supabase_stub.sql" >/dev/null
for f in "$ROOT"/supabase/migrations/*.sql; do
  echo "→ migration $(basename "$f")"
  "${PSQL[@]}" -d studyia_test -f "$f" >/dev/null
done
echo "→ seed.sql"
"${PSQL[@]}" -d studyia_test -f "$ROOT/supabase/seed.sql" >/dev/null
echo "→ tests RLS"
"${PSQL[@]}" -d studyia_test -f "$ROOT/supabase/tests/rls_test.sql"
