"
I am one line of a baseline: a package, a group, or another project it depends on.

`needs` holds the names a package requires, or a group includes. A project also has the name of its baseline, the address to load it from, and the groups or packages asked of it.
"
Class {
	#name : 'SbomBaselineEntry',
	#superclass : 'Object',
	#instVars : [
		'name',
		'kind',
		'needs',
		'baselineName',
		'address',
		'loads'
	],
	#category : 'SBOM-Checkout',
	#package : 'SBOM',
	#tag : 'Checkout'
}

{ #category : 'adding' }
SbomBaselineEntry >> addNeeds: aCollection [

	aCollection do: [ :each | (needs includes: each) ifFalse: [ needs add: each ] ]
]

{ #category : 'accessing' }
SbomBaselineEntry >> address [

	^ address
]

{ #category : 'accessing' }
SbomBaselineEntry >> address: aString [

	address := aString
]

{ #category : 'accessing' }
SbomBaselineEntry >> baselineName [
	"The name of the project after `BaselineOf`, or nil when it is loaded another way"

	^ baselineName
]

{ #category : 'accessing' }
SbomBaselineEntry >> baselineName: aString [

	baselineName := aString
]

{ #category : 'copying' }
SbomBaselineEntry >> copyNamed: aString [

	^ self copy setKind: kind name: aString
]

{ #category : 'initialization' }
SbomBaselineEntry >> initialize [

	super initialize.
	needs := OrderedCollection new
]

{ #category : 'testing' }
SbomBaselineEntry >> isGroup [

	^ kind = #group
]

{ #category : 'testing' }
SbomBaselineEntry >> isPackage [

	^ kind = #package
]

{ #category : 'testing' }
SbomBaselineEntry >> isProject [

	^ kind = #project
]

{ #category : 'accessing' }
SbomBaselineEntry >> loads [
	"The groups and packages asked of a project, or nil for its default ones"

	^ loads
]

{ #category : 'accessing' }
SbomBaselineEntry >> loads: aCollection [

	loads := aCollection
]

{ #category : 'accessing' }
SbomBaselineEntry >> name [

	^ name
]

{ #category : 'accessing' }
SbomBaselineEntry >> needs [

	^ needs
]

{ #category : 'copying' }
SbomBaselineEntry >> postCopy [

	super postCopy.
	needs := needs copy
]

{ #category : 'printing' }
SbomBaselineEntry >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: kind;
		space;
		nextPutAll: name asString;
		nextPut: $)
]

{ #category : 'removing' }
SbomBaselineEntry >> replaceNeeds: aCollection [

	needs := aCollection asOrderedCollection
]

{ #category : 'initialization' }
SbomBaselineEntry >> setKind: aSymbol name: aString [

	kind := aSymbol.
	name := aString
]
