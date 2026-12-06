#!/bin/bash
set -euo pipefail

# Offline agent gate.
cd "$(dirname "$0")"
swift build
swift test
