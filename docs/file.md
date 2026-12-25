# The file

The file is [CycloneDX](https://cyclonedx.org/specification/overview/) in JSON.
SBOM writes the versions 1.4, 1.5, 1.6 and 1.7 of the format. Use the newest
that your tools read.

```smalltalk
bill := Sbom new ofImage.
bill json.
(bill documentIn: '1.5') writeTo: 'bom.json' asFileReference
```

The same image gives the same file, except for `serialNumber` and
`metadata.timestamp`.

## Where things are

| Thing | Where |
| --- | --- |
| The image, or the project of the folder | `metadata.component` |
| Pharo, the projects, the virtual machine, the libraries, the packages without a project | `components` |
| The address | `purl` and `externalReferences` |
| The commit | `pharo:commit`, and `swhid` since version 1.6 |
| The version | `version`: a tag that names the commit, or else the commit |
| The licence | `licenses`, as an SPDX name |
| Who needs whom | `dependencies`. `compositions` says for which components the list is complete |
| Packages changed after the load | `pedigree`, and `pharo:package:changed` |
| The files of a native library | `components` inside the library |

An older version of the format has no place for some of these. Nothing is lost
in silence: the properties below are in every version.

## The hashes

- For a native library, `hashes` is the SHA-256 of its file. A library with
  several files has a hash for each of them.
- For a package, it is the SHA-256 of its code: the definitions of its classes
  and the source of its methods, sorted, without dates and authors.
- For a project, it is the SHA-256 of one line for each package: its name, a
  space and its hash.

The hash of a project is the hash of the code *in the image*, with its changes.
It is not the hash of an archive that you can download.

## Properties

CycloneDX has no field for what is special to Pharo. These things are in
`properties`:

| Name | Value |
| --- | --- |
| `pharo:kind` | What the component is: `project` (Pharo too), `package`, `library` or `virtual-machine` |
| `pharo:commit` | The commit |
| `pharo:requested` | The tag or the branch that was asked for. It is not proof of what was loaded |
| `pharo:loaded` | A baseline, and the groups that were asked of it |
| `pharo:system` | A version of Pharo that the baseline names |
| `pharo:package` | A package of the project |
| `pharo:package:changed` | A package that was changed after the load |
| `pharo:package:count` | How many packages a project without a name has |
| `pharo:note` | A sentence for the reader |
| `pharo:known:origin`, `:commit`, `:version`, `:licence`, `:dependencies` | How the thing is known: `read`, `computed` or `unknown`, a colon and the reason |

## Compare two files

```smalltalk
| old new |
old := SbomDocument fromFile: 'old.json' asFileReference.
new := SbomDocument fromFile: 'new.json' asFileReference.
(old compareWith: new) asString
```

The answer has one line for each component that was added (`+`) or removed
(`-`), and for each thing that changed in the others (`~`). The two files can
come from other tools. `--compare` of [the command](command.md) does the same.
