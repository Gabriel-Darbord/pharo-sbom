#!/usr/bin/env bash
# Checks the commits that the library finds against the ones that git names.
#
#   checks/truth/run.sh <folder> [case ...]
#
# Runs the cases of cases.txt, or only those named, and writes one folder for
# each in <folder>. For each version of Pharo it needs a stock image and a VM:
#
#   IMAGE_130=/path/Pharo.image VM_130=/path/pharo IMAGE_140=... VM_140=...
#
# JOBS says how many images run at the same time (2 without it).
#
# It then writes report.md in <folder>, and fails when a commit in a bill is
# wrong, when an unknown one has no reason, when a project is lost, or when a
# case does not measure every project that it loaded.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
source_folder="$(cd "$here/../../src" && pwd)"

# Runs a file of Smalltalk code in the image of a case.
pharo() { # version, folder, code, log
	local vm="VM_$1"
	printf '%s\n' "$3" > "$2/$4.st"
	(cd "$2" && "${!vm}" --headless Pharo.image st "$2/$4.st" --quit) > "$2/$4.log" 2>&1
}

copy_image() { # version, folder
	local image="IMAGE_$1" source
	source="${!image%.image}"
	for each in image changes; do
		cp -c "$source.$each" "$2/Pharo.$each" 2>/dev/null || cp "$source.$each" "$2/Pharo.$each"
	done
	cp "$(dirname "$source")"/*.sources "$2/"
}

# The commit of a tag, a branch or HEAD, and its tree, as git says them now.
# Pharo is not asked, so an error of the library cannot hide itself.
truth_of() { # url or folder, reference, folder for a clone
	local clone name="${2:-HEAD}"
	if [ -d "$1" ]; then
		git -C "$1" rev-parse 'HEAD^{commit}' 'HEAD^{tree}'
		return
	fi
	clone="$3/truth.git"
	git clone --quiet --bare --filter=blob:none "$1" "$clone"
	git -C "$clone" rev-parse --verify --quiet "refs/tags/$name^{commit}" ||
		git -C "$clone" rev-parse --verify --quiet "refs/heads/$name^{commit}" ||
		git -C "$clone" rev-parse --verify --quiet "$name^{commit}"
	git -C "$clone" rev-parse --verify --quiet "refs/tags/$name^{tree}" ||
		git -C "$clone" rev-parse --verify --quiet "refs/heads/$name^{tree}" ||
		git -C "$clone" rev-parse --verify --quiet "$name^{tree}"
	rm -rf "$clone"
}

run_case() { # name, version, iceberg, recorded, baseline, address, loads, pretend, clean
	local folder="$work/$1" address="$6" reference url
	rm -rf "$folder"
	mkdir -p "$folder"
	copy_image "$2" "$folder"

	# disk:<url>@<reference>/<folder> is loaded from a clone at that reference.
	if [ "${address#disk:}" != "$address" ]; then
		url="${address#disk:}"
		reference="${url#*@}"
		url="${url%%@*}"
		git clone --quiet "$url" "$folder/clone"
		git -C "$folder/clone" -c advice.detachedHead=false checkout --quiet "${reference%%/*}"
		address="tonel://$folder/clone"
		[ "${reference#*/}" = "$reference" ] || address="$address/${reference#*/}"
	fi

	jq -n --arg baseline "$5" --arg address "$address" --argjson iceberg "$3" --argjson recorded "$4" \
		--arg loads "$7" --arg pretend "$8" --argjson clean "$9" \
		'{baseline: $baseline, address: $address, iceberg: $iceberg, recorded: $recorded, clean: $clean,
		  loads: (if $loads == "" then null else ($loads | split(",")) end),
		  pretend: (if $pretend == "" then null else $pretend end)}' > "$folder/case.json"

	pharo "$2" "$folder" "Metacello new baseline: 'SBOM'; repository: 'tonel://$source_folder'; load: 'Checks'.
((Smalltalk at: #SbomTruthCheck) in: '$folder' asFileReference) load.
Smalltalk snapshot: true andQuit: true." load || true
	[ -f "$folder/loaded.txt" ] || { echo "$1: the load failed, see $folder/load.log"; tail -n 20 "$folder/load.log"; return; }

	while IFS='|' read -r key url reference _; do
		printf '%s|%s\n' "$key" "$(truth_of "$url" "$reference" "$folder" | paste -sd '|' -)"
	done < "$folder/loaded.txt" > "$folder/truth.txt"

	pharo "$2" "$folder" "(SbomTruthCheck in: '$folder' asFileReference) measure." measure || true
	rm -f "$folder"/Pharo.* "$folder"/*.sources
	[ -s "$folder/result.json" ] && echo "$1: done" || echo "$1: the measure failed, see $folder/measure.log"
}

[ $# -ge 1 ] || { sed -n '2,15p' "$0"; exit 2; }
work="$(mkdir -p "$1" && cd "$1" && pwd)"
shift

# One image starts alone: Pharo makes its folder of preferences, and fails when
# another image makes the same folder at that moment.
version="$(compgen -A variable IMAGE_ | tail -n 1)"
version="${version#IMAGE_}"
rm -rf "$work/start"
mkdir -p "$work/start"
copy_image "$version" "$work/start"
pharo "$version" "$work/start" "nil" start || { cat "$work/start/start.log"; exit 1; }
rm -rf "$work/start"

while IFS='|' read -r -a fields; do
	name="${fields[0]:-}"
	case "$name" in '' | '#'*) continue ;; esac
	if [ $# -gt 0 ]; then
		case " $* " in *" $name "*) ;; *) continue ;; esac
	fi
	while [ "$(jobs -rp | wc -l)" -ge "${JOBS:-2}" ]; do wait -n || true; done
	run_case "$name" "${fields[1]}" "${fields[2]}" "${fields[3]}" "${fields[4]}" "${fields[5]}" \
		"${fields[6]:-}" "${fields[7]:-}" "${fields[8]:-false}" < /dev/null &
done < "$here/cases.txt"
wait

# One image more reads all the results, those of an earlier run too.
rm -rf "$work/report" "$work/report.md" "$work/problems.txt"
mkdir -p "$work/report"
copy_image "$version" "$work/report"
pharo "$version" "$work/report" "| report |
Metacello new baseline: 'SBOM'; repository: 'tonel://$source_folder'; load: 'Checks'.
report := (Smalltalk at: #SbomTruthReport) in: '$work' asFileReference.
'$work/report.md' asFileReference ensureDelete; writeStreamDo: [ :stream | stream nextPutAll: report markdown ].
'$work/problems.txt' asFileReference ensureDelete; writeStreamDo: [ :stream |
	report problems do: [ :each | stream nextPutAll: each; lf ] ]." report || true
rm -rf "$work"/report/Pharo.* "$work"/report/*.sources
[ -f "$work/problems.txt" ] || { echo "The report failed, see $work/report/report.log"; exit 1; }
for folder in "$work"/*/; do
	[ -f "$folder/case.json" ] || continue
	loaded="$(wc -l < "$folder/loaded.txt" || echo 0)"
	measured="$(jq length "$folder/result.json" || echo 0)"
	[ "$loaded" -gt 0 ] && [ "$loaded" -eq "$measured" ] ||
		echo "$(basename "$folder"): $loaded projects were loaded, and $measured were measured" >> "$work/problems.txt"
done
cat "$work/report.md" "$work/problems.txt"
[ ! -s "$work/problems.txt" ]
