# What stays private

A bill can become public: it is attached to a release, or kept by CI. So the
file never holds:

- a path of your computer;
- your user name, or a user name or a password inside an address;
- the name, the address, the commit or the names of the packages of a private
  repository.

SBOM reads the whole document before it gives it to you. When it finds one of
these things, it stops with an error, and there is no file.

## Which repository is public

A project keeps its name when one of these is true:

- the build of Pharo loads its repository;
- it is the repository of SBOM;
- its server shows the repository to somebody that it does not know. This needs
  the network. SBOM asks without your name, your password or your keys;
- Metacello downloaded it from GitHub, which it does without a password. This
  counts only without the network. It says that the repository was public on the
  day of the load, and it can be private now. With the network, the answer of
  the server decides.

Any other project gets an alias, such as `private-project-1`. The file still
holds the hash of its code, its licence and the number of its packages, and it
says that the origin is unknown. When its commit or its dependencies are unknown,
the reason stays out too, because it can name a commit or a baseline. Use
`--show-private` to read it. The command follows the same rules for what it
prints.

A repository behind a plain web address has an alias too, because SBOM does not
ask such a server.

The number in an alias belongs to one file. When a project is added or removed,
the numbers of the others can change in the next file.

## Show the names

```smalltalk
Sbom new allowNetwork; showPrivate; ofImage
```

or `--show-private` for the command. The names and addresses of the
repositories are then in the file. Paths and passwords never are.

## What to look at yourself

- A package that no project explains is listed by its name. So is a file of the
  virtual machine. SBOM cannot know that such a name is a secret.
- The name of the image file is not used. `--name` writes the name that you
  choose.
