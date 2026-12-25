"
I am a CycloneDX file in JSON: one that `SbomDocumentWriter` made from a bill, or one that was read. The file can come from another tool, and I keep what I do not know.

```smalltalk
| before now |
before := SbomDocument fromFile: 'bom.json' asFileReference.
now := Sbom new ofImage documentIn: '1.7'.
(before compareWith: now) asString
```
"
Class {
	#name : 'SbomDocument',
	#superclass : 'Object',
	#instVars : [
		'contents',
		'components'
	],
	#category : 'SBOM-CycloneDX',
	#package : 'SBOM',
	#tag : 'CycloneDX'
}

{ #category : 'instance creation' }
SbomDocument class >> fromFile: aFileReference [

	^ self fromJson: (aFileReference asFileReference readStreamDo: [ :stream | stream upToEnd ])
]

{ #category : 'instance creation' }
SbomDocument class >> fromJson: aString [

	| contents |
	contents := SbomJsonReader read: aString.
	(contents isDictionary and: [ (contents at: 'bomFormat' ifAbsent: [ nil ]) = 'CycloneDX' ]) ifFalse: [
		SbomError signal: 'Not a CycloneDX file in JSON' ].
	^ self on: contents
]

{ #category : 'instance creation' }
SbomDocument class >> on: aDictionary [
	"The dictionary has the shape of the JSON"

	^ self new setContents: aDictionary
]

{ #category : 'accessing' }
SbomDocument class >> specVersions [
	"The versions of CycloneDX that can be written, the oldest first"

	^ #( '1.4' '1.5' '1.6' '1.7' )
]

{ #category : 'comparing' }
SbomDocument >> compareWith: aNewerDocument [

	^ SbomComparison from: self to: aNewerDocument
]

{ #category : 'accessing' }
SbomDocument >> componentNamed: aString [
	"The first component of that name, or nil"

	^ self components detect: [ :each | each name = aString ] ifNone: [ nil ]
]

{ #category : 'accessing' }
SbomDocument >> components [
	"The subject and the components, without the files inside a library"

	^ components ifNil: [
			  components := (self subject ifNil: [ #(  ) ] ifNotNil: [ :subject | { subject } ])
			                ,
			                ((contents at: 'components' ifAbsent: [ #(  ) ])
				                 collect: [ :each | SbomDocumentComponent on: each in: self ]
				                 as: Array) ]
]

{ #category : 'accessing' }
SbomDocument >> contents [
	"Dictionaries, arrays, texts and numbers, in the shape of the JSON"

	^ contents
]

{ #category : 'converting' }
SbomDocument >> json [
	"The file, with one value on each line, so that git shows what changed"

	^ String streamContents: [ :stream |
			  STON jsonWriter
				  on: stream;
				  prettyPrint: true;
				  newLine: String lf;
				  referencePolicy: #ignore;
				  nextPut: contents.
			  stream lf ]
]

{ #category : 'accessing' }
SbomDocument >> needsOf: aComponent [
	"The components that aComponent depends on"

	| references |
	references := (contents at: 'dependencies' ifAbsent: [ #(  ) ])
		              detect: [ :each | (each at: 'ref') = aComponent reference ]
		              ifFound: [ :each | each at: 'dependsOn' ifAbsent: [ #(  ) ] ]
		              ifNone: [ #(  ) ].
	^ self components select: [ :each | references includes: each reference ]
]

{ #category : 'accessing' }
SbomDocument >> serialNumber [

	^ contents at: 'serialNumber' ifAbsent: [ nil ]
]

{ #category : 'initialization' }
SbomDocument >> setContents: aDictionary [

	contents := aDictionary
]

{ #category : 'accessing' }
SbomDocument >> specVersion [

	^ contents at: 'specVersion' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
SbomDocument >> subject [
	"What the file is about, as a component, or nil"

	| metadata |
	metadata := contents at: 'metadata' ifAbsent: [ ^ nil ].
	^ metadata at: 'component' ifPresent: [ :found | SbomDocumentComponent on: found in: self ] ifAbsent: [ nil ]
]

{ #category : 'writing' }
SbomDocument >> writeTo: aFileReference [
	"Write the file, in place of one that is there"

	| file |
	file := aFileReference asFileReference.
	file ensureDelete.
	file writeStreamDo: [ :stream | stream nextPutAll: self json ]
]
