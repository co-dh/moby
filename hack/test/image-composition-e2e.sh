#!/bin/bash
# E2E test for image composition: docker run imageA+imageB
#
# Prerequisites:
#   - Our modified dockerd running with overlay2
#   - pypy:slim-bookworm and ruby:3.3-slim-bookworm pulled
#   (both share the same debian:bookworm-slim base layer)
#
# Uses curl to the daemon API since the Docker CLI rejects + in image refs.
set -euo pipefail

S="/var/run/docker.sock"
c() { curl -s --unix-socket "$S" "$@"; }

# --- Verify isolation ---
echo "==> Verifying pypy has no ruby..."
docker run --rm pypy:slim-bookworm which ruby 2>/dev/null && { echo "FAIL"; exit 1; } || echo "    OK"

echo "==> Verifying ruby has no pypy3..."
docker run --rm ruby:3.3-slim-bookworm which pypy3 2>/dev/null && { echo "FAIL"; exit 1; } || echo "    OK"

# --- Test: PyPy pipes CSV to Ruby ---
echo "==> Composing pypy+ruby: PyPy generates CSV, pipes to Ruby..."
c -X DELETE "http://localhost/v1.54/containers/pipe-test?force=true" >/dev/null 2>&1 || true

c -H "Content-Type: application/json" \
  -d '{"Image":"pypy:slim-bookworm+ruby:3.3-slim-bookworm","Cmd":["sh","-c","pypy3 -c \"import math,csv,sys; w=csv.writer(sys.stdout); w.writerow([chr(120),chr(115),chr(99)]); [w.writerow([round(i*.25,2),round(math.sin(i*.25),4),round(math.cos(i*.25),4)]) for i in range(40)]\" | ruby -rcsv -e \"data=CSV.parse(STDIN.read,headers:true); puts \\\"Ruby got #{data.length} rows from PyPy via pipe\\\"; data.first(3).each{|r| puts r.to_h.inspect}\""]}' \
  "http://localhost/v1.54/containers/create?name=pipe-test" >/dev/null

c -X POST "http://localhost/containers/pipe-test/start" >/dev/null 2>&1
sleep 3

OUTPUT=$(c "http://localhost/containers/pipe-test/logs?stdout=true&stderr=true" | strings)
echo "$OUTPUT"

c -X DELETE "http://localhost/v1.54/containers/pipe-test?force=true" >/dev/null 2>&1

# --- Verify output ---
if echo "$OUTPUT" | grep -q "Ruby got 40 rows from PyPy via pipe"; then
    echo
    echo "========================================="
    echo " TEST PASSED"
    echo "========================================="
else
    echo
    echo "========================================="
    echo " TEST FAILED"
    echo "========================================="
    exit 1
fi
