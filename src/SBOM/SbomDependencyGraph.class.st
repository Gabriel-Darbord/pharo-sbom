"
I say which project needs which, from their baselines and from what was asked of each.

A baseline declares more than one load takes: groups for tests, tools or a server. I follow only the groups and packages that Metacello was asked for, or the default ones, and I pass on what a baseline asks of the projects it depends on. A dependency that is not among the projects I was given is left out.

```smalltalk
(SbomDependencyGraph projects: projects baselines: [ :name | SbomImage new baselineNamed: name ]) connect
```
"
Class {
	#name : 'SbomDependencyGraph',
	#superclass : 'Object',
	#instVars : [
		'owners',
		'baselines',
		'requests',
		'pending',
		'projects'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'instance creation' }
SbomDependencyGraph class >> projects: aCollection baselines: aBlock [
	"aBlock answers the SbomBaseline of a name, or nil"

	^ self new setProjects: aCollection baselines: aBlock
]

{ #category : 'private' }
SbomDependencyGraph >> ask: aCollectionOrNil of: aBaselineName [

	| known new |
	known := requests at: aBaselineName ifAbsentPut: [ Set new ].
	new := (aCollectionOrNil isEmptyOrNil
		        ifTrue: [ #( 'default' ) ]
		        ifFalse: [ aCollectionOrNil ]) reject: [ :each | known includes: each asString ].
	new ifEmpty: [ ^ self ].
	new do: [ :each | known add: each asString ].
	pending add: aBaselineName -> new
]

{ #category : 'accessing' }
SbomDependencyGraph >> connect [
	"What somebody asked for comes first. A baseline nobody asked anything of was loaded with its default group."

	owners keysAndValuesDo: [ :name :project | (project loadsOf: name) ifNotNil: [ :loads | self ask: loads of: name ] ].
	self followRequests.
	owners keysDo: [ :name |
			(requests includesKey: name) ifFalse: [
					self ask: nil of: name.
					self followRequests ] ]
]

{ #category : 'private' }
SbomDependencyGraph >> connect: aProject to: anEntry [
	"A project whose baseline is not loaded is still known by its address"

	| name origin |
	name := anEntry baselineName ifNil: [ anEntry name ].
	owners at: name ifPresent: [ :needed |
			aProject addNeed: needed.
			^ self ask: anEntry loads of: name ].
	anEntry address ifNil: [ ^ self ].
	origin := SbomOrigin fromAddress: anEntry address.
	projects detect: [ :each | each isAt: origin ] ifFound: [ :needed | aProject addNeed: needed ]
]

{ #category : 'private' }
SbomDependencyGraph >> follow: aCollection of: aBaselineName [
	"A package that has an address of its own comes from another project too"

	| project baseline |
	project := owners at: aBaselineName.
	baseline := (baselines value: aBaselineName) ifNil: [ ^ self ].
	baseline doubts do: [ :each | project addDoubt: each of: aBaselineName ].
	self noteMissing: (baseline undeclaredNamesReachedFrom: aCollection) of: aBaselineName in: project.
	(baseline entriesReachedFrom: aCollection)
		select: [ :each | each isProject or: [ each address isNotNil ] ]
		thenDo: [ :entry | self connect: project to: entry ]
]

{ #category : 'private' }
SbomDependencyGraph >> followRequests [

	[ pending isEmpty ] whileFalse: [
			| request |
			request := pending removeFirst.
			self follow: request value of: request key ]
]

{ #category : 'private' }
SbomDependencyGraph >> noteMissing: aCollection of: aBaselineName in: aProject [
	"The first names are enough for a reader. A baseline can ask for thousands."

	| shown |
	shown := aCollection size min: 5.
	(aCollection first: shown) do: [ :each |
		aProject addDoubt: each , ' is asked for, and the baseline does not declare it' of: aBaselineName ].
	aCollection size > shown ifTrue: [
			aProject
				addDoubt: ('{1} more names are asked for, and the baseline does not declare them' format: { (aCollection size - shown) })
				of: aBaselineName ]
]

{ #category : 'initialization' }
SbomDependencyGraph >> setProjects: aCollection baselines: aBlock [

	projects := aCollection.
	baselines := aBlock.
	owners := OrderedDictionary new.
	aCollection do: [ :project | project baselineNames do: [ :name | owners at: name ifAbsentPut: [ project ] ] ].
	requests := Dictionary new.
	pending := OrderedCollection new
]
