"
I am the code of one package in a form that is the same in the image and in a commit, so that the two can be compared.

Each class and each method is one text. A text holds the definition and the comment of a class, or the protocol and the source of a method. It holds no date and no author. Every line ends the same way, and spaces at the end of a text or around a protocol do not count. The order of the texts is their alphabetical order.

```smalltalk
(SbomCode ofLoadedPackage: 'Tonel-Core') sha256.
(SbomCode ofDefinitions: definitions) = (SbomCode ofLoadedPackage: 'Tonel-Core')
```

A load can change the code a little, and `asLoadedWith:` does the same. Monticello leaves out a class whose superclass is not in the image, and the methods of a class that is not there. A class of Pharo can have an old name too: a method written for `RBParser` goes to `OCParser` when both names are one class.

`sha256` is the SHA-256 of the texts in UTF-8, each followed by a null character. It is the hash that a bill gives for a package.
"
Class {
	#name : 'SbomCode',
	#superclass : 'Object',
	#instVars : [
		'texts',
		'owners',
		'superclasses'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'instance creation' }
SbomCode class >> ofDefinitions: aCollection [
	"The code of these definitions of Monticello"

	| superclasses |
	superclasses := Dictionary new.
	^ self
		  withParts: (aCollection select: [ :each | each isClassDefinition or: [ each isMethodDefinition ] ] thenCollect: [ :each |
					   each isClassDefinition ifTrue: [ superclasses at: each className asSymbol put: each superclassName asSymbol ].
					   (self textOf: each) -> each className asSymbol ])
		  superclasses: superclasses
]

{ #category : 'instance creation' }
SbomCode class >> ofLoadedPackage: aName [
	"The code of a package in this image. Reading it changes nothing."

	^ self ofDefinitions: (MCPackage named: aName) snapshot definitions
]

{ #category : 'private' }
SbomCode class >> textOf: aDefinition [

	^ (String streamContents: [ :stream |
			   aDefinition isClassDefinition
				   ifTrue: [
						   stream
							   nextPutAll: aDefinition definitionString;
							   lf;
							   nextPutAll: (aDefinition comment ifNil: [ '' ]) ]
				   ifFalse: [
						   stream
							   nextPutAll: aDefinition className;
							   nextPutAll: (aDefinition classIsMeta
									    ifTrue: [ ' class ' ]
									    ifFalse: [ ' ' ]);
							   nextPutAll: aDefinition category asString trimBoth;
							   lf;
							   nextPutAll: aDefinition source ] ]) withUnixLineEndings trimRight
]

{ #category : 'private' }
SbomCode class >> withParts: aCollection superclasses: aDictionary [
	"Each part is a text and the name of its class"

	| parts |
	parts := aCollection asArray sort: [ :one :other | (one key compare: other key caseSensitive: true) = 1 ].
	^ self new
		  setTexts: (parts collect: [ :each | each key ])
		  owners: (parts collect: [ :each | each value ])
		  superclasses: aDictionary
]

{ #category : 'comparing' }
SbomCode >> = anObject [

	^ self species = anObject species and: [ texts = anObject texts ]
]

{ #category : 'converting' }
SbomCode >> asLoadedWith: aBlock [
	"What a load makes of me. aBlock answers the name that the image gives to the class of a name, or nil when it has no such class."

	| parts |
	parts := OrderedCollection new.
	texts with: owners do: [ :text :owner |
		(self isUnloadable: owner in: aBlock) ifFalse: [ parts add: (self rename: text of: owner with: aBlock) -> owner ] ].
	^ self class withParts: parts superclasses: superclasses
]

{ #category : 'comparing' }
SbomCode >> hash [

	^ texts hash
]

{ #category : 'testing' }
SbomCode >> isUnloadable: aClassName in: aBlock [
	"A class that is missing while its superclass is there is no accident of the load: somebody removed it, or this is another commit"

	(aBlock value: aClassName) ifNotNil: [ ^ false ].
	^ superclasses at: aClassName ifPresent: [ :superclassName | (aBlock value: superclassName) isNil ] ifAbsent: [ true ]
]

{ #category : 'private' }
SbomCode >> rename: aText of: aClassName with: aBlock [
	"The text of a method starts with the name of its class, and the one of a class with the name of its superclass"

	| old new |
	old := superclasses at: aClassName ifAbsent: [ aClassName ].
	(aText beginsWith: old , ' ') ifFalse: [ old := aClassName ].
	new := aBlock value: old.
	^ (new isNil or: [ new = old or: [ (aText beginsWith: old , ' ') not ] ])
		  ifTrue: [ aText ]
		  ifFalse: [ new , (aText allButFirst: old size) ]
]

{ #category : 'initialization' }
SbomCode >> setTexts: anArray owners: aClassNameArray superclasses: aDictionary [

	texts := anArray.
	owners := aClassNameArray.
	superclasses := aDictionary
]

{ #category : 'converting' }
SbomCode >> sha256 [
	"The SHA-256 of my texts, as 64 hexadecimal digits"

	^ (SHA256 hashMessage: (ByteArray streamContents: [ :stream |
				    texts do: [ :each |
						    stream
							    nextPutAll: each utf8Encoded;
							    nextPut: 0 ] ])) hex
]

{ #category : 'accessing' }
SbomCode >> size [
	"The number of classes and methods"

	^ texts size
]

{ #category : 'accessing' }
SbomCode >> texts [

	^ texts
]
