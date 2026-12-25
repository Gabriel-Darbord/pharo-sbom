# The command

```sh
pharo --headless Pharo.image sbom --network --output bom.json
```

The image must hold SBOM. The command reads the image, writes the file, and
does not save the image.

On Pharo 13, the command needs one more word: `clap sbom` in the place of
`sbom`.

## Options

| Option | What it does |
| --- | --- |
| `--output FILE` | Writes to this file. Without it, the file goes to the standard output. |
| `--format 1.6` | The version of CycloneDX: 1.4, 1.5, 1.6 or 1.7. Without it, 1.7. |
| `--network` | Asks the servers for commits, tags and licences, without a name or a password. |
| `--show-private` | Names the repositories that nothing shows to be public. See [What stays private](privacy.md). |
| `--name NAME` | What the file calls the image or the project. |
| `--compare FILE` | Prints what changed since this older file. |
| `--accept NAME,NAME` | These components may have something unknown. |
| `--licences` | An unknown licence counts as something unknown. |
| `--help` | Prints the options. |

For the project in a folder, without loading it:

| Option | What it does |
| --- | --- |
| `--folder FOLDER` | Describes the project in this folder, and not the image. |
| `--baselines NAME,NAME` | The baselines to read, without `BaselineOf`. Without it, all of them. |
| `--groups NAME,NAME` | The groups that would be loaded. Without it, the default group. |
| `--pharo 14` | The version of Pharo that would load the project. Without it, the one of this image. |

A folder can hold a baseline that only the tests of the project use. Name the
right one with `--baselines`.

## Exit status

| Status | Meaning |
| --- | --- |
| 0 | The file is written, and everything is known. |
| 1 | The command failed, and there is no file. |
| 2 | The file is written, and something is unknown. |

The command prints each component with something unknown, and the reason, on
the standard error. Read the reason first. When you accept it, name the
component with `--accept`. The case of the letters does not count:

```sh
pharo --headless Pharo.image sbom --network --output bom.json --accept Athens-SVG,tty
```

These things count as unknown:

- the origin or the commit of a project;
- the origin of a package: nobody knows where it comes from;
- the version of the virtual machine or of a native library;
- for a folder, a baseline that could not be read to its end, a group that no
  baseline declares, or a package that is not in the files.

A licence that is not known does not count, unless you ask for it with
`--licences`: most native libraries come without the text of their licence.
