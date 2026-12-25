"
I am what a baseline declares for one version of Pharo: its packages, its groups and the projects it depends on. SbomBaselineReader fills me without running the code of the baseline.

```smalltalk
baseline := SbomBaselineReader readClass: BaselineOfSpec2.
baseline projects collect: [ :each | each address ].
baseline entriesReachedFrom: #( 'default' ).
baseline undeclaredNamesReachedFrom: #( 'default' ).
baseline systems.
```

`systems` are the names the baseline gives to `for:do:`, such as `common` or `pharo13.x`: the versions of Pharo it says something about.

My doubts are sentences on what the reader could not follow. My entries are complete when there are none, and when a load asks for no name that I do not declare.
"
Class {
	#name : 'SbomBaseline',
	#superclass : 'Object',
	#instVars : [
		'name',
		'entries',
		'doubts',
		'systems'
	],
	#category : 'SBOM-Checkout',
	#package : 'SBOM',
	#tag : 'Checkout'
}

{ #category : 'adding' }
SbomBaseline >> addDoubt: aString [

	(doubts includes: aString) ifFalse: [ doubts add: aString ]
]

{ #category : 'adding' }
SbomBaseline >> addEntry: anEntry [

	entries at: anEntry name put: anEntry
]

{ #category : 'adding' }
SbomBaseline >> addSystems: aCollection [

	aCollection do: [ :each | (systems includes: each) ifFalse: [ systems add: each ] ]
]

{ #category : 'accessing' }
SbomBaseline >> doubts [

	^ doubts
]

{ #category : 'querying' }
SbomBaseline >> entriesReachedFrom: aCollection [
	"The packages and projects loaded when someone asks for the names in aCollection. nil or an empty one asks for the default group, which is everything when the baseline has none."

	^ self entriesReachedFrom: aCollection undeclared: [ :missing |  ]
]

{ #category : 'querying' }
SbomBaseline >> entriesReachedFrom: aCollection undeclared: aBlock [
	"The same, and aBlock gets each name that is asked for and that I do not declare"

	| reached asked pending |
	reached := OrderedCollection new.
	pending := OrderedCollection new.
	asked := Set new.
	pending addAll: (aCollection isEmptyOrNil
			 ifTrue: [ #( 'default' ) ]
			 ifFalse: [ aCollection ]).
	[ pending isEmpty ] whileFalse: [
			| entryName |
			entryName := pending removeFirst asString.
			(asked includes: entryName) ifFalse: [
					asked add: entryName.
					(self entryNamed: entryName)
						ifNil: [ pending addAll: (self namesBehind: entryName undeclared: aBlock) ]
						ifNotNil: [ :entry |
								reached add: entry.
								pending addAll: entry needs ] ] ].
	^ reached reject: [ :each | each isGroup ]
]

{ #category : 'accessing' }
SbomBaseline >> entryNamed: aString [
	"The entry of that name, or nil"

	^ entries at: aString ifAbsent: [ nil ]
]

{ #category : 'accessing' }
SbomBaseline >> entryNamed: aString kind: aSymbol [
	"The entry of that name, made when it is new. The baseline of another version of Pharo adds to the same entry."

	^ entries at: aString ifAbsentPut: [ SbomBaselineEntry new setKind: aSymbol name: aString ]
]

{ #category : 'accessing' }
SbomBaseline >> groups [

	^ entries values select: [ :each | each isGroup ]
]

{ #category : 'initialization' }
SbomBaseline >> initialize [

	super initialize.
	entries := OrderedDictionary new.
	doubts := OrderedCollection new.
	systems := OrderedCollection new
]

{ #category : 'accessing' }
SbomBaseline >> name [

	^ name
]

{ #category : 'accessing' }
SbomBaseline >> name: aString [

	name := aString
]

{ #category : 'private' }
SbomBaseline >> namesBehind: aName undeclared: aBlock [
	"Two names mean everything when I do not declare them"

	(#( 'ALL' 'default' ) includes: aName) ifTrue: [ ^ self packages , self projects collect: [ :each | each name ] ].
	aBlock value: aName.
	^ #(  )
]

{ #category : 'accessing' }
SbomBaseline >> packages [

	^ entries values select: [ :each | each isPackage ]
]

{ #category : 'printing' }
SbomBaseline >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: name asString;
		nextPut: $)
]

{ #category : 'accessing' }
SbomBaseline >> projects [

	^ entries values select: [ :each | each isProject ]
]

{ #category : 'removing' }
SbomBaseline >> removeEntryNamed: aString [

	entries removeKey: aString ifAbsent: [ ]
]

{ #category : 'accessing' }
SbomBaseline >> systems [

	^ systems
]

{ #category : 'querying' }
SbomBaseline >> undeclaredNamesReachedFrom: aCollection [
	"The names that such a load asks for and that I do not declare. Metacello stops at one, so nobody can say what it would load."

	| missing |
	missing := OrderedCollection new.
	self entriesReachedFrom: aCollection undeclared: [ :each | missing add: each ].
	^ missing
]
