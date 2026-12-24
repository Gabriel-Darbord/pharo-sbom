"
I am a bill of materials: what one image or one project is made of.

```smalltalk
bill := Sbom new ofImage.
bill components.
bill gaps.
bill json
```

`subject` is the project that the bill is about. It is not one of my components. A bill of an image has no subject, only a name: everything in the image is a component.

`gaps` lists what nobody could find out. A bill without gaps is complete.
"
Class {
	#name : 'SbomBill',
	#superclass : 'Object',
	#instVars : [
		'name',
		'components',
		'createdAt',
		'serialNumber',
		'subject'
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
SbomBill >> documentIn: aSpecVersion [
	"The CycloneDX file in that version of the format, from '1.4' to '1.7'"

	^ SbomDocumentWriter write: self in: aSpecVersion
]

{ #category : 'accessing' }
SbomBill >> everything [
	"The subject, when it is a project, and the components"

	^ subject ifNil: [ components ] ifNotNil: [ { subject } , components ]
]

{ #category : 'accessing' }
SbomBill >> gaps [
	"The components that miss something, each with its gaps"

	^ self everything select: [ :each | each gaps isNotEmpty ] thenCollect: [ :each | each -> each gaps ]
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

	^ self everything allSatisfy: [ :each | each gaps isEmpty ]
]

{ #category : 'accessing' }
SbomBill >> json [
	"The CycloneDX file in the newest version of the format"

	^ (self documentIn: SbomDocument specVersions last) json
]

{ #category : 'accessing' }
SbomBill >> libraries [

	^ components select: [ :each | each isLibrary ]
]

{ #category : 'accessing' }
SbomBill >> name [
	"What the bill is about"

	^ name ifNil: [ subject ifNil: [ 'Pharo image' ] ifNotNil: [ subject displayName ] ]
]

{ #category : 'accessing' }
SbomBill >> name: aString [

	name := aString
]

{ #category : 'accessing' }
SbomBill >> packages [
	"The packages of all components"

	^ self everything flatCollect: [ :each | each packages ]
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

	^ self everything select: [ :each | each isProject ]
]

{ #category : 'accessing' }
SbomBill >> reachFrom: aComponent in: aSet [

	(aSet includes: aComponent) ifTrue: [ ^ self ].
	aSet add: aComponent.
	aComponent needs do: [ :each | self reachFrom: each in: aSet ]
]

{ #category : 'accessing' }
SbomBill >> roots [
	"What nothing else in the bill needs. Of components that need each other, the first one counts."

	| needed roots reached |
	needed := IdentitySet new.
	self everything do: [ :each | needed addAll: each needs ].
	roots := (self everything reject: [ :each | needed includes: each ]) asOrderedCollection.
	reached := IdentitySet new.
	roots do: [ :each | self reachFrom: each in: reached ].
	self everything do: [ :each |
			(reached includes: each) ifFalse: [
					roots add: each.
					self reachFrom: each in: reached ] ].
	^ roots asArray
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

{ #category : 'accessing' }
SbomBill >> subject [
	"The project I am about, or nil when I am about an image"

	^ subject
]

{ #category : 'accessing' }
SbomBill >> subject: aProject [

	subject := aProject
]

{ #category : 'accessing' }
SbomBill >> unknownLicences [
	"The components without a known licence. This is no gap: most libraries come without their licence, and a licence can be a text that no list knows."

	^ self everything select: [ :each | each licence isUnknown ]
]
