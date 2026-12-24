# Checks

Four checks test SBOM. The first three run for every pull request.

## The tests

```smalltalk
Metacello new
	baseline: 'SBOM';
	repository: 'github://Gabriel-Darbord/pharo-sbom:main/src';
	load: 'Tests'
```

They need no network. Some of them plant a mistake and test that it is found: a
path or a password in a file, a wrong commit, a lost project. The tests for
package URLs are the cases of the
[purl specification](https://github.com/package-url/purl-spec), at a pinned
commit.

## The format

`checks/format/run.sh` gives the files to
[cyclonedx-cli](https://github.com/CycloneDX/cyclonedx-cli). For each version of
the format, the tool must accept the file, and must turn it into XML and back
without a loss. With `GRYPE`, the scanner grype reads the files too, and must
list every component.

```sh
VM=/path/pharo IMAGE=/path/Pharo.image CYCLONEDX=/path/cyclonedx checks/format/run.sh /tmp/format
```

## The changes

`checks/changes/run.sh` loads a project in a real image, changes a method, and
makes a package by hand. The bill must report the first as changed, and the
second without an origin.

```sh
VM=/path/pharo IMAGE=/path/Pharo.image checks/changes/run.sh
```

## The truth

`checks/truth/run.sh` builds one image for each line of
[cases.txt](../checks/truth/cases.txt): public projects, loaded by a tag, by a
branch, by a tag that moves or was made again, and from a disk. `git` then says which commit each
load had, and SBOM is not asked for it.

The report counts how often each way to find a commit was right, silent or
wrong, for each way alone and for the bill. The check fails when:

- a commit in a bill is wrong;
- an unknown commit has no reason;
- a project that Metacello loaded is not in the bill, or was not measured;
- the code of an image is not the code of the commit that `git` names. This
  tests the truth itself.

```sh
export IMAGE_140=/path/Pharo.image VM_140=/path/pharo
checks/truth/run.sh /tmp/truth neocsv-tag-14 compatibility-moving-14
```

Without names it runs all the cases, which needs an image and a virtual machine
for each version of Pharo. It uses the network, and takes many minutes. The
projects can change, so only a few cases run in the workflows, and no merge waits
for them. [evidence.md](evidence.md) explains the ways to find a commit.
