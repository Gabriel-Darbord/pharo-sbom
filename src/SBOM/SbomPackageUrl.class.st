"
I am a package URL, the address of a piece of software in a form that every tool reads: https://github.com/package-url/purl-spec.

I read the text form, and I write the canonical one. I hold the parts decoded. I know the general rules, and the rule of the types whose namespace and name are written in lowercase. The other types follow the general rules only.

Example:

	(SbomPackageUrl fromString: 'pkg:github/svenvc/NeoJSON@v18#repository') name. ""'neojson'""
	(SbomPackageUrl type: 'github' namespace: 'svenvc' name: 'NeoJSON' version: 'v18') asString

The project https://github.com/udoschneider/PackageUrl reads and writes package URLs for more types. No code comes from it.
"
Class {
	#name : 'SbomPackageUrl',
	#superclass : 'Object',
	#instVars : [
		'type',
		'namespace',
		'name',
		'version',
		'qualifiers',
		'subpath'
	],
	#category : 'SBOM-PackageUrl',
	#package : 'SBOM',
	#tag : 'PackageUrl'
}

{ #category : 'instance creation' }
SbomPackageUrl class >> fromString: aString [
	"Read a package URL. An invalid one signals an SbomError."

	^ self new parse: aString
]

{ #category : 'instance creation' }
SbomPackageUrl class >> type: aType namespace: aNamespace name: aName version: aVersion [

	^ self
		  type: aType
		  namespace: aNamespace
		  name: aName
		  version: aVersion
		  qualifiers: nil
		  subpath: nil
]

{ #category : 'instance creation' }
SbomPackageUrl class >> type: aType namespace: aNamespace name: aName version: aVersion qualifiers: aDictionary subpath: aSubpath [
	"The parts are not encoded. nil stands for a part that is absent; the type and the name are required."

	^ self new
		  setType: aType
		  namespace: aNamespace
		  name: aName
		  version: aVersion
		  qualifiers: aDictionary
		  subpath: aSubpath
]

{ #category : 'comparing' }
SbomPackageUrl >> = anObject [

	^ self species = anObject species and: [ self asString = anObject asString ]
]

{ #category : 'converting' }
SbomPackageUrl >> asString [

	^ String streamContents: [ :stream | self writeOn: stream ]
]

{ #category : 'initialization' }
SbomPackageUrl >> checkedQualifiers: aDictionary [
	"The qualifiers without the ones that have no value"

	| checked |
	checked := Dictionary new.
	aDictionary keysAndValuesDo: [ :key :value |
			(self isKey: key) ifFalse: [ self fail: 'the qualifier ' , key printString ].
			value isEmptyOrNil ifFalse: [ checked at: key asLowercase put: value ] ].
	^ checked
]

{ #category : 'initialization' }
SbomPackageUrl >> checkedType: aString [

	(aString isNotNil and: [ self isKey: aString ]) ifFalse: [ self fail: 'the type is ' , aString printString ].
	^ aString asLowercase
]

{ #category : 'private - encoding' }
SbomPackageUrl >> decode: aString [

	^ [ ZnPercentEncoder new decode: aString ]
		  on: Error
		  do: [ self fail: 'cannot decode ' , aString printString ]
]

{ #category : 'private - encoding' }
SbomPackageUrl >> decodePath: aString [

	^ '/' join: ((aString substrings: '/') collect: [ :segment | self decode: segment ])
]

{ #category : 'private - encoding' }
SbomPackageUrl >> encode: aString [
	"Every character but the unreserved ones and the colon is written in percents"

	^ ZnPercentEncoder new
		  safeSet: ZnPercentEncoder rfc3986UnreservedCharacters , ':';
		  encode: aString
]

{ #category : 'private - encoding' }
SbomPackageUrl >> encodePath: aString [

	^ '/' join: ((aString substrings: '/') collect: [ :segment | self encode: segment ])
]

{ #category : 'private' }
SbomPackageUrl >> fail: aReason [

	^ SbomError signal: 'Not a package URL: ' , aReason
]

{ #category : 'comparing' }
SbomPackageUrl >> hash [

	^ self asString hash
]

{ #category : 'initialization' }
SbomPackageUrl >> inCaseOfType: aString [
	"GitHub and Bitbucket do not tell the case of a namespace or of a name, and the canonical form is in lowercase"

	aString ifNil: [ ^ nil ].
	^ (#( 'github' 'bitbucket' ) includes: type)
		  ifTrue: [ aString asLowercase ]
		  ifFalse: [ aString ]
]

{ #category : 'testing' }
SbomPackageUrl >> isKey: aString [
	"Whether aString can name a type or a qualifier: letters, digits, dots, dashes and underscores, the first one a letter"

	| isLetter |
	isLetter := [ :each | each asLowercase between: $a and: $z ].
	^ aString isNotEmpty and: [
			  (isLetter value: aString first) and: [
				  aString allSatisfy: [ :each | (isLetter value: each) or: [ (each between: $0 and: $9) or: [ '.-_' includes: each ] ] ] ] ]
]

{ #category : 'accessing' }
SbomPackageUrl >> name [

	^ name
]

{ #category : 'accessing' }
SbomPackageUrl >> namespace [

	^ namespace
]

{ #category : 'initialization' }
SbomPackageUrl >> parse: aString [

	| rest parsedSubpath parsedQualifiers parsedVersion parsedType |
	rest := aString.
	self splitLast: $# of: rest do: [ :before :after |
			rest := before.
			parsedSubpath := after ifNotNil: [ self decodePath: after ] ].
	self splitLast: $? of: rest do: [ :before :after |
			rest := before.
			parsedQualifiers := after ifNotNil: [ self parseQualifiers: after ] ].
	((rest copyUpTo: $:) asLowercase = 'pkg' and: [ rest includes: $: ]) ifFalse: [ self fail: 'it does not start with pkg:' ].
	rest := (rest copyAfter: $:) trimLeft: [ :each | each = $/ ].
	(rest includes: $/) ifFalse: [ self fail: 'a type and a name are required' ].
	parsedType := rest copyUpTo: $/.
	rest := rest copyAfter: $/.
	self splitLast: $@ of: rest do: [ :before :after |
			rest := before.
			parsedVersion := after ifNotNil: [ self decode: after ] ].
	rest := rest trimRight: [ :each | each = $/ ].
	self splitLast: $/ of: rest do: [ :before :after |
			self
				setType: parsedType
				namespace: (after ifNotNil: [ self decodePath: before ])
				name: (self decode: (after ifNil: [ before ]))
				version: parsedVersion
				qualifiers: parsedQualifiers
				subpath: parsedSubpath ]
]

{ #category : 'initialization' }
SbomPackageUrl >> parseQualifiers: aString [

	| parsed |
	parsed := Dictionary new.
	(aString substrings: '&') do: [ :pair | parsed at: (pair copyUpTo: $=) put: (self decode: (pair copyAfter: $=)) ].
	^ parsed
]

{ #category : 'initialization' }
SbomPackageUrl >> pathOrNil: aString [
	"aString without the slashes around it, nil when nothing is left"

	aString ifNil: [ ^ nil ].
	^ ('/' join: (aString substrings: '/')) ifEmpty: [ nil ]
]

{ #category : 'printing' }
SbomPackageUrl >> printOn: aStream [

	self writeOn: aStream
]

{ #category : 'accessing' }
SbomPackageUrl >> qualifiers [
	"A dictionary, empty when there is none"

	^ qualifiers
]

{ #category : 'initialization' }
SbomPackageUrl >> setType: aType namespace: aNamespace name: aName version: aVersion qualifiers: aDictionary subpath: aSubpath [

	type := self checkedType: aType.
	namespace := self inCaseOfType: (self pathOrNil: aNamespace).
	name := self inCaseOfType: (aName ifNotNil: [ aName trimBoth: [ :each | each = $/ ] ]).
	name isEmptyOrNil ifTrue: [ self fail: 'a name is required' ].
	version := aVersion ifNotNil: [ aVersion ifEmpty: [ nil ] ].
	qualifiers := self checkedQualifiers: (aDictionary ifNil: [ #(  ) asDictionary ]).
	subpath := self pathOrNil:
		           (aSubpath ifNotNil: [ '/' join: ((aSubpath substrings: '/') reject: [ :segment | #( '.' '..' ) includes: segment ]) ])
]

{ #category : 'private' }
SbomPackageUrl >> splitLast: aCharacter of: aString do: aBlock [
	"Value aBlock with what stands before and after the last aCharacter; after is nil when it is absent"

	| index |
	index := aString lastIndexOf: aCharacter.
	^ index = 0
		  ifTrue: [ aBlock value: aString value: nil ]
		  ifFalse: [ aBlock value: (aString first: index - 1) value: (aString allButFirst: index) ]
]

{ #category : 'accessing' }
SbomPackageUrl >> subpath [

	^ subpath
]

{ #category : 'accessing' }
SbomPackageUrl >> type [

	^ type
]

{ #category : 'accessing' }
SbomPackageUrl >> version [

	^ version
]

{ #category : 'writing' }
SbomPackageUrl >> writeOn: aStream [
	"Write the canonical form"

	aStream << 'pkg:' << type << '/'.
	namespace ifNotNil: [ aStream << (self encodePath: namespace) << '/' ].
	aStream << (self encode: name).
	version ifNotNil: [ aStream << '@' << (self encode: version) ].
	self writeQualifiersOn: aStream.
	subpath ifNotNil: [ aStream << '#' << (self encodePath: subpath) ]
]

{ #category : 'writing' }
SbomPackageUrl >> writeQualifiersOn: aStream [

	qualifiers ifEmpty: [ ^ self ].
	aStream << '?'.
	qualifiers keys sorted
		do: [ :key | aStream << key << '=' << (self encode: (qualifiers at: key)) ]
		separatedBy: [ aStream << '&' ]
]
