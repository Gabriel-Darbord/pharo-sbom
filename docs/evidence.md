# How it knows

Each fact in a bill has one of three states:

- **read**: the image or a file says it;
- **computed**: several things that were read lead to it, and none of them leaves
  another answer open. The bill says which things;
- **unknown**: nothing decides. The reason is one sentence.

When two answers are possible, SBOM does not choose. The answer is unknown,
and the reason names what is possible. A good guess is still a guess.

## Which project a package belongs to

An image keeps, for each package, a time of load and often an address or a
commit. Metacello keeps the address of each project that it loaded. SBOM puts
each package in the first place that fits:

1. **Pharo**, when a baseline that comes with Pharo declares the package, or
   when the package was loaded while Pharo itself was built.
2. **A project**, when the image kept the address or the commit of the load,
   or when a project that Metacello registered declares the package.
3. **Nothing**. The package stands alone in the bill, without an origin.
   Somebody made it by hand, filed it in, or loaded it from a place that the
   image did not keep.

## Which commit a project has

A tag or a branch is not a commit: both can move after the load. SBOM asks
these witnesses in this order, and stops at the first that knows:

1. **Iceberg.** When Iceberg loaded the project, the image holds the commit.
2. **The address**, when somebody loaded the project by its commit.
3. **The notes** of a load that was watched. See below.
4. **The clone** on the same computer that the project was loaded from. The log
   of git says where the clone was at the time of the load. The commit counts
   only when it holds the code of the image. When the log does not go back so
   far, the only commit with this code counts, if the clone is still at it.
5. **The download** that Metacello left next to the image. The name of its
   folder holds the first digits of the commit. It counts only when its code is
   the code of the image.
6. **The code.** SBOM compares the code of the image with every commit of the
   repository. The commit is known when all of this is true:
   - only one commit has this code;
   - it was made before the load;
   - the branch that was asked for still has it in its history, or the tag that
     was asked for names it now.

   A tag that names another commit now was made again since the load. The commit
   that it named then can be gone from the server, so the answer is unknown.
   [One case](limits.md#about-commits) can still give another commit with the
   same code.

The last two need the network to give a whole commit.

When several commits have the code, the commit is unknown, and the reason names
them. The clocks of two computers can differ, so a commit made less than a day
after the load is one of the possible ones too.

The commit that a tag names on the server today is never the answer by itself,
and it does not decide between several commits. It is right most of the time,
and wrong without a sign when the tag moved. A full version such as `v1.2.3` can
be made again too. The [truth check](checks.md) measures this. When the tag names
one of the possible commits, the reason says so, and you can decide.

A package that was changed after the load does not take part in the comparison
of the code. The bill reports it as changed.

## Note the commits during a load

After a load, some commits cannot be found. During the load it is easy. Load
SBOM first, then load your project like this:

```smalltalk
SbomLoadRecorder record: [
	Metacello new
		baseline: 'Mustache';
		repository: 'github://noha/mustache:v1.4/repository';
		load ]
```

The notes stay in the image, and a later bill reads them. The recorder uses the
network, as the load does. It changes nothing in Metacello.

## A project in a folder

`Sbom new ofFolder:` and `--folder` read the baselines from their source. Their
code never runs, so you can read a project that you do not trust. SBOM follows
the groups that a load would take, for one version of Pharo. With the network,
it finds the commit of each dependency, reads the baseline there, and goes on.

The project has something unknown, and the bill gives the reason, when:

- a baseline does something that SBOM cannot follow;
- a load asks for a group or a package that the baseline does not declare;
- a package of the baseline is not in the files of the repository;
- a baseline takes far more steps than any known one, or never ends. SBOM stops
  there. Each part of the code counts, each time that SBOM looks at it.

Without the network, the direct dependencies are listed, and their commits are
unknown.

## The version, the licence and the libraries

- **Version of a project**: a tag that names the commit now. Without such a
  tag, the file holds the commit as the version.
- **Licence**: the SPDX name, when the licence file of the commit has all the
  words of a text that SPDX publishes, and nothing more. A file with other
  terms is unknown. The texts of GPL, LGPL and AGPL are unknown too: the same
  text serves for "this version only" and for "this version or later". The
  texts are those of
  [license-list-data](https://github.com/spdx/license-list-data) v3.27.0. Only
  a hash of each is in the code.
- **Native libraries**: SBOM calls the function of the library that answers its
  version. The number in the name of a file is not the version of the library.
