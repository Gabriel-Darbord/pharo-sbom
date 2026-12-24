"
I compare two CycloneDX files: the components that were added, those that were removed, and what changed in the others. I print one line for each.

```smalltalk
SbomComparison from: (SbomDocument fromFile: old) to: (SbomDocument fromFile: new)
```
"
Class {
	#name : 'SbomComparison',
	#superclass : 'Object',
	#instVars : [
		'added',
		'removed',
		'changes'
	],
	#category : 'SBOM-CycloneDX',
	#package : 'SBOM',
	#tag : 'CycloneDX'
}

{ #category : 'instance creation' }
SbomComparison class >> from: aDocument to: aNewerDocument [

	^ self new setOld: aDocument components new: aNewerDocument components
]

{ #category : 'accessing' }
SbomComparison >> added [

	^ added
]

{ #category : 'converting' }
SbomComparison >> asString [

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'accessing' }
SbomComparison >> changes [
	"An `SbomChange` for each aspect of each component"

	^ changes
]

{ #category : 'private' }
SbomComparison >> compare: anOldComponent with: aNewComponent [

	| aspects |
	aspects := aNewComponent aspects.
	anOldComponent aspects keysAndValuesDo: [ :aspect :before |
			| after |
			after := aspects at: aspect.
			before asBag = after asBag ifFalse: [
					changes add: (SbomChange
							 of: aNewComponent
							 aspect: aspect
							 from: before
							 to: after) ] ]
]

{ #category : 'testing' }
SbomComparison >> isEmpty [
	"Whether the two files list the same things"

	^ added isEmpty and: [ removed isEmpty and: [ changes isEmpty ] ]
]

{ #category : 'accessing' }
SbomComparison >> removed [

	^ removed
]

{ #category : 'initialization' }
SbomComparison >> setOld: olds new: news [
	"A file can hold two versions of one component. Those that did not change find each other first."

	| rest |
	rest := olds asOrderedCollection.
	added := OrderedCollection new.
	changes := OrderedCollection new.
	(news reject: [ :each | self take: [ :old | old key = each key and: [ old version = each version ] ] of: each in: rest ])
		reject: [ :each | self take: [ :old | old key = each key ] of: each in: rest ]
		thenDo: [ :each | added add: each ].
	removed := rest
]

{ #category : 'private' }
SbomComparison >> take: aBlock of: aNewComponent in: olds [
	"Pair the component with the first old one for which aBlock is true. Answer whether there was one."

	| old |
	old := olds detect: aBlock ifNone: [ ^ false ].
	olds remove: old.
	self compare: old with: aNewComponent.
	^ true
]

{ #category : 'private' }
SbomComparison >> write: aCollection mark: aString on: aStream [

	aCollection do: [ :each |
			aStream
				<< aString;
				<< each displayName.
			each version ifNotNil: [ :version |
					aStream
						space;
						<< version ].
			aStream lf ]
]

{ #category : 'printing' }
SbomComparison >> writeOn: aStream [
	"One line for each difference: `+` for a new component, `-` for a lost one, `~` for a change"

	self write: added mark: '+ ' on: aStream.
	self write: removed mark: '- ' on: aStream.
	changes do: [ :each |
			aStream << '~ '.
			each writeOn: aStream.
			aStream lf ]
]
