"
I load the project, which writes the software bill of materials of a Pharo image or of a Pharo project.

```smalltalk
Metacello new
	baseline: 'SBOM';
	repository: 'github://Gabriel-Darbord/pharo-sbom:main/src';
	load.
```

My groups are:
- `Core`: the library alone, without a window or a command;
- `default`: the library, its command and its table in the inspector;
- `Tests`: the tests, with what they test;
- `Checks`: what the scripts of the folder `checks` run in an image, with what they check.

"
Class {
	#name : 'BaselineOfSBOM',
	#superclass : 'BaselineOf',
	#category : 'BaselineOfSBOM',
	#package : 'BaselineOfSBOM'
}

{ #category : 'baselines' }
BaselineOfSBOM >> baseline: spec [

	<baseline>
	spec for: #common do: [
			spec
				package: 'SBOM';
				package: 'SBOM-Command' with: [ spec requires: #( 'SBOM' ) ];
				package: 'SBOM-UI' with: [ spec requires: #( 'SBOM' ) ];
				package: 'SBOM-Tests' with: [ spec requires: #( 'default' ) ];
				package: 'SBOM-Checks' with: [ spec requires: #( 'SBOM' ) ].
			spec
				group: 'Core' with: #( 'SBOM' );
				group: 'default' with: #( 'Core' 'SBOM-Command' 'SBOM-UI' );
				group: 'Tests' with: #( 'default' 'SBOM-Tests' );
				group: 'Checks' with: #( 'default' 'SBOM-Checks' ) ]
]
