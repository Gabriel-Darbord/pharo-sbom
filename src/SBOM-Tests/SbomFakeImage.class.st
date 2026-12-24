"
I am an image that a test makes up: its packages, what Metacello registered, and the baselines.

```smalltalk
image := SbomFakeImage new.
image addPharoPackage: 'Kernel' at: time.
(image addPackage: 'Tool-Core') loadedAt: time.
image register: 'Tool' at: 'github://owner/tool:v1.0.0/src' declaring: #( 'Tool-Core' )
```
"
Class {
	#name : 'SbomFakeImage',
	#superclass : 'SbomImage',
	#instVars : [
		'registrations',
		'baselines',
		'icebergCommits',
		'folder'
	],
	#category : 'SBOM-Tests-Support',
	#package : 'SBOM-Tests',
	#tag : 'Support'
}

{ #category : 'adding' }
SbomFakeImage >> addPackage: aName [

	^ packages add: (SbomPackage named: aName)
]

{ #category : 'adding' }
SbomFakeImage >> addPackage: aName from: anAddress at: aDateAndTime [
	"A package that Metacello loaded without Iceberg"

	^ (self addPackage: aName)
		  origins: { (SbomOrigin fromAddress: anAddress) };
		  loadedAt: aDateAndTime;
		  yourself
]

{ #category : 'adding' }
SbomFakeImage >> addPharoPackage: aName at: aDateAndTime [
	"A package of the build of Pharo. The baseline of Pharo declares it."

	| baseline |
	baseline := baselines at: 'Pharo' ifAbsentPut: [ SbomBaseline new name: 'Pharo' ].
	baseline entryNamed: aName kind: #package.
	^ (self addPackage: aName)
		  loadedAt: aDateAndTime;
		  yourself
]

{ #category : 'accessing' }
SbomFakeImage >> baselineNamed: aString [

	^ baselines at: aString ifAbsent: [ nil ]
]

{ #category : 'accessing' }
SbomFakeImage >> baselineNames [

	^ baselines keys
]

{ #category : 'accessing' }
SbomFakeImage >> code: aCode of: aPackageName [

	codes at: aPackageName put: aCode
]

{ #category : 'accessing' }
SbomFakeImage >> codeOf: aPackage [

	^ codes at: aPackage name ifAbsent: [ SbomCode ofDefinitions: #(  ) ]
]

{ #category : 'adding' }
SbomFakeImage >> declare: aBaselineName packages: aCollection [

	| baseline |
	baseline := baselines at: aBaselineName ifAbsentPut: [ SbomBaseline new name: aBaselineName ].
	aCollection do: [ :each | baseline entryNamed: each kind: #package ].
	^ baseline
]

{ #category : 'accessing' }
SbomFakeImage >> directory [

	^ folder
]

{ #category : 'private' }
SbomFakeImage >> downloadFolders [

	^ { (folder / 'github-cache') }
]

{ #category : 'accessing' }
SbomFakeImage >> folder: aFileReference [

	folder := aFileReference
]

{ #category : 'accessing' }
SbomFakeImage >> icebergCommits [

	^ icebergCommits
]

{ #category : 'initialization' }
SbomFakeImage >> initialize [

	super initialize.
	packages := OrderedCollection new.
	registrations := OrderedCollection new.
	baselines := OrderedDictionary new.
	icebergCommits := Dictionary new.
	folder := FileSystem memory root
]

{ #category : 'accessing' }
SbomFakeImage >> licenceText [

	^ 'Pharo has its own text'
]

{ #category : 'accessing' }
SbomFakeImage >> machineDirectory [

	^ folder / 'machine'
]

{ #category : 'accessing' }
SbomFakeImage >> machineVersion [

	^ 'v12.0.6-beta+0.bebdbaca8 - Commit: bebdbaca8 - Date: 2025-01-01 10:00:00 +0100'
]

{ #category : 'accessing' }
SbomFakeImage >> packages [

	^ packages asArray sorted: #name ascending
]

{ #category : 'accessing' }
SbomFakeImage >> pharoCommit [

	^ String new: 40 withAll: $f
]

{ #category : 'accessing' }
SbomFakeImage >> pharoVersion [

	^ '14.0.0+build.1'
]

{ #category : 'adding' }
SbomFakeImage >> register: aBaselineName at: anAddress declaring: aCollection [

	self declare: aBaselineName packages: aCollection.
	^ registrations add: ((SbomBaselineEntry new setKind: #project name: aBaselineName)
			   baselineName: aBaselineName;
			   address: anAddress;
			   yourself)
]

{ #category : 'accessing' }
SbomFakeImage >> registrations [

	^ registrations
]

{ #category : 'accessing' }
SbomFakeImage >> repositoryFolders [

	^ #(  )
]
