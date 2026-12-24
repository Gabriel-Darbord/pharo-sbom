# Scanners

A scanner of vulnerabilities reads the file and compares each component with a
database. SBOM has no database.

With [grype](https://github.com/anchore/grype):

```sh
grype sbom:bom.json
```

What to expect:

- **Native libraries**: a scanner can find vulnerabilities of OpenSSL, libgit2,
  libpng and the others. The file gives each one its CPE, the name that
  databases use, and the version that the library itself answers. Look at each
  finding: Pharo may not use the part of the library that has the problem.
- **Pharo projects**: no database lists them. A scanner lists the projects and
  finds nothing. This does not mean that they are safe. It means that nobody
  wrote a report in a place that a scanner reads.

`grype sbom:bom.json -o cyclonedx-json` writes the list of all components, with
the vulnerabilities added.

Some scanners leave out what they have no database for. Trivy, for example,
does not list the components of type `pkg:github`. Use one that reads CPE
names.

A scanner that reads only older versions of CycloneDX needs `--format`. See
[The command](command.md).
