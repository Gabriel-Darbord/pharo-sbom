"
I know who declares a package among the projects Metacello registered in an image, and at which address. I serve a package that lost the address of its own load.

```smalltalk
((SbomAddressBook on: SbomImage new) originsOf: 'Mustache-Core')
```

A package can have several origins, when two registered projects declare it.
"
Class {
	#name : 'SbomAddressBook',
	#superclass : 'Object',
	#instVars : [
		'registrations',
		'origins',
		'registeredBaselines'
	],
	#category : 'SBOM-Image',
	#package : 'SBOM',
	#tag : 'Image'
}

{ #category : 'instance creation' }
SbomAddressBook class >> on: anImage [

	^ self new readImage: anImage
]

{ #category : 'private' }
SbomAddressBook >> add: anOrigin for: aPackageName [

	(origins at: aPackageName ifAbsentPut: [ OrderedCollection new ]) add: anOrigin
]

{ #category : 'initialization' }
SbomAddressBook >> initialize [

	super initialize.
	origins := Dictionary new.
	registeredBaselines := Set new
]

{ #category : 'testing' }
SbomAddressBook >> knowsBaseline: aString [

	^ registeredBaselines includes: aString
]

{ #category : 'accessing' }
SbomAddressBook >> originsOf: aPackageName [
	"The addresses of the registered projects that declare the package"

	^ origins at: aPackageName ifAbsent: [ #(  ) ]
]

{ #category : 'initialization' }
SbomAddressBook >> readImage: anImage [
	"The registrations that say something are those with an address outside the image"

	registrations := OrderedDictionary new.
	anImage registrations do: [ :each |
			| origin |
			origin := SbomOrigin fromAddress: each address.
			(origin isPharo or: [ origin isUseless ]) ifFalse: [
					registrations at: each put: origin.
					registeredBaselines add: each baselineName.
					self add: origin for: 'BaselineOf' , each baselineName.
					(anImage baselineNamed: each baselineName) ifNotNil: [ :baseline |
						baseline packages do: [ :package | self add: origin for: package name ] ] ] ]
]

{ #category : 'enumerating' }
SbomAddressBook >> registrationsDo: aBlock [
	"Give aBlock each registration and its origin"

	registrations keysAndValuesDo: aBlock
]
