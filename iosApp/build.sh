#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
./gradlew --no-configuration-cache :shared:linkDebugFrameworkIosSimulatorArm64
