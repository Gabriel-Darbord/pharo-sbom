# What an image cannot tell

A bill says what the image kept. These things are lost, or were never there.

## About commits

- **Several commits can have the same code.** A commit that changes only a page
  of documentation leaves the packages as they were. When nothing else decides,
  the commit is unknown, and the reason names the commits that are possible.
- **A tag can be made again after the load**, even a full version such as
  `v1.2.3`. So the commit that it names now does not decide. The reason says
  which commit it is.
- **A commit can leave the server.** When the tag or the branch of the load is
  gone, or does not lead to the commit with the code any more, the commit is
  unknown. The same is true when the tag names another commit now. One case
  leaves no sign: the commit of the load is taken out of a branch, or its tag is
  made again on an older commit, and that older commit has the same code. SBOM
  then names the older one. The code is right, the commit is not the one of the
  load.
- **The code is compared, not the rest of the commit.** A bill says nothing
  about a file that is not Pharo code.

To be sure of a commit, load with Iceberg, or [watch the
load](evidence.md#note-the-commits-during-a-load).

## About packages

- **A package without a trace has no origin.** This is so for code that was
  filed in or made by hand. Some packages that come with Pharo have none
  either: the image that the Pharo project publishes did not keep it.
- **A change that was undone still counts as a change.** Monticello marks a
  package as changed, and does not take the mark away when the code is again as
  it was.
- **Code outside packages is not listed**: objects in the image, scripts in a
  playground, or a class that somebody removed.

## About who needs whom

The graph comes from the baselines, and from the groups that Metacello was
asked for. SBOM does not look for the senders and the references between
projects. When a baseline cannot be read to its end, the bill says that the
list of the dependencies is not complete.

## About native code

- Only the libraries in the folder of the virtual machine are listed. A library
  of the system that Pharo opens is not.
- A library that is built inside the virtual machine or a plugin is not seen.
- A library that cannot say its version has an unknown version.
- The licence of a native library is unknown, because its text does not come
  with it.

## About a folder

- The dependencies are the ones that a load would take *now*. A tag that moves
  gives another bill tomorrow.
- When two baselines ask for one project at two versions, Metacello decides
  during the load. The bill lists the project, and its commit is unknown.

## What would help in Pharo

SBOM changes nothing in these projects. These remarks are for their authors.

- **Metacello** could keep the commit of each load. The archive from GitHub
  names it. Today only the address stays in the image, with a tag or a branch.
- **Iceberg** has the commit, but only for what it loads itself. Images for CI
  often switch it off.
- **The builds of Pharo** could keep the commit of every project that they put
  in the image. A published image does not keep it for all of them.
- **The virtual machine** could give its whole commit. Today it gives the first
  digits.
