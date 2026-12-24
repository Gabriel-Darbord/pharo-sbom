"
I am a bill of materials: what one image or one project is made of.

```smalltalk
bill := Sbom new ofImage.
bill components.
bill gaps.
bill json
```

`gaps` lists what nobody could find out. A bill without gaps is complete.
"
Class {
	#name : 'SbomBill',
	#superclass : 'Object',
	#instVars : [
		'name',
		'kind',
		'version',
		'components',
		'createdAt',
		'serialNumber'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'accessing' }
SbomBill >> components [

	^ components
]

{ #category : 'accessing' }
SbomBill >> components: aCollection [

	components := aCollection
]

{ #category : 'accessing' }
SbomBill >> createdAt [

	^ createdAt
]

{ #category : 'accessing' }
SbomBill >> createdAt: aDateAndTime [

	createdAt := aDateAndTime
]

{ #category : 'accessing' }
SbomBill >> gaps [
	"The components that miss something, each with its gaps"

	^ components select: [ :each | each gaps isNotEmpty ] thenCollect: [ :each | each -> each gaps ]
]

{ #category : 'initialization' }
SbomBill >> initialize [

	super initialize.
	components := #(  ).
	createdAt := DateAndTime now asUTC.
	serialNumber := UUID new asString
]

{ #category : 'testing' }
SbomBill >> isComplete [

	^ components allSatisfy: [ :each | each gaps isEmpty ]
]

{ #category : 'accessing' }
SbomBill >> kind [
	"#image or #project"

	^ kind
]

{ #category : 'accessing' }
SbomBill >> kind: aSymbol [

	kind := aSymbol
]

{ #category : 'accessing' }
SbomBill >> libraries [

	^ components select: [ :each | each isLibrary ]
]

{ #category : 'accessing' }
SbomBill >> name [
	"What the bill is about"

	^ name
]

{ #category : 'accessing' }
SbomBill >> name: aString [

	name := aString
]

{ #category : 'printing' }
SbomBill >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: name asString;
		nextPutAll: ': ';
		print: components size;
		nextPutAll: ' components)'
]

{ #category : 'accessing' }
SbomBill >> projects [

	^ components select: [ :each | each isProject ]
]

{ #category : 'accessing' }
SbomBill >> roots [
	"What nothing else in the bill needs"

	| needed |
	needed := IdentitySet new.
	components do: [ :each | needed addAll: each needs ].
	^ components reject: [ :each | needed includes: each ]
]

{ #category : 'accessing' }
SbomBill >> serialNumber [
	"A new UUID for each bill"

	^ serialNumber
]

{ #category : 'accessing' }
SbomBill >> serialNumber: aString [

	serialNumber := aString
]
