#!/bin/sh
# 13270 source-registration one-shot runner.
# Usage: run_register.sh write
# Verifies register_source_13270.sql against its package pin
# before running it; on mismatch prints HASH_MISMATCH_STOP and
# idles. Owner one-shot: psql via DATABASE_URL on a temporary
# service only. The SQL is a single guarded transaction (see
# register_source_13270.sql): it refuses if the manifest, a run,
# or a promotion already exists for the pilot key, and creates
# ONLY the imports.source_file row.
set -u
MODE="${1:-}"
FILE=/app/register_source_13270.sql
PIN=c117d5a5ecf7f3efc75ebeaf0667684a2ee3191b993b9f2fcae8790ea6a7e7a6
DONE=REGISTER_SOURCE_DONE
SHA=$(sha256sum "$FILE" | awk '{print $1}')
echo "SQL_FILE_SHA256 $SHA"
if [ "$SHA" != "$PIN" ]; then
  echo "HASH_MISMATCH_STOP"
  exit 0
fi
echo "HASH_OK"
case "$MODE" in
  write) ;;
  *) echo "RUN_BAD_MODE"; exit 0 ;;
esac
OUT=$(mktemp)
if psql "$DATABASE_URL" -X -v ON_ERROR_STOP=1 -f "$FILE" > "$OUT" 2>&1; then
  cat "$OUT"
  if grep -q "$DONE" "$OUT" && grep -q "SOURCE_FILE_ID" "$OUT"; then
    echo "RUN_WRITE_OK"
  else
    echo "RUN_WRITE_NO_MARKER"
  fi
else
  cat "$OUT"
  echo "RUN_WRITE_FAILED"
fi
exit 0
