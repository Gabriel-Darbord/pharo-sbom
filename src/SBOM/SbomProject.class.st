"
I am the code of one git repository at one commit: Pharo itself, or a project Metacello or Iceberg loaded. One repository can hold several baselines, so I have the names of all those that were loaded.

`references` are the tags or branches that were asked for. They say what someone wanted, not what was loaded.

`isDeclared` says that I am known from a baseline that somebody read, and not from an image. My packages are then the ones that a load would take, and `systems` the versions of Pharo that my baselines name.

`dependencies` is a fact on whether everything I need is listed. It is unknown when a baseline could not be read to its end. In an image this loses only who needs whom. For a declared project it can lose a component, so it is a gap.

`publicity` is a fact on whether everyone can read the repository. Until it is known to be true, I am private: a bill calls me by my `alias`, such as `private-project-1`, and holds neither my name, nor my address, nor the names of my packages.
"
Class {
	#name : 'SbomProject',
	#superclass : 'SbomComponent',
	#instVars : [
		'packages',
		'baselineNames',
		'references',
		'loads',
		'publicity',
		'alias',
		'dependencies',
		'isDeclared',
		'systems'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'adding' }
SbomProject >> absorb: aProject [
	"Take what aProject holds: it is another part of my repository, at my commit"

	packages := (packages , aProject packages) asOrderedCollection sort: #name ascending.
	aProject baselineNames do: [ :each |
			self addBaselineName: each.
			(aProject loadsOf: each) ifNotNil: [ :asked | self addLoads: asked for: each ] ].
	aProject references do: [ :each | self addReference: each ].
	aProject notes do: [ :each | self addNote: each ]
]

{ #category : 'visiting' }
SbomProject >> acceptVisitor: aVisitor [

	^ aVisitor visitProject: self
]

{ #category : 'adding' }
SbomProject >> addBaselineName: aString [

	(baselineNames includes: aString) ifFalse: [ baselineNames add: aString ]
]

{ #category : 'adding' }
SbomProject >> addDoubt: aString of: aBaselineName [
	"Something in a baseline could not be followed"

	| reason |
	reason := String streamContents: [ :stream |
			          stream
				          nextPutAll: 'BaselineOf';
				          nextPutAll: aBaselineName;
				          nextPutAll: ' is not fully understood: ';
				          nextPutAll: aString ].
	dependencies isKnown ifTrue: [ dependencies := SbomFact unknownBecause: reason ].
	self addNote: reason
]

{ #category : 'adding' }
SbomProject >> addLoads: aCollection for: aBaselineName [

	| kept |
	kept := loads at: aBaselineName ifAbsentPut: [ OrderedCollection new ].
	aCollection do: [ :each | (kept includes: each) ifFalse: [ kept add: each ] ]
]

{ #category : 'adding' }
SbomProject >> addPackage: aPackage [

	(packages anySatisfy: [ :each | each name = aPackage name ]) ifFalse: [ packages add: aPackage ]
]

{ #category : 'adding' }
SbomProject >> addReference: aStringOrNil [

	(aStringOrNil isNil or: [ references includes: aStringOrNil ]) ifFalse: [ references add: aStringOrNil ]
]

{ #category : 'adding' }
SbomProject >> addSystems: aCollection [

	aCollection do: [ :each | (systems includes: each) ifFalse: [ systems add: each ] ]
]

{ #category : 'accessing' }
SbomProject >> alias: aString [

	alias := aString
]

{ #category : 'adding' }
SbomProject >> asksAt: anOrigin baseline: aBaselineName loads: aCollectionOrNil [
	"Note one request of Metacello: its tag, branch or commit, and its groups"

	anOrigin reference ifNotNil: [ :reference |
			self addReference: reference.
			self origin reference ifNil: [ provenance := SbomFact read: anOrigin from: provenance explanation ] ].
	aCollectionOrNil ifNotNil: [ self addLoads: aCollectionOrNil for: aBaselineName ]
]

{ #category : 'accessing' }
SbomProject >> baselineNames [

	^ baselineNames
]

{ #category : 'accessing' }
SbomProject >> changedPackages [

	^ packages select: [ :each | each isChanged ]
]

{ #category : 'accessing' }
SbomProject >> commit [

	^ self shown: commit
]

{ #category : 'accessing' }
SbomProject >> dependencies [

	^ self shown: dependencies
]

{ #category : 'accessing' }
SbomProject >> dependencies: aFact [

	dependencies := aFact
]

{ #category : 'accessing' }
SbomProject >> displayName [

	^ alias ifNil: [ name ]
]

{ #category : 'accessing' }
SbomProject >> facts [

	^ super facts
		  at: 'dependencies' put: (dependencies collect: [ :each | ', ' join: (needs collect: [ :need | need displayName ]) sorted ]);
		  yourself
]

{ #category : 'accessing' }
SbomProject >> gaps [

	| gaps |
	gaps := super gaps.
	self isHidden ifTrue: [ gaps at: 'origin' put: publicity ].
	provenance isUnknown ifTrue: [ gaps at: 'origin' put: provenance ].
	commit isUnknown ifTrue: [ gaps at: 'commit' put: self commit ].
	(isDeclared and: [ dependencies isUnknown ]) ifTrue: [ gaps at: 'dependencies' put: self dependencies ].
	^ gaps
]

{ #category : 'initialization' }
SbomProject >> initialize [

	super initialize.
	packages := OrderedCollection new.
	baselineNames := SortedCollection new.
	references := SortedCollection new.
	loads := Dictionary new.
	systems := SortedCollection new.
	isDeclared := false.
	dependencies := SbomFact read: true from: 'The baselines say what the project needs'.
	publicity := SbomFact unknownBecause: 'Nobody asked the server whether everyone can read the repository'
]

{ #category : 'testing' }
SbomProject >> isAt: anOrigin [
	"Whether anOrigin is my repository, whatever its tag"

	^ provenance isKnown and: [ self origin key = anOrigin key ]
]

{ #category : 'testing' }
SbomProject >> isDeclared [

	^ isDeclared
]

{ #category : 'accessing' }
SbomProject >> isDeclared: aBoolean [

	isDeclared := aBoolean
]

{ #category : 'testing' }
SbomProject >> isHidden [

	^ alias isNotNil
]

{ #category : 'testing' }
SbomProject >> isPharo [

	^ provenance isKnown and: [ self origin key = SbomOrigin pharo key ]
]

{ #category : 'testing' }
SbomProject >> isProject [

	^ true
]

{ #category : 'accessing' }
SbomProject >> kind [

	^ 'project'
]

{ #category : 'testing' }
SbomProject >> knowsNeeds [

	^ dependencies isKnown
]

{ #category : 'accessing' }
SbomProject >> loadedAt [
	"The first moment one of my packages was loaded, or nil when Monticello did not keep it"

	| times |
	times := packages collect: [ :each | each loadedAt ] thenReject: [ :each | each isNil ].
	^ times isEmpty ifFalse: [ times min ]
]

{ #category : 'accessing' }
SbomProject >> loadsOf: aBaselineName [
	"The groups and packages asked of that baseline of mine, or nil when Metacello kept none"

	^ loads at: aBaselineName ifAbsent: [ nil ]
]

{ #category : 'accessing' }
SbomProject >> packageUrl [

	(self isHidden or: [ provenance isUnknown ]) ifTrue: [ ^ nil ].
	^ self origin packageUrlAt: commit value
]

{ #category : 'accessing' }
SbomProject >> packages [

	^ packages
]

{ #category : 'accessing' }
SbomProject >> packages: aCollection [

	packages := aCollection asOrderedCollection
]

{ #category : 'accessing' }
SbomProject >> publicity [

	^ publicity
]

{ #category : 'accessing' }
SbomProject >> publicity: aFact [

	publicity := aFact
]

{ #category : 'accessing' }
SbomProject >> reference [
	"Two parts of one repository whose commits are unknown share a package URL, so the first package tells them apart"

	^ (self isHidden or: [ commit isKnown and: [ provenance isKnown ] ])
		  ifTrue: [ super reference ]
		  ifFalse: [ super reference , '#' , (commit value ifNil: [ packages ifEmpty: [ '' ] ifNotEmpty: [ packages first name ] ]) ]
]

{ #category : 'accessing' }
SbomProject >> referenceAsked [
	"The one tag, branch or commit asked for, or nil when there was none or several"

	^ references size = 1 ifTrue: [ references first ]
]

{ #category : 'accessing' }
SbomProject >> references [

	^ references
]

{ #category : 'private' }
SbomProject >> shown: aFact [
	"The reason why something is unknown can name a baseline, a package or a commit. So it stays out when I am hidden."

	^ (self isHidden and: [ aFact isUnknown ])
		  ifTrue: [ SbomFact unknownBecause: 'The reason is left out, because nothing shows that the project is public' ]
		  ifFalse: [ aFact ]
]

{ #category : 'accessing' }
SbomProject >> systems [

	^ systems
]
