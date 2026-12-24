#!/bin/sh
# Startet den Vermittler für Online-Tests auf diesem Rechner. Beenden mit Strg+C.
cd "$(dirname "$0")/../.tools/noray" || exit 1
exec ../bun/bun-darwin-aarch64/bun --env-file=../../werkzeuge/noray.env bin/noray.ts
