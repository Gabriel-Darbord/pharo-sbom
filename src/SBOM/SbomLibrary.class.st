"
I am a native library that comes with the virtual machine. `files` gives the names of my files by the SHA-256 of their content, without their folder: OpenSSL has two files, and some machines hold copies of one file under several names.

My version is what the library itself answers when asked. A file name such as `libfreetype.6.20.6.dylib` holds the version of the interface, which is not the version of FreeType, so I never read a version there.

`cpe` is the name that databases of vulnerabilities use for the library. Scanners need it, because a native library has no package manager.
"
Class {
	#name : 'SbomLibrary',
	#superclass : 'SbomComponent',
	#instVars : [
		'cpe',
		'files'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'visiting' }
SbomLibrary >> acceptVisitor: aVisitor [

	^ aVisitor visitLibrary: self
]

{ #category : 'adding' }
SbomLibrary >> addFile: aFileName hash: aString [

	(files at: aString ifAbsentPut: [ OrderedCollection new ]) add: aFileName.
	contentHash := files size = 1
		               ifTrue: [ SbomFact compute: aString from: 'The SHA-256 of the file' ]
		               ifFalse: [ SbomFact unknownBecause: 'The library has several files, each with its own hash' ]
]

{ #category : 'accessing' }
SbomLibrary >> cpe [
	"The CPE at my version, or nil. Without a version it would match every version there was."

	^ (cpe isNotNil and: [ version isKnown ]) ifTrue: [ cpe format: { version value } ]
]

{ #category : 'accessing' }
SbomLibrary >> cpe: aTemplate [
	"A CPE 2.3 with {1} for the version"

	cpe := aTemplate
]

{ #category : 'accessing' }
SbomLibrary >> files [

	^ files
]

{ #category : 'accessing' }
SbomLibrary >> gaps [

	| gaps |
	gaps := super gaps.
	version isUnknown ifTrue: [ gaps at: 'version' put: version ].
	^ gaps
]

{ #category : 'initialization' }
SbomLibrary >> initialize [

	super initialize.
	files := OrderedDictionary new.
	licence := SbomFact unknownBecause: 'Nobody looks for the licence of native code'
]

{ #category : 'testing' }
SbomLibrary >> isLibrary [

	^ true
]

{ #category : 'accessing' }
SbomLibrary >> kind [

	^ 'library'
]

{ #category : 'accessing' }
SbomLibrary >> packageUrl [

	^ version isKnown ifTrue: [
			  SbomPackageUrl
				  type: 'generic'
				  namespace: nil
				  name: name
				  version: version value ]
]

{ #category : 'accessing' }
SbomLibrary >> reference [
	"Two libraries without a version can share a name, so their file tells them apart"

	^ version isKnown
		  ifTrue: [ super reference ]
		  ifFalse: [ super reference , '#' , files keys first ]
]
