"
I am one thing the bill says about a component, together with how it is known.

A fact is:
- *read*, when the image or a file says it;
- *computed*, when several things that were read lead to it, and none of them leaves another answer open. The explanation says which things;
- *unknown*, with the reason. A guess is unknown too: it has no value here, even when it is a good one.

My explanation is one sentence for the reader of the bill. It never holds a path. It can name a baseline or a commit, so a hidden project keeps it out: see `SbomProject>>#shown:`.

```smalltalk
(SbomFact read: '11e274d' from: 'Iceberg recorded it when it loaded the package') isKnown.
(SbomFact unknownBecause: 'the tag moves') value ""nil""
```
"
Class {
	#name : 'SbomFact',
	#superclass : 'Object',
	#instVars : [
		'value',
		'certainty',
		'explanation'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'instance creation' }
SbomFact class >> compute: anObject from: aText [

	^ self new setValue: anObject certainty: #computed explanation: aText
]

{ #category : 'instance creation' }
SbomFact class >> read: anObject from: aText [

	^ self new setValue: anObject certainty: #read explanation: aText
]

{ #category : 'instance creation' }
SbomFact class >> unknownBecause: aText [

	^ self new setValue: nil certainty: #unknown explanation: aText
]

{ #category : 'accessing' }
SbomFact >> certainty [

	^ certainty
]

{ #category : 'enumerating' }
SbomFact >> collect: aBlock [
	"The same fact with what aBlock answers for my value"

	^ self ifKnown: [ self class new setValue: (aBlock value: value) certainty: certainty explanation: explanation ]
]

{ #category : 'accessing' }
SbomFact >> explanation [

	^ explanation
]

{ #category : 'enumerating' }
SbomFact >> ifKnown: aBlock [
	"What aBlock answers for my value, or myself when I am unknown"

	^ self isKnown
		  ifTrue: [ aBlock cull: value ]
		  ifFalse: [ self ]
]

{ #category : 'evaluating' }
SbomFact >> ifUnknown: aBlock [
	"Myself when I am known, otherwise what aBlock answers"

	^ self isKnown
		  ifTrue: [ self ]
		  ifFalse: [ aBlock value ]
]

{ #category : 'testing' }
SbomFact >> isKnown [

	^ certainty ~= #unknown
]

{ #category : 'testing' }
SbomFact >> isUnknown [

	^ self isKnown not
]

{ #category : 'printing' }
SbomFact >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		nextPutAll: certainty.
	value ifNotNil: [
			aStream space.
			value printOn: aStream ].
	aStream
		nextPutAll: ': ';
		nextPutAll: explanation;
		nextPut: $)
]

{ #category : 'initialization' }
SbomFact >> setValue: anObject certainty: aSymbol explanation: aText [

	value := anObject.
	certainty := aSymbol.
	explanation := aText
]

{ #category : 'accessing' }
SbomFact >> value [
	"What is known, or nil"

	^ value
]
