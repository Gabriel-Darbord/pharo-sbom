#!/usr/bin/env bash
# Checks in a real image that a package changed after its load is reported as
# changed, and that a package made by hand is reported without an origin.
#
#   VM=/path/pharo IMAGE=/path/Pharo.image checks/changes/run.sh
#
# The image must hold the group Checks of this library. It is not saved.
set -euo pipefail

answer="$("$VM" --headless "$IMAGE" eval \
	"| check | check := SbomChangeCheck new. check run. check problems ifEmpty: [ 'NO PROBLEM' ] ifNotEmpty: [ :all | String lf join: all ]")"
printf '%s\n' "$answer" | tail -n 5
[[ "$answer" == *"NO PROBLEM"* ]]
