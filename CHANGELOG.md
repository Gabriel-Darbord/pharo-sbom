# Changelog

The changes that people who use SBOM can see. The versions will follow
[Semantic Versioning](https://semver.org/).

## Unreleased

### Added

- List what a Pharo image is made of: Pharo, the virtual machine, its native
  libraries, the projects, and the packages that no project explains. Each fact
  says whether it was read, computed, or is unknown.
- Find the commit of each project, also when Iceberg did not load it.
  `SbomLoadRecorder` notes the commits during a load.
- Describe the project in a folder from its baselines, without loading it.
- Give each project its package URL, its version, its licence, the hash of its
  code, and what it needs.
- Write CycloneDX 1.4, 1.5, 1.6 and 1.7 in JSON. Read a file, and compare two.
- Hide the projects that nothing shows to be public.
- Add the command `sbom`, whose exit status says whether something is unknown.
- Show a bill as a table in the inspector.
