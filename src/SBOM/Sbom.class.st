"
I make the bill of materials of this image, or of a project in a folder.

```smalltalk
Sbom new ofImage.
Sbom new allowNetwork; ofImage.
Sbom new
	allowNetwork;
	baselines: #( 'Tool' );
	groups: #( 'Core' );
	ofFolder: '/path/to/clone' asFileReference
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
		'name',
		'pharoVersion',
		'baselines',
		'groups'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'accessing' }
Sbom class >> repositoryUrl [
	"Where this library comes from. Each document names it as the tool that made the document."

	^ 'https://github.com/Gabriel-Darbord/pharo-sbom'
]

{ #category : 'configuring' }
Sbom >> allowNetwork [

	network := SbomNetwork allowed
]

{ #category : 'configuring' }
Sbom >> baselines: aCollection [
	"The baselines of a folder to start from, by their names after `BaselineOf`. Without them, all."

	baselines := aCollection
]

{ #category : 'private' }
Sbom >> billOf: components [

	^ SbomBill new
		  name: name;
		  components: components;
		  yourself
]

{ #category : 'private' }
Sbom >> describe: projects from: aScanner [

	| sources details clones |
	clones := aScanner clone ifNil: [ #(  ) ] ifNotNil: [ :clone | { clone } ].
	sources := SbomSources clones: clones network: network.
	details := SbomDetails sources: sources network: network.
	[
		projects do: [ :each | details describe: each code: [ :package | aScanner codeOf: package in: each ] ].
		projects first licence: (details licenceIn: (aScanner filesOf: projects first)) ] ensure: [ sources release ]
]

{ #category : 'private' }
Sbom >> describe: projects in: anImage [
	"The commit of Pharo names its code. The other projects can hold changes, so their code gets a hash."

	| sources details |
	sources := SbomSources image: anImage network: network.
	details := SbomDetails sources: sources network: network.
	[
		projects do: [ :each |
				each isPharo
					ifTrue: [ each licence: (SbomLicenceText on: anImage licenceText) licence ]
					ifFalse: [ details describe: each code: [ :package | anImage codeOf: package ] ] ] ] ensure: [ sources release ]
]

{ #category : 'configuring' }
Sbom >> groups: aCollection [
	"The groups of a folder to load. Without them, the default one."

	groups := aCollection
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
	pharoVersion := SystemVersion current major.
	showsPrivate := false
]

{ #category : 'private' }
Sbom >> locate: projects [
	"A folder on this computer is not an address. When it is a clone, the repository it was cloned from is one."

	| checkout |
	checkout := SbomCheckoutEvidence image: image network: network.
	projects select: [ :each | each origin isNotNil and: [ each origin isDisk ] ] thenDo: [ :each |
			(checkout provenanceOf: each)
				ifNil: [
				each provenance: (SbomFact unknownBecause: 'The project was loaded from a folder, and nothing names a server for it') ]
				ifNotNil: [ :provenance |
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
Sbom >> ofFolder: aFileReference [
	"The bill of the project in the folder. Its dependencies are the ones that a load would take now."

	| scanner projects |
	scanner := SbomFolderScanner new
		           folder: aFileReference asFileReference;
		           network: network;
		           pharoVersion: pharoVersion;
		           baselines: baselines;
		           groups: groups;
		           yourself.
	^ [
		  projects := scanner components.
		  self protect: projects.
		  self describe: projects from: scanner.
		  (self billOf: projects allButFirst)
			  subject: projects first;
			  yourself ] ensure: [ network release ]
]

{ #category : 'accessing' }
Sbom >> ofImage [
	"The bill of the image"

	^ [ self billOf: self scanImage ] ensure: [ network release ]
]

{ #category : 'configuring' }
Sbom >> pharoVersion: aNumber [
	"The version of Pharo, such as 14, for which the baselines of a folder are read. Without it, the one of this image."

	pharoVersion := aNumber
]

{ #category : 'private' }
Sbom >> protect: projects [

	| privacy |
	privacy := SbomPrivacy network: network.
	showsPrivate
		ifTrue: [ privacy judge: projects ]
		ifFalse: [ privacy protect: projects ]
]

{ #category : 'private' }
Sbom >> scanImage [

	| components projects packages |
	components := (SbomImageScanner on: image) components.
	projects := components select: [ :each | each isProject ].
	packages := components reject: [ :each | each isProject ].
	(SbomCommitFinder image: image network: network) findIn: projects.
	self locate: projects.
	projects := SbomProjectMerger merge: projects.
	(SbomDependencyGraph projects: projects baselines: [ :each | image baselineNamed: each ]) connect.
	self protect: projects.
	self describe: projects in: image.
	packages do: [ :each |
		each contentHash: (SbomFact compute: (image codeOf: each package) sha256 from: 'The SHA-256 of the code of the package') ].
	^ projects , packages , (SbomMachineScanner version: image machineVersion directory: image machineDirectory) components
]

{ #category : 'configuring' }
Sbom >> showPrivate [
	"Put in the names and addresses of repositories that nothing shows to be public"

	showsPrivate := true
]
