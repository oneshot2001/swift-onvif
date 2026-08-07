#!/bin/bash
set -euo pipefail

# Offline agent gate. The 5 skipped suites are unconditional
# XCTFail("Not yet implemented") placeholders (19 stubs as of 2026-08-06) —
# gating on them would make the loop permanently red. Un-skip each suite as
# it gets implemented. CapabilitiesFuzzTests is the real, passing suite.
cd "$(dirname "$0")"
swift build
swift test \
  --skip AuthTests \
  --skip DiscoveryTests \
  --skip DeviceServiceTests \
  --skip MediaServiceTests \
  --skip PTZServiceTests
