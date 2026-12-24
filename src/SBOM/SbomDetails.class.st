"
I add to a project what follows from its commit: its version, its licence and the hash of its code.

- The version is a tag such as `v1.2.3` that points to the commit now. The tag that was asked for is not enough: it can have moved since the load.
- The licence is an SPDX name, when the licence files of the commit hold a text that `SbomLicenceText` knows.
- The hash is computed from the packages as they are, with the changes that somebody made. So two images with the same hash have the same code.

```smalltalk
(SbomDetails sources: sources network: network)
	describe: project
	code: [ :package | image codeOf: package ]
```
"
Class {
	#name : 'SbomDetails',
	#superclass : 'Object',
	#instVars : [
		'sources',
		'network'
	],
	#category : 'SBOM-Details',
	#package : 'SBOM',
	#tag : 'Details'
}

{ #category : 'instance creation' }
SbomDetails class >> sources: someSources network: aNetwork [

	^ self new setSources: someSources network: aNetwork
]

{ #category : 'accessing' }
SbomDetails >> describe: aProject code: aBlock [
	"aBlock answers the SbomCode of a package, or nil"

	aProject
		version: (self versionOf: aProject);
		licence: (self licenceOf: aProject);
		contentHash: (self hashOf: aProject packages code: aBlock)
]

{ #category : 'accessing' }
SbomDetails >> hashOf: packages code: aBlock [
	"The SHA-256 of one line for each package, by name: the name, a space and the hash of its code"

	| lines |
	packages ifEmpty: [ ^ SbomFact unknownBecause: 'The project has no package' ].
	lines := (packages sorted: #name ascending) collect: [ :each |
			         (aBlock value: each)
				         ifNil: [ ^ SbomFact unknownBecause: 'The code of ' , each name , ' was not found' ]
				         ifNotNil: [ :code | each name , ' ' , code sha256 , String lf ] ].
	^ SbomFact
		  compute: (SHA256 hashMessage: (String empty join: lines) utf8Encoded) hex
		  from: 'The SHA-256 of the code of its packages'
]

{ #category : 'testing' }
SbomDetails >> is: aVersion before: otherVersion [
	"By their numbers. Of two spellings of the same version, the one with a `v` is the last."

	| one other |
	one := self numbersOf: aVersion.
	other := self numbersOf: otherVersion.
	1 to: (one size min: other size) do: [ :index |
	(one at: index) = (other at: index) ifFalse: [ ^ (one at: index) < (other at: index) ] ].
	^ one size = other size
		  ifTrue: [ aVersion <= otherVersion ]
		  ifFalse: [ one size < other size ]
]

{ #category : 'testing' }
SbomDetails >> isVersion: aString [
	"Two numbers at least. A tag such as `v1` or `v1.x.x` moves from one version to the next."

	| numbers |
	numbers := (aString withoutPrefix: 'v') copyUpTo: $-.
	numbers := (numbers splitOn: $.) reject: [ :each | each isEmpty ].
	^ numbers size > 1 and: [ numbers allSatisfy: [ :each | each isAllDigits ] ]
]

{ #category : 'accessing' }
SbomDetails >> licenceIn: someProjectFiles [
	"Several files can give a choice, or can ask for all of them. Only a reader knows."

	| licences |
	licences := someProjectFiles licenceFiles collect: [ :each | (SbomLicenceText on: (self textOf: each)) licence ].
	licences ifEmpty: [ ^ SbomFact unknownBecause: 'The project has no licence file' ].
	^ (licences collect: [ :each | each value ] as: Set) size = 1
		  ifTrue: [ licences first ]
		  ifFalse: [ SbomFact unknownBecause: 'The project has several licence files, which do not hold the same known text' ]
]

{ #category : 'accessing' }
SbomDetails >> licenceOf: aProject [

	| files |
	aProject commit isUnknown ifTrue: [ ^ SbomFact unknownBecause: 'The commit is unknown, and with it the licence file' ].
	files := sources filesOf: aProject.
	^ files
		  ifNil: [ SbomFact unknownBecause: 'The files of the commit are not on this computer. ' , network silence ]
		  ifNotNil: [ self licenceIn: files ]
]

{ #category : 'private' }
SbomDetails >> numbersOf: aVersion [

	^ (((aVersion withoutPrefix: 'v') copyUpTo: $-) substrings: '.') collect: [ :each | each asInteger ]
]

{ #category : 'initialization' }
SbomDetails >> setSources: someSources network: aNetwork [

	sources := someSources.
	network := aNetwork
]

{ #category : 'private' }
SbomDetails >> textOf: aFileReference [
	"A licence can be older than UTF-8"

	| bytes |
	bytes := aFileReference binaryReadStreamDo: [ :stream | stream upToEnd ].
	^ [ bytes utf8Decoded ]
		  on: Error
		  do: [ bytes asString ]
]

{ #category : 'accessing' }
SbomDetails >> versionOf: aProject [

	| tags versions |
	aProject commit isUnknown ifTrue: [ ^ SbomFact unknownBecause: 'The commit is unknown, and with it the version' ].
	tags := (sources tagsOf: aProject) ifNil: [
		        ^ SbomFact unknownBecause: 'Nothing says which tags the commit has. ' , network silence ].
	versions := (tags select: [ :each | self isVersion: each ]) sorted: [ :one :other | self is: one before: other ].
	versions ifEmpty: [ ^ SbomFact unknownBecause: 'No tag that looks like a version points to the commit' ].
	^ SbomFact
		  read: ((versions includes: aProject referenceAsked)
				   ifTrue: [ aProject referenceAsked ]
				   ifFalse: [ versions last ])
		  from: 'This tag points to the commit'
]
