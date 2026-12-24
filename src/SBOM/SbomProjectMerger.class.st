"
I make one component of two parts of a repository that turn out to be at the same commit. A commit names one history, so a part without an address takes the address of another part at its commit.

```smalltalk
SbomProjectMerger merge: projects
```
"
Class {
	#name : 'SbomProjectMerger',
	#superclass : 'Object',
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'merging' }
SbomProjectMerger class >> merge: aCollection [
	"The projects of aCollection, in their order, without the parts that others took"

	^ self new merge: aCollection
]

{ #category : 'private' }
SbomProjectMerger >> add: aProject to: aCollection [

	aCollection
		detect: [ :each | self is: aProject partOf: each ]
		ifFound: [ :each | each absorb: aProject ]
		ifNone: [ aCollection add: aProject ]
]

{ #category : 'testing' }
SbomProjectMerger >> is: aProject partOf: another [

	(aProject commit isKnown and: [ aProject commit value = another commit value ]) ifFalse: [ ^ false ].
	^ aProject provenance isUnknown or: [ another isAt: aProject origin ]
]

{ #category : 'merging' }
SbomProjectMerger >> merge: aCollection [

	| kept |
	kept := OrderedCollection new.
	aCollection select: [ :each | each provenance isKnown ] thenDo: [ :each | self add: each to: kept ].
	aCollection select: [ :each | each provenance isUnknown ] thenDo: [ :each | self add: each to: kept ].
	^ aCollection asArray select: [ :each | kept identityIncludes: each ]
]
