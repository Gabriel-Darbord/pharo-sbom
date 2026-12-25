"
I am one component of a `SbomDocument`, as its file describes it.

`key` says which component I am, whatever my version, so two files can be compared. `aspects` is what can change between the two.
"
Class {
	#name : 'SbomDocumentComponent',
	#superclass : 'Object',
	#instVars : [
		'contents',
		'document'
	],
	#category : 'SBOM-CycloneDX',
	#package : 'SBOM',
	#tag : 'CycloneDX'
}

{ #category : 'instance creation' }
SbomDocumentComponent class >> on: aDictionary in: aDocument [

	^ self new setContents: aDictionary document: aDocument
]

{ #category : 'comparing' }
SbomDocumentComponent >> aspects [
	"What can change between two files, as texts by the name of the aspect"

	| aspects |
	aspects := OrderedDictionary new.
	aspects
		at: 'version' put: (self version ifNil: [ #(  ) ] ifNotNil: [ :version | { version } ]);
		at: 'package URL' put: (self packageUrl ifNil: [ #(  ) ] ifNotNil: [ :url | { url } ]);
		at: 'licences' put: self licences;
		at: 'hashes' put: self hashes;
		at: 'needs' put: (self needs collect: [ :each | each displayName ]);
		at: 'packages' put: (self propertiesNamed: 'pharo:package');
		at: 'changed packages' put: (self propertiesNamed: 'pharo:package:changed').
	^ aspects
]

{ #category : 'accessing' }
SbomDocumentComponent >> displayName [

	^ self group ifEmpty: [ self name ] ifNotEmpty: [ :group | group , '/' , self name ]
]

{ #category : 'accessing' }
SbomDocumentComponent >> group [

	^ contents at: 'group' ifAbsent: [ '' ]
]

{ #category : 'accessing' }
SbomDocumentComponent >> hashes [
	"The hashes of me and of my files"

	^ (self listAt: 'hashes') asArray , ((self listAt: 'components') flatCollect: [ :each | each at: 'hashes' ifAbsent: [ #(  ) ] ])
		  collect: [ :each | each at: 'content' ]
]

{ #category : 'comparing' }
SbomDocumentComponent >> key [
	"The same text for two versions of a component: its package URL without the version, or its name"

	self packageUrl ifNil: [ ^ self displayName ].
	^ [
		  | url |
		  url := SbomPackageUrl fromString: self packageUrl.
		  (SbomPackageUrl
			   type: url type
			   namespace: url namespace
			   name: url name
			   version: nil) asString ]
		  on: SbomError
		  do: [ self packageUrl ]
]

{ #category : 'accessing' }
SbomDocumentComponent >> licences [
	"The SPDX names, the expressions and the free names of my licences"

	^ (self listAt: 'licenses')
		  collect: [ :each |
				  each at: 'expression' ifAbsent: [
						  | licence |
						  licence := each at: 'license'.
						  licence at: 'id' ifAbsent: [ licence at: 'name' ifAbsent: [ '' ] ] ] ]
		  as: Array
]

{ #category : 'private' }
SbomDocumentComponent >> listAt: aString [

	^ contents at: aString ifAbsent: [ #(  ) ]
]

{ #category : 'accessing' }
SbomDocumentComponent >> name [

	^ contents at: 'name' ifAbsent: [ '' ]
]

{ #category : 'accessing' }
SbomDocumentComponent >> needs [

	^ document needsOf: self
]

{ #category : 'accessing' }
SbomDocumentComponent >> packageUrl [
	"The text of the package URL, or nil"

	^ contents at: 'purl' ifAbsent: [ nil ]
]

{ #category : 'printing' }
SbomDocumentComponent >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self displayName;
		nextPut: $)
]

{ #category : 'accessing' }
SbomDocumentComponent >> propertiesNamed: aString [

	^ (self listAt: 'properties')
		  select: [ :each | (each at: 'name' ifAbsent: [ nil ]) = aString ]
		  thenCollect: [ :each | each at: 'value' ifAbsent: [ '' ] ]
]

{ #category : 'accessing' }
SbomDocumentComponent >> reference [
	"What names me inside the file, or nil"

	^ contents at: 'bom-ref' ifAbsent: [ nil ]
]

{ #category : 'initialization' }
SbomDocumentComponent >> setContents: aDictionary document: aDocument [

	contents := aDictionary.
	document := aDocument
]

{ #category : 'accessing' }
SbomDocumentComponent >> version [
	"The version, or nil"

	^ contents at: 'version' ifAbsent: [ nil ]
]
