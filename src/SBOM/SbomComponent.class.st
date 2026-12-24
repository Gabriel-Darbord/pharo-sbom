"
I am one thing an image or a project is made of. My subclasses are a project loaded from a repository, the virtual machine, a native library, and a package that no project explains.

What I say about a component is an SbomFact, so that a reader of the bill always learns how it is known: its version, its commit, its licence, and the hash of its content. `needs` are the components it depends on. `notes` are sentences for the reader.
"
Class {
	#name : 'SbomComponent',
	#superclass : 'Object',
	#instVars : [
		'name',
		'version',
		'commit',
		'licence',
		'contentHash',
		'needs',
		'notes',
		'provenance'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'visiting' }
SbomComponent >> acceptVisitor: aVisitor [

	^ self subclassResponsibility
]

{ #category : 'adding' }
SbomComponent >> addNeed: aComponent [
	"A project that holds several baselines does not need itself"

	(aComponent == self or: [ needs includes: aComponent ]) ifFalse: [ needs add: aComponent ]
]

{ #category : 'adding' }
SbomComponent >> addNote: aString [

	(notes includes: aString) ifFalse: [ notes add: aString ]
]

{ #category : 'accessing' }
SbomComponent >> commit [

	^ commit
]

{ #category : 'accessing' }
SbomComponent >> commit: aFact [

	commit := aFact
]

{ #category : 'accessing' }
SbomComponent >> contentHash [
	"The SHA-256 of my content"

	^ contentHash
]

{ #category : 'accessing' }
SbomComponent >> contentHash: aFact [

	contentHash := aFact
]

{ #category : 'accessing' }
SbomComponent >> displayName [
	"The name a bill shows"

	^ name
]

{ #category : 'accessing' }
SbomComponent >> facts [
	"What is said about me, as text, and how it is known, by its name"

	^ OrderedDictionary new
		  at: 'origin' put: (provenance collect: [ :origin | origin repositoryUrl ifNil: [ origin kind asString ] ]);
		  at: 'commit' put: commit;
		  at: 'version' put: version;
		  at: 'licence' put: licence;
		  at: 'hash' put: contentHash;
		  yourself
]

{ #category : 'accessing' }
SbomComponent >> gaps [
	"What is not known about me and should be, as facts by their name. A bill is complete when no component has any."

	^ OrderedDictionary new
]

{ #category : 'initialization' }
SbomComponent >> initialize [

	super initialize.
	needs := OrderedCollection new.
	notes := OrderedCollection new.
	provenance := version := commit := licence := contentHash := SbomFact unknownBecause: 'Nobody looked for it'
]

{ #category : 'testing' }
SbomComponent >> isHidden [
	"Whether a bill keeps my name for itself"

	^ false
]

{ #category : 'testing' }
SbomComponent >> isLibrary [

	^ false
]

{ #category : 'testing' }
SbomComponent >> isProject [

	^ false
]

{ #category : 'accessing' }
SbomComponent >> kind [
	"One word for the reader: what I am in an image"

	^ self subclassResponsibility
]

{ #category : 'testing' }
SbomComponent >> knowsNeeds [
	"Whether everything I need is in `needs`"

	^ false
]

{ #category : 'accessing' }
SbomComponent >> licence [
	"The SPDX name of my licence"

	^ licence
]

{ #category : 'accessing' }
SbomComponent >> licence: aFact [

	licence := aFact
]

{ #category : 'accessing' }
SbomComponent >> name [

	^ name
]

{ #category : 'accessing' }
SbomComponent >> name: aString [

	name := aString
]

{ #category : 'accessing' }
SbomComponent >> needs [

	^ needs
]

{ #category : 'accessing' }
SbomComponent >> notes [

	^ notes
]

{ #category : 'accessing' }
SbomComponent >> origin [
	"The repository I come from, or nil"

	^ provenance value
]

{ #category : 'accessing' }
SbomComponent >> packageUrl [
	"My package URL, or nil when nothing says where I come from"

	^ nil
]

{ #category : 'accessing' }
SbomComponent >> packages [
	"The Pharo packages that I hold"

	^ #(  )
]

{ #category : 'printing' }
SbomComponent >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: name asString;
		nextPut: $)
]

{ #category : 'accessing' }
SbomComponent >> provenance [
	"The repository I come from, as a fact"

	^ provenance
]

{ #category : 'accessing' }
SbomComponent >> provenance: aFact [

	provenance := aFact
]

{ #category : 'accessing' }
SbomComponent >> reference [
	"The text that names me inside a bill. It is the same each time the same component is listed."

	^ self packageUrl ifNil: [ self kind , ':' , self displayName ] ifNotNil: [ :url | url asString ]
]

{ #category : 'accessing' }
SbomComponent >> version [

	^ version
]

{ #category : 'accessing' }
SbomComponent >> version: aFact [

	version := aFact
]
