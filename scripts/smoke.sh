#!/bin/sh
# smoke.sh — end-to-end check of bgraph against the toolbox's own Blood sources.
#   BIN=./target/bgraph scripts/smoke.sh
set -eu

BIN="${BIN:-./target/bgraph}"
SRC="${BG_SOURCE:-$HOME/.hermes/profiles/forgessa/workspace/repos/agent-sidecar}"
TMP="${TMPDIR:-/tmp}/bgraph-smoke.$$"
mkdir -p "$TMP"
trap 'rm -rf "$TMP"' EXIT

fail() { echo "SMOKE FAIL: $*" >&2; exit 1; }

[ -x "$BIN" ] || fail "no binary at $BIN (build: blood build bgraph.main -o target/bgraph)"

echo "[1] mermaid graph over a Blood directory"
"$BIN" "$SRC" > "$TMP/g.mmd" || fail "mermaid run"
grep -q '^graph TD$' "$TMP/g.mmd" || fail "no mermaid header"
grep -q '"tool_web_markdown"' "$TMP/g.mmd" || fail "web_markdown node missing"
grep -q '"tool_tadd_run"' "$TMP/g.mmd" || fail "tadd_run node missing"
grep -q -- '-->' "$TMP/g.mmd" || fail "no edges"
[ "$(grep -c -- '-->' "$TMP/g.mmd")" -ge 10 ] || fail "too few edges"

echo "[2] dot, json and html renderers"
"$BIN" "$SRC" --format dot > "$TMP/g.dot" || fail "dot run"
grep -q '^digraph bgraph {' "$TMP/g.dot" || fail "dot header"
grep -q '"tool_web_markdown" -> ' "$TMP/g.dot" || fail "dot edge"
"$BIN" "$SRC" --format json > "$TMP/g.json" || fail "json run"
grep -q '"nodes":\[' "$TMP/g.json" || fail "json nodes"
grep -q '"from":"' "$TMP/g.json" || fail "json edges"
"$BIN" "$SRC" --format html -o "$TMP/g.html" | grep -q 'bytes, .* nodes, .* edges' || fail "html summary"
grep -q '<!doctype html>' "$TMP/g.html" || fail "html doctype"
grep -q '<circle cx=' "$TMP/g.html" || fail "html svg nodes"
grep -q '<line x1=' "$TMP/g.html" || fail "html svg edges"
if command -v xmllint >/dev/null 2>&1; then
  # the inline SVG must be well-formed: extract it and validate
  sed -n '/<svg /,/<\/svg>/p' "$TMP/g.html" > "$TMP/g.svg"
  xmllint --noout "$TMP/g.svg" 2> "$TMP/xml.err" || fail "inline SVG invalid: $(cat "$TMP/xml.err")"
fi

echo "[3] single file input and errors"
"$BIN" "$SRC/tools.blood" | grep -q '"tool_web_markdown"' || fail "single file scan"
RC=0
"$BIN" "$TMP/empty-dir" > /dev/null 2> "$TMP/err" || RC=$?
[ "$RC" -eq 1 ] || fail "missing path exit $RC, want 1"
grep -q 'no .blood files found' "$TMP/err" || fail "missing path message: $(cat "$TMP/err")"
RC=0
"$BIN" > /dev/null 2>&1 || RC=$?
[ "$RC" -eq 2 ] || fail "no args exit $RC, want 2"

echo "SMOKE OK (bgraph: mermaid, dot, json, html + inline SVG validated)"
