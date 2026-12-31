#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest=$(mktemp -d "${TMPDIR:-/tmp}/ventaglio-check.XXXXXXXX")
trap 'rm -rf "$dest"' EXIT
sources=()
for f in Sorgenti/*.swift;do [[ "$f" == "Sorgenti/main.swift" ]] || sources+=("$f");done
swiftc -warnings-as-errors "${sources[@]}" Prove/{LayoutTests,Routing,Casi}.swift -o "$dest/Check"
"$dest/Check"
