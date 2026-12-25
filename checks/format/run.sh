#!/usr/bin/env bash
# Checks the files that the command writes with tools that other people made.
#
#   checks/format/run.sh <folder>
#
# For each version of CycloneDX, cyclonedx-cli must accept the file, and must
# turn it into XML and back without a loss. The files stay in <folder>.
#
#   VM=/path/pharo IMAGE=/path/Pharo.image   an image that holds this library
#   COMMAND=sbom                             "clap sbom" on Pharo 13
#   CYCLONEDX=cyclonedx                      cyclonedx-cli
#   GRYPE=/path/grype                        optional: a scanner, which must
#                                            list every component of the files
#   ARGUMENTS="--network"                    optional: more for the command
#   JOBS=2                                   how many images run at a time
set -euo pipefail

[ $# -eq 1 ] || { sed -n '2,16p' "$0"; exit 2; }
folder="$(mkdir -p "$1" && cd "$1" && pwd)"
cyclonedx="${CYCLONEDX:-cyclonedx}"
failed=0

fail() { echo "FAILED: $*"; failed=1; }

# A list that is empty says the same as no list.
normal() { jq -S 'walk(if type == "object" then with_entries(select(.value != [])) else . end)' "$1"; }

# The names and versions of the components, one on each line. Grype writes the
# group and the name as one name.
components() {
	jq -r '.components[] | select(.type != "file")
		| ([.group, .name] | map(select(. != null and . != "")) | join("/")) + " " + (.version // "")' "$1" | sort
}

check() { # version
	local version="$1" file="$folder/bom-$1.json" format lost status=0
	# shellcheck disable=SC2086 # the command and its arguments are words
	"$VM" --headless "$IMAGE" ${COMMAND:-sbom} --format "$version" --output "$file" ${ARGUMENTS:-} \
		2> "$folder/bom-$version.log" || status=$?
	# 2 says that something is unknown, which is no fault of the file.
	case "$status" in 0 | 2) ;; *) cat "$folder/bom-$version.log"; fail "$version: the command answers $status"; return "$failed" ;; esac

	format="v${version/./_}"
	"$cyclonedx" validate --input-file "$file" --input-format json --input-version "$format" --fail-on-errors ||
		fail "$version: cyclonedx-cli refuses the file"
	"$cyclonedx" convert --input-file "$file" --output-file "$folder/bom-$version.xml" --output-format xml --output-version "$format" > /dev/null
	"$cyclonedx" convert --input-file "$folder/bom-$version.xml" --output-file "$folder/back-$version.json" --output-format json --output-version "$format" > /dev/null
	diff <(normal "$file") <(normal "$folder/back-$version.json") || fail "$version: something was lost on the way through XML"

	if [ -n "${GRYPE:-}" ]; then
		"$GRYPE" "sbom:$file" -o "cyclonedx-json=$folder/grype-$version.json" -o "table=$folder/grype-$version.txt" 2> "$folder/grype-$version.log"
		lost="$(comm -23 <(components "$file") <(components "$folder/grype-$version.json"))"
		[ -z "$lost" ] || fail "$version: grype does not list $lost"
	fi
	echo "$version: $(jq '.components | length' "$file") components"
	return "$failed"
}

# The first image runs alone: Pharo makes folders next to the image, and fails
# when another image makes the same folder at that moment. The others can then
# share the time.
check 1.4 > "$folder/check-1.4.log" 2>&1 &
wait "$!" || failed=1
pids=()
for version in 1.5 1.6 1.7; do
	while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-2}" ]; do sleep 0.2; done
	check "$version" > "$folder/check-$version.log" 2>&1 &
	pids+=("$!")
done
for pid in "${pids[@]}"; do wait "$pid" || failed=1; done
cat "$folder"/check-1.?.log
exit "$failed"
