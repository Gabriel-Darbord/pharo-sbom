"
I write down the commits of what Metacello loads, while it is still easy to know them.

```smalltalk
SbomLoadRecorder record: [
	Metacello new
		baseline: 'Mustache';
		repository: 'github://noha/mustache:v1.0/repository';
		load ]
```

Iceberg keeps the commit of what it loads, but it does not load everything: some images switch it off, and a folder on disk has no commit for Metacello. Right after the load, the download is on disk and the tags of the server did not move yet, so I can find the commit that nobody could find later.

I use the network, as the load itself does. I keep my notes on my class side, so they are saved with the image. I change nothing in Metacello.
"
Class {
	#name : 'SbomLoadRecorder',
	#superclass : 'Object',
	#classInstVars : [
		'notes'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'accessing' }
SbomLoadRecorder class >> commitOf: aPackage [
	"The commit noted for the load the package comes from, or nil"

	| note |
	note := self notes at: aPackage name ifAbsent: [ ^ nil ].
	^ note key = aPackage loadedAt ifTrue: [ note value ]
]

{ #category : 'accessing' }
SbomLoadRecorder class >> forget [
	"Drop every note"

	notes := nil
]

{ #category : 'recording' }
SbomLoadRecorder class >> noteCommit: aCommit for: aPackage [

	self notes at: aPackage name put: aPackage loadedAt -> aCommit
]

{ #category : 'accessing' }
SbomLoadRecorder class >> notes [
	"The time of the load and the commit, by the name of the package"

	^ notes ifNil: [ notes := Dictionary new ]
]

{ #category : 'recording' }
SbomLoadRecorder class >> record: aBlock [
	"Run the load in aBlock, write down the commits of what it loaded, and answer what aBlock answers"

	^ self new record: aBlock
]

{ #category : 'private' }
SbomLoadRecorder >> commitOf: aProject in: anImage network: aNetwork [
	"What the server says now is enough at this moment only: the tag had no time to move. A clone on disk is where the load left it."

	{
		SbomAddressEvidence.
		SbomDownloadEvidence.
		SbomCheckoutEvidence } do: [ :way |
			| fact |
			fact := (way image: anImage network: aNetwork) factFor: aProject.
			fact isKnown ifTrue: [ ^ fact ] ].
	^ (SbomServerEvidence image: anImage network: aNetwork) confirmedFactFor: aProject
]

{ #category : 'testing' }
SbomLoadRecorder >> is: aProject newerThan: aDictionary [

	^ aProject packages anySatisfy: [ :each |
		  each loadedAt isNotNil and: [ (aDictionary at: each name ifAbsent: [ nil ]) ~= each loadedAt ] ]
]

{ #category : 'private' }
SbomLoadRecorder >> loadTimes [

	| times |
	times := Dictionary new.
	SbomImage new packages do: [ :each | each loadedAt ifNotNil: [ :time | times at: each name put: time ] ].
	^ times
]

{ #category : 'private' }
SbomLoadRecorder >> noteLoadsAfter: aDictionary [
	"The projects without a commit that have a package loaded since then"

	| image network |
	image := SbomImage new.
	network := SbomNetwork allowed.
	[
		(SbomImageScanner on: image) components
			select: [ :each | each isProject and: [ each commit isUnknown and: [ self is: each newerThan: aDictionary ] ] ]
			thenDo: [ :project |
					(self commitOf: project in: image network: network) ifKnown: [ :commit |
						project packages do: [ :each | self class noteCommit: commit for: each ] ] ] ] ensure: [ network release ]
]

{ #category : 'recording' }
SbomLoadRecorder >> record: aBlock [

	| before result |
	before := self loadTimes.
	result := aBlock value.
	self noteLoadsAfter: before.
	^ result
]
