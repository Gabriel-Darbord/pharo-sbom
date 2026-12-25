"
I find the commit of each project that the image kept without one. I ask each `SbomCommitEvidence` in turn, the surest first, and I stop at the first that knows. When none does, the project keeps the reasons of all.

```smalltalk
(SbomCommitFinder image: SbomImage new network: SbomNetwork allowed) findIn: projects
```
"
Class {
	#name : 'SbomCommitFinder',
	#superclass : 'Object',
	#instVars : [
		'ways'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'instance creation' }
SbomCommitFinder class >> image: anImage network: aNetwork [

	^ self new setWays: (self wayClasses collect: [ :each | each image: anImage network: aNetwork ])
]

{ #category : 'accessing' }
SbomCommitFinder class >> wayClasses [
	"From the one that only reads to the one that downloads most"

	^ {
		  SbomAddressEvidence.
		  SbomNoteEvidence.
		  SbomDownloadEvidence.
		  SbomCheckoutEvidence.
		  SbomCodeEvidence }
]

{ #category : 'accessing' }
SbomCommitFinder >> commitOf: aProject [

	| reasons |
	reasons := OrderedCollection new.
	ways select: [ :way | way isFor: aProject ] thenDo: [ :way |
			| fact |
			fact := way factFor: aProject.
			fact isKnown ifTrue: [ ^ fact ].
			reasons add: fact explanation ].
	^ SbomFact unknownBecause: (reasons ifEmpty: [ 'Nothing says which commit was loaded' ] ifNotEmpty: [ '. ' join: reasons ])
]

{ #category : 'accessing' }
SbomCommitFinder >> findIn: aCollection [
	"Give each project of aCollection the commit it lacks"

	aCollection select: [ :each | each commit isUnknown ] thenDo: [ :each | each commit: (self commitOf: each) ]
]

{ #category : 'initialization' }
SbomCommitFinder >> setWays: aCollection [

	ways := aCollection
]
