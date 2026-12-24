"
I read JSON from a file that anybody can have written.

Pharo reads JSON with the reader of STON, which can also create an object of any class that the text names. I refuse everything that JSON does not have. I also keep the order of the keys, so a file that was read is written back the same.

```smalltalk
SbomJsonReader read: '{ ""name"" : ""Tool"" }'
```
"
Class {
	#name : 'SbomJsonReader',
	#superclass : 'STONReader',
	#category : 'SBOM-CycloneDX',
	#package : 'SBOM',
	#tag : 'CycloneDX'
}

{ #category : 'reading' }
SbomJsonReader class >> read: aString [
	"The value of the text. Text that is not JSON signals an SbomError."

	| reader value |
	reader := self on: aString readStream.
	value := [ reader next ]
		         on: Error
		         do: [ :error | SbomError signal: 'Not JSON: ' , error messageText asString ].
	reader atEnd ifFalse: [ SbomError signal: 'Not JSON: there is something after the end' ].
	^ value
]

{ #category : 'private' }
SbomJsonReader >> lookupClass: aName [

	self error: 'JSON has no object of a class'
]

{ #category : 'parsing' }
SbomJsonReader >> parseMap [

	| map |
	map := OrderedDictionary new.
	self parseMapDo: [ :key :value | map at: key put: value ].
	^ map
]

{ #category : 'parsing' }
SbomJsonReader >> parseReference [

	self error: 'JSON has no reference'
]

{ #category : 'parsing' }
SbomJsonReader >> parseSymbol [

	self error: 'JSON has no symbol'
]
