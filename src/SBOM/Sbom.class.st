"
I make the bill of materials of this image, or of a project in a folder.

```smalltalk
Sbom new ofImage.
Sbom new allowNetwork; ofImage.
Sbom new allowNetwork; ofFolder: '/path/to/clone' asFileReference
```

Without the network I say only what the image and its files hold. With it, I also find commits, licences and tags, and I learn which repositories everybody can read.

A bill can become public. So the name and the address of a repository stay out, unless something shows that the repository is public. `showPrivate` puts them in.
"
Class {
	#name : 'Sbom',
	#superclass : 'Object',
	#instVars : [
		'image',
		'network',
		'showsPrivate',
		'name'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'configuring' }
Sbom >> allowNetwork [

	network := SbomNetwork allowed
]

{ #category : 'private' }
Sbom >> billOf: components named: aString kind: aSymbol [

	^ SbomBill new
		  name: (name ifNil: [ aString ]);
		  kind: aSymbol;
		  components: components;
		  yourself
]

{ #category : 'configuring' }
Sbom >> image: anImage [

	image := anImage
]

{ #category : 'initialization' }
Sbom >> initialize [

	super initialize.
	network := SbomNetwork forbidden.
	image := SbomImage new.
	showsPrivate := false
]

{ #category : 'private' }
Sbom >> locate: projects [
	"A folder on this computer is not an address. When it is a clone, the repository it was cloned from is one."

	| checkout |
	checkout := SbomCheckoutEvidence image: image network: network.
	projects do: [ :each |
			(checkout provenanceOf: each) ifNotNil: [ :provenance |
					each
						provenance: provenance;
						name: provenance value name ] ]
]

{ #category : 'configuring' }
Sbom >> name: aString [
	"What the bill calls the image or the project. The name of the image file is not used by itself, because it can be private."

	name := aString
]

{ #category : 'accessing' }
Sbom >> ofImage [

	^ [ self billOf: self scanImage named: 'Pharo image' kind: #image ] ensure: [ network release ]
]

{ #category : 'private' }
Sbom >> scanImage [

	| components projects |
	components := (SbomImageScanner on: image) components.
	projects := components select: [ :each | each isProject ].
	(SbomCommitFinder image: image network: network) findIn: projects.
	self locate: projects.
	projects := SbomProjectMerger merge: projects.
	(SbomDependencyGraph projects: projects baselines: [ :each | image baselineNamed: each ]) connect.
	^ projects , (components reject: [ :each | each isProject ])
	  , (SbomMachineScanner version: image machineVersion directory: image machineDirectory) components
]

{ #category : 'configuring' }
Sbom >> showPrivate [
	"Put in the names and addresses of repositories that nothing shows to be public"

	showsPrivate := true
]
