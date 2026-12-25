"
I test how the code, the baselines and the licence of a repository are found among its files.
"
Class {
	#name : 'SbomProjectFilesTest',
	#superclass : 'TestCase',
	#instVars : [
		'root'
	],
	#category : 'SBOM-Tests-Checkout',
	#package : 'SBOM-Tests',
	#tag : 'Checkout'
}

{ #category : 'running' }
SbomProjectFilesTest >> files [

	^ SbomProjectFiles in: root directory: ''
]

{ #category : 'running' }
SbomProjectFilesTest >> setUp [

	super setUp.
	root := (FileSystem memory root / 'tool') ensureCreateDirectory
]

{ #category : 'tests' }
SbomProjectFilesTest >> testBaselineThatInherits [
	"The second baseline changes one of the two methods of the first one"

	| baseline |
	self
		writeBaseline: 'First'
		superclass: 'BaselineOf'
		methods: 'BaselineOfFirst >> baseline: spec [ <baseline> spec package: self core; package: ''Tests'' ]
BaselineOfFirst >> core [ ^ ''First'' ]'
		in: 'src/'.
	self
		writeBaseline: 'Second'
		superclass: 'BaselineOfFirst'
		methods: 'BaselineOfSecond >> core [ ^ ''Second'' ]'
		in: 'src/'.
	baseline := self files baselineNamed: 'Second' pharo: 14.
	self assert: (baseline packages collect: [ :each | each name ] as: Array) equals: #( 'Second' 'Tests' )
]

{ #category : 'tests' }
SbomProjectFilesTest >> testBaselinesThatInheritFromEachOther [
	"No image can hold them, and files can"

	self
		writeBaseline: 'First'
		superclass: 'BaselineOfSecond'
		methods: 'BaselineOfFirst >> baseline: spec [ <baseline> spec package: ''First'' ]'
		in: 'src/'.
	self
		writeBaseline: 'Second'
		superclass: 'BaselineOfFirst'
		methods: ''
		in: 'src/'.
	self assert: (self files baselineNamed: 'Second' pharo: 14) packages size equals: 1
]

{ #category : 'tests' }
SbomProjectFilesTest >> testCodeInAFolder [

	self write: 'nothing' at: 'docs/index.md'.
	self
		writeBaseline: 'Tool'
		superclass: 'BaselineOf'
		methods: ''
		in: 'pharo-src/'.
	self assert: self files directory equals: 'pharo-src'
]

{ #category : 'tests' }
SbomProjectFilesTest >> testCodeInTheFolderOfTheConfiguration [
	"`.project` decides between two folders with a baseline"

	self write: '{ ''srcDirectory'' : ''second'' }' at: '.project'.
	#( 'first/' 'second/' ) do: [ :each |
			self
				writeBaseline: 'Tool'
				superclass: 'BaselineOf'
				methods: ''
				in: each ].
	self assert: self files directory equals: 'second'
]

{ #category : 'tests' }
SbomProjectFilesTest >> testCodeInTheRoot [

	self
		writeBaseline: 'Tool'
		superclass: 'BaselineOf'
		methods: ''
		in: ''.
	self assert: self files directory equals: ''.
	self assert: self files baselineNames asArray equals: #( 'Tool' )
]

{ #category : 'tests' }
SbomProjectFilesTest >> testFolderWithoutBaseline [

	self write: 'nothing' at: 'README.md'.
	self assertEmpty: self files baselineNames.
	self assert: (self files baselineNamed: 'Tool' pharo: 14) isNil
]

{ #category : 'tests' }
SbomProjectFilesTest >> testLicenceFiles [

	#( 'LICENSE' 'License.txt' 'COPYING.LESSER' 'licence.md' 'licensing.md' 'LICENSE.json' 'README.md' 'src/LICENSE' ) do: [ :each |
		self write: 'text' at: each ].
	self
		assertCollection: (self files licenceFiles collect: [ :each | each basename ])
		hasSameElements: #( 'LICENSE' 'License.txt' 'COPYING.LESSER' 'licence.md' )
]

{ #category : 'running' }
SbomProjectFilesTest >> write: aString at: aPath [

	| file |
	file := root resolveString: aPath.
	file parent ensureCreateDirectory.
	file writeStreamDo: [ :stream | stream nextPutAll: aString ]
]

{ #category : 'running' }
SbomProjectFilesTest >> writeBaseline: aName superclass: aSuperclassName methods: aString in: aPath [

	| name |
	name := 'BaselineOf' , aName.
	self write: 'Package { #name : ''' , name , ''' }' at: aPath , name , '/package.st'.
	self
		write: (String streamContents: [ :stream |
					 stream
						 << 'Class { #name : ''';
						 << name;
						 << ''', #superclass : ''';
						 << aSuperclassName;
						 << ''', #category : ''';
						 << name;
						 << ''' }';
						 lf;
						 << aString ])
		at: aPath , name , '/' , name , '.class.st'
]
