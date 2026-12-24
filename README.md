# SBOM for Pharo

[![Pharo](https://img.shields.io/badge/Pharo-13--15-%23aac9ff.svg)](https://github.com/pharo-project/pharo)
[![CI](https://github.com/Gabriel-Darbord/pharo-sbom/actions/workflows/ci.yml/badge.svg?branch=main&event=push)](https://github.com/Gabriel-Darbord/pharo-sbom/actions/workflows/ci.yml?query=branch%3Amain+event%3Apush)

SBOM lists the software inside a Pharo image, or behind a Pharo project: Pharo
itself, the virtual machine, its native libraries, the projects that were
loaded, and the packages that no project explains. It writes the list as a
software bill of materials in [CycloneDX](https://cyclonedx.org/), a format
that security tools read.

For each thing in the list, the file says how it is known: *read*, *computed*
or *unknown*. An unknown thing has a reason. SBOM never writes a guess.

## Load it

```smalltalk
Metacello new
	baseline: 'SBOM';
	repository: 'github://Gabriel-Darbord/pharo-sbom:main/src';
	load.
```

The group `Core` holds the library alone. The default group adds the command
and the tables of the inspector. SBOM depends on no other project.

## Use it

Inspect the bill of your image:

```smalltalk
Sbom new allowNetwork; ofImage
```

The inspector shows a table of the components, what is unknown in each, and
the file. To write the file:

```smalltalk
| bill |
bill := Sbom new allowNetwork; ofImage.
(bill documentIn: '1.7') writeTo: 'bom.json' asFileReference
```

Without `allowNetwork`, SBOM asks no server. It then knows less, and it hides
the name of each project that nothing shows to be public.

Or use the command, in an image that holds SBOM:

```sh
pharo --headless Pharo.image sbom --network --output bom.json
```

Its exit status is 0 when everything is known, 2 when something is unknown,
and 1 when it failed. On Pharo 13, write `clap sbom` in the place of `sbom`.

To describe the project in a folder without loading it:

```sh
pharo --headless Pharo.image sbom --folder path/to/clone --network --output bom.json
```

## What it does not do

- It holds no database of vulnerabilities. Give the file to a scanner. A
  scanner knows vulnerabilities of the native libraries, but none of Pharo
  projects: see [Scanners](docs/scanners.md).
- It cannot find what the image did not keep. See
  [What an image cannot tell](docs/limits.md).
- It changes nothing in the image, and nothing in Metacello, Iceberg or Pharo.

## Documentation

- [The command](docs/command.md): its options and its exit status
- [In GitHub Actions](docs/github-actions.md): an example of a workflow
- [Scanners](docs/scanners.md): what a scanner does with the file
- [How it knows](docs/evidence.md): how the commit of a project is found
- [What an image cannot tell](docs/limits.md)
- [What stays private](docs/privacy.md)
- [The file](docs/file.md): what each part of it means, and how to compare two
- [Checks](docs/checks.md): how SBOM itself is tested
- [Changelog](CHANGELOG.md)

## Related projects

[PackageUrl](https://github.com/udoschneider/PackageUrl) reads and writes
package URLs in Pharo, for more types than SBOM needs. No code of it is here.
