"
I test how a CycloneDX file is read and written again: every key stays, in its order, and a file cannot make the reader create objects.
"
Class {
	#name : 'SbomDocumentTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-CycloneDX',
	#package : 'SBOM-Tests',
	#tag : 'CycloneDX'
}

{ #category : 'tests' }
SbomDocumentTest >> testAnotherFormat [

	self should: [ SbomDocument fromJson: '{"spdxVersion":"SPDX-2.3"}' ] raise: SbomError.
	self should: [ SbomDocument fromJson: '[]' ] raise: SbomError
]

{ #category : 'tests' }
SbomDocumentTest >> testFile [

	| file document |
	file := FileSystem memory root / 'bom.json'.
	file writeStreamDo: [ :stream |
		stream << 'something longer than the document that replaces it, so that nothing of it stays behind' ].
	document := SbomDocument fromJson: '{"bomFormat":"CycloneDX"}'.
	document writeTo: file.
	self assert: (SbomDocument fromFile: file) json equals: document json
]

{ #category : 'tests' }
SbomDocumentTest >> testFileOfAnotherTool [
	"Only the format is required of a file, and a component has only a type and a name"

	| document tool |
	document := SbomDocument fromJson:
		            '{"bomFormat":"CycloneDX","specVersion":"1.5","components":[{"type":"library","name":"tool","licenses":[{"expression":"MIT OR Zlib"}]}]}'.
	tool := document componentNamed: 'tool'.
	self assert: document subject isNil.
	self assert: tool version isNil.
	self assert: tool key equals: 'tool'.
	self assert: tool licences equals: #( 'MIT OR Zlib' ).
	self assertEmpty: tool needs
]

{ #category : 'tests' }
SbomDocumentTest >> testJsonIsKept [
	"What this library does not know, and the order of the keys, stay"

	| json |
	json := (SbomDocument fromJson: '{"zebra":[1,2.5,true,null,{}],"bomFormat":"CycloneDX","a":"b\"\u00e9/"}') json.
	self assert: (SbomDocument fromJson: json) json equals: json.
	self assert: (json indexOfSubCollection: 'zebra') < (json indexOfSubCollection: 'bomFormat')
]

{ #category : 'tests' }
SbomDocumentTest >> testOnlyJson [
	"The reader of STON would create the object"

	#( '{"bomFormat":"CycloneDX","a":Set[1]}' '{"bomFormat":"CycloneDX","a":#symbol}' '{"bomFormat":"CycloneDX","a":[@1]}'
	   '' 'x' '{"bomFormat":"CycloneDX"} {}' ) do: [ :each | self should: [ SbomDocument fromJson: each ] raise: SbomError ]
]
