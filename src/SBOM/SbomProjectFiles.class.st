"
I read the files of one repository: its baselines, and the texts of its licence.

```smalltalk
files := SbomProjectFiles in: '/path/to/clone' asFileReference directory: ''.
files baselineNames.
files baselineNamed: 'Tool' pharo: 14
```

My root is the first folder of a clone on disk, or a folder in memory that `SbomHistory` fills from a commit. The directory is the one the address names. When it is empty I look for the code: in the root, in the folder that `.project` names, then in each folder of the root. I load nothing and run nothing.
"
Class {
	#name : 'SbomProjectFiles',
	#superclass : 'Object',
	#instVars : [
		'root',
		'directory'
	],
	#category : 'SBOM-Checkout',
	#package : 'SBOM',
	#tag : 'Checkout'
}

{ #category : 'instance creation' }
SbomProjectFiles class >> in: aRoot directory: aPath [

	^ self new setRoot: aRoot directory: aPath
]

{ #category : 'testing' }
SbomProjectFiles class >> isLicenceName: aString [
	"The names that people give to the file of a licence, such as LICENSE, LICENCE.md, license.txt or COPYING"

	| lowercase |
	lowercase := aString asLowercase.
	(#( '.st' '.json' '.yml' ) anySatisfy: [ :each | lowercase endsWith: each ]) ifTrue: [ ^ false ].
	^ #( 'license' 'licence' 'copying' 'unlicense' ) anySatisfy: [ :each |
		  (lowercase beginsWith: each) and: [ lowercase size = each size or: [ '.-_' includes: (lowercase at: each size + 1) ] ] ]
]

{ #category : 'accessing' }
SbomProjectFiles >> baselineNamed: aString pharo: aNumber [
	"What the baseline declares for that version of Pharo, or nil when the files do not hold it"

	| sources |
	sources := self packageFiles methodsOfBaseline: aString.
	^ sources ifNotNil: [ SbomBaselineReader readSources: sources name: aString pharo: aNumber ]
]

{ #category : 'accessing' }
SbomProjectFiles >> baselineNames [

	^ self sourceFolder isDirectory
		  ifTrue: [
				  (self packageFiles packageNames
					   select: [ :each | each beginsWith: 'BaselineOf' ]
					   thenCollect: [ :each | each withoutPrefix: 'BaselineOf' ]) sorted ]
		  ifFalse: [ #(  ) ]
]

{ #category : 'accessing' }
SbomProjectFiles >> directory [
	"The path from the root to the code"

	directory ifEmpty: [ directory := self findDirectory ].
	^ directory
]

{ #category : 'private' }
SbomProjectFiles >> directoryOfConfiguration [
	"The folder that `.project` names, or nil. The file is `{ 'srcDirectory' : 'src' }`, and I read only its words, because the reader of STON can create any object."

	| file words index |
	file := root / '.project'.
	file isFile ifFalse: [ ^ nil ].
	words := file contents splitOn: [ :each | each = $' or: [ each = $" ] ].
	index := words indexOf: 'srcDirectory'.
	^ index = 0 ifFalse: [ (words at: index + 2 ifAbsent: [ ^ nil ]) trimBoth: [ :each | each = $/ ] ]
]

{ #category : 'private' }
SbomProjectFiles >> findDirectory [

	| candidates |
	candidates := OrderedCollection with: ''.
	self directoryOfConfiguration ifNotNil: [ :named | candidates add: named ].
	candidates addAll: (root directories collect: [ :each | each basename ]) sorted.
	^ candidates detect: [ :each | self holdsBaseline: each ] ifNone: [ self directoryOfConfiguration ifNil: [ '' ] ]
]

{ #category : 'testing' }
SbomProjectFiles >> holdsBaseline: aPath [

	| folder |
	folder := aPath ifEmpty: [ root ] ifNotEmpty: [ root resolveString: aPath ].
	^ folder isDirectory and: [ folder directories anySatisfy: [ :each | each basename beginsWith: 'BaselineOf' ] ]
]

{ #category : 'accessing' }
SbomProjectFiles >> licenceFiles [
	"The files at the root that hold a licence, by name"

	^ (root files select: [ :each | self class isLicenceName: each basename ]) sorted: [ :one :other |
		  one basename <= other basename ]
]

{ #category : 'accessing' }
SbomProjectFiles >> packageFiles [

	^ SbomPackageFiles in: self sourceFolder
]

{ #category : 'accessing' }
SbomProjectFiles >> root [

	^ root
]

{ #category : 'initialization' }
SbomProjectFiles >> setRoot: aFileReference directory: aPath [

	root := aFileReference.
	directory := aPath
]

{ #category : 'accessing' }
SbomProjectFiles >> sourceFolder [

	^ self directory ifEmpty: [ root ] ifNotEmpty: [ :path | root resolveString: path ]
]
