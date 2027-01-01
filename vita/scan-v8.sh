#!/bin/bash
# SPDX-License-Identifier: GPL-2.0-or-later
# Report instructions newer than ARMv8.0 in ARM64 PE files.
# usage: scan-v8.sh <file>...
# A word counts as an instruction when +v8a cannot decode it but its two
# neighbours on each side are valid v8.0 code; words inside undecodable runs
# are data or padding in code sections. Those words are named with +all.
# CRC32 and AES/SHA are ARMv8.0 optional extensions the A72/A53 have.
# LSE atomics right after "tbz w16, #0" are MSVC CRT helpers that check
# for LSE at run time and otherwise take the ldaxr/stlxr path.
set -euo pipefail
od=llvm-objdump-22
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for f in "$@"; do
  $od -d --mattr=+v8a "$f" > "$tmp/v8"
  $od -d --mattr=+all "$f" > "$tmp/all"
  awk '/^ *[0-9a-f]+:/ {n++; L[n]=$0} END {for (i = 3; i <= n - 2; i++)
    if (L[i] ~ /<unknown>/ && L[i-1] !~ /<unknown>|udf/ && L[i+1] !~ /<unknown>|udf/ &&
        L[i-2] !~ /<unknown>|udf/ && L[i+2] !~ /<unknown>|udf/) {
      split(L[i], a, ":"); gsub(/ /, "", a[1]); print a[1] ":" }}' "$tmp/v8" > "$tmp/iso"
  ext='^(crc32c?[bhwx]|aes(e|d|mc|imc)|sha1[a-z0-9]*|sha256[a-z0-9]*|pmull2?)$'
  lse='^(casp?|swp|ld(add|clr|eor|set|smax|smin|umax|umin))(a|al|l)?[bh]?$'
  grep -F -f "$tmp/iso" "$tmp/all" | awk '{print $3}' | sort | uniq -c | sort -rn > "$tmp/m" || true
  g=$(awk -v l="$lse" '/^ *[0-9a-f]+:/ {if ($3 ~ l) {t++; if (p ~ /tbz\tw16, #0x0/ || p2 ~ /tbz\tw16, #0x0/) g++} p2=p; p=$0}
    END {print g+0 "/" t+0}' "$tmp/all")
  opt=$(awk -v e="$ext" '$2 ~ e {printf "%s %s ", $2, $1}' "$tmp/m")
  new=$(awk -v e="$ext" -v l="$lse" '$2 !~ e && $2 !~ l && $2 != "<unknown>"' "$tmp/m")
  echo "== $f"
  echo "   v8.0 optional (crc/aes/sha): ${opt:-none}"
  echo "   LSE atomics behind a run-time LSE check: $g (checked/total)"
  echo "   other v8.1+ instructions in code: $(echo ${new:-none} | tr '\n' ' ')"
done
