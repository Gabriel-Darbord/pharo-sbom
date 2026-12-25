# In GitHub Actions

This workflow loads a project with
[smalltalkCI](https://github.com/hpi-swa/smalltalkCI), adds SBOM to the same
image, and keeps the file with the run.

```yaml
name: SBOM

on:
  push:
    branches: [ main ]

permissions:
  contents: read

jobs:
  sbom:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
      - uses: hpi-swa/setup-smalltalkCI@c0a3a3b942ac515b6c3846ca2f65802d353757ef # 1.6.3
        with:
          smalltalk-image: Pharo64-14
      - name: Load the project and run its tests
        run: smalltalkci -s Pharo64-14
        shell: bash
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
      - name: Add SBOM to the image
        run: >-
          "$SMALLTALK_CI_VM" "$SMALLTALK_CI_IMAGE" eval --save
          "Metacello new baseline: 'SBOM'; repository: 'github://Gabriel-Darbord/pharo-sbom:main/src'; load"
      - name: Write the file
        run: >-
          "$SMALLTALK_CI_VM" "$SMALLTALK_CI_IMAGE" sbom
          --network --name my-project --output "$PWD/bom.json"
      - uses: actions/upload-artifact@cf430e030ddbb5b0abf93d22962f4752f3646cd9 # v7.0.2
        if: ${{ !cancelled() }}
        with:
          name: sbom
          path: bom.json
```

What to know:

- smalltalkCI loads its own packages in the image, so the file lists them. They
  have no origin, because smalltalkCI loads them from a folder. Accept them by
  name with `--accept`, or make the file from the image that you deliver.
- The step fails when something is unknown. The file is there all the same,
  and the next step keeps it. Read the reasons in the log, then accept those
  that you agree with.
- The project comes from the checkout, so its commit is the commit of the run.
- For a repository that is not public, the file holds an alias in the place of
  its name. `--show-private` writes the name. Do this only when everybody who
  can read the file may know it.

## Without loading the project

`--folder` reads the baselines of the checkout. The project is not loaded, so
the image needs SBOM only:

```yaml
      - name: Write the file
        run: >-
          "$SMALLTALK_CI_VM" "$SMALLTALK_CI_IMAGE" sbom
          --folder "$PWD" --network --output "$PWD/bom.json"
```

The dependencies are then the ones that a load would take now. The file does
not list Pharo, the virtual machine and the native libraries.
