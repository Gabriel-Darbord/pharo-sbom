"
I test the components of a folder: its baselines are read, and those of its dependencies, at the commit that the server names. Each repository is a small one that I plant.
"
Class {
	#name : 'SbomFolderScannerTest',
	#superclass : 'TestCase',
	#instVars : [
		'planted',
		'network',
		'tool'
	],
	#category : 'SBOM-Tests-Checkout',
	#package : 'SBOM-Tests',
	#tag : 'Checkout'
}

{ #category : 'running' }
SbomFolderScannerTest >> baselineNeeding: anAddress named: aName [

	^ 'spec package: ''Tool-Core''; baseline: ''{1}'' with: [ spec repository: ''{2}'' ]' format: {
			  aName.
			  anAddress }
]

{ #category : 'running' }
SbomFolderScannerTest >> components [

	^ self scanner components
]

{ #category : 'running' }
SbomFolderScannerTest >> namesOf: aCollection [

	^ aCollection collect: [ :each | each name ] as: Array
]

{ #category : 'running' }
SbomFolderScannerTest >> plant [

	^ planted add: SbomPlantedRepository new
]

{ #category : 'running' }
SbomFolderScannerTest >> plant: aName body: aString tag: aTag [
	"A repository of owner on the network, whose baseline has aString as its body, with a package Core. Answer its commit."

	| repository commit |
	repository := self plant.
	commit := repository commit: (repository baseline: aName body: aString) , (repository package: aName , '-Core' method: '^ 1').
	network
		at: 'https://github.com/owner/' , aName asLowercase
		references: { ('refs/tags/' , aTag -> commit) }
		history: repository history.
	^ commit
]

{ #category : 'running' }
SbomFolderScannerTest >> scanner [

	^ SbomFolderScanner new
		  folder: tool folder;
		  network: network;
		  pharoVersion: 14;
		  yourself
]

{ #category : 'running' }
SbomFolderScannerTest >> setUp [

	super setUp.
	planted := OrderedCollection new.
	network := SbomFakeNetwork new.
	tool := self plant.
	tool cloneOf: 'https://github.com/owner/tool.git'
]

{ #category : 'running' }
SbomFolderScannerTest >> tearDown [

	planted do: [ :each | each delete ].
	super tearDown
]

{ #category : 'tests' }
SbomFolderScannerTest >> testChangedFile [
	"A package whose files differ from the commit is reported as changed"

	tool commit:
		(tool baseline: 'Tool' body: 'spec package: ''Tool-Core''; package: ''Tool-UI''') , (tool package: 'Tool-Core' method: '^ 1')
		, (tool package: 'Tool-UI' method: '^ 1').
	self assertEmpty: self components first changedPackages.
	tool write: (tool package: 'Tool-Core' method: '^ 2').
	self assert: (self namesOf: self components first changedPackages) equals: #( 'Tool-Core' )
]

{ #category : 'tests' }
SbomFolderScannerTest >> testDependenciesOfDependencies [

	| components head lib base |
	base := self plant: 'Base' body: 'spec package: ''Base-Core''' tag: 'v2'.
	lib := self
		       plant: 'Lib'
		       body:
		       'spec for: #''pharo14.x'' do: [ spec baseline: ''Base'' with: [ spec repository: ''github://owner/base:v2/src'' ] ]'
		       tag: 'v1'.
	head := tool commit: (tool baseline: 'Tool' body: (self baselineNeeding: 'github://owner/lib:v1/src' named: 'Lib'))
		        , (tool package: 'Tool-Core' method: '^ 1').
	components := self components.
	self assert: (components collect: [ :each | each commit value ] as: Array) equals: {
			head.
			lib.
			base }.
	self assert: (components collect: [ :each | self namesOf: each needs ] as: Array) equals: #( #( 'lib' ) #( 'base' ) #(  ) ).
	self assert: (self namesOf: components first packages) equals: #( 'BaselineOfTool' 'Tool-Core' ).
	self assert: components second systems asArray equals: #( 'pharo14.x' ).
	components do: [ :each | self assertEmpty: each gaps ]
]

{ #category : 'tests' }
SbomFolderScannerTest >> testDependencyInTheSameRepository [

	tool commit:
		(tool baseline: 'Tool' body: 'spec baseline: ''Part'' with: [ spec repository: (self packageRepositoryURLForSpec: spec) ]')
		, (tool baseline: 'Part' body: 'spec package: ''Part-Core''').
	(self scanner
		 baselines: #( 'Tool' );
		 components) in: [ :components |
			self assert: components size equals: 1.
			self assert: (self namesOf: components first packages) equals: #( 'BaselineOfPart' 'BaselineOfTool' 'Part-Core' ) ]
]

{ #category : 'tests' }
SbomFolderScannerTest >> testFolderOutsideAClone [

	| root |
	root := (FileSystem memory root / 'work') ensureCreateDirectory.
	(tool baseline: 'Tool' body: 'spec package: ''Tool-Core''') , (tool package: 'Tool-Core' method: '^ 1') do: [ :each |
			| file |
			file := root resolveString: each key.
			file parent ensureCreateDirectory.
			file writeStreamDo: [ :stream | stream nextPutAll: each value ] ].
	(self scanner
		 folder: root;
		 components) first in: [ :project |
			self assert: project name equals: 'Tool'.
			self assert: project gaps keys asArray equals: #( 'origin' 'commit' ) ]
]

{ #category : 'tests' }
SbomFolderScannerTest >> testGroups [

	tool commit: (tool
			 baseline: 'Tool'
			 body:
			 'spec package: ''Tool-Core''; package: ''Tool-Tests''; group: ''default'' with: #( ''Tool-Core'' ); group: ''Tests'' with: #( ''Tool-Tests'' )').
	self assert: (self namesOf: self components first packages) equals: #( 'BaselineOfTool' 'Tool-Core' ).
	self
		assert: (self namesOf: (self scanner
					  groups: #( 'Tests' );
					  components) first packages)
		equals: #( 'BaselineOfTool' 'Tool-Tests' )
]

{ #category : 'tests' }
SbomFolderScannerTest >> testNamesThatAreNotThere [
	"A group, a required name and a package that do not exist each leave a doubt"

	| project |
	tool commit: (tool
			 baseline: 'Tool'
			 body: 'spec package: ''Tool-Core''; package: ''Tool-Gone''; package: ''Tool-UI'' with: [ spec requires: ''Tool-Kernel'' ];
		group: ''default'' with: ''Tool-Core''; group: ''Gone'' with: ''Tool-Gone''; group: ''UI'' with: ''Tool-UI''')
		, (tool package: 'Tool-Core' method: '^ 1') , (tool package: 'Tool-UI' method: '^ 1').
	self assertEmpty: self components first gaps.
	#( 'Servr' 'Gone' 'UI' ) with: #( 'Servr' 'Tool-Gone' 'Tool-Kernel' ) do: [ :group :missing |
			project := (self scanner
				            groups: { group };
				            components) first.
			self assert: project gaps keys asArray equals: #( 'dependencies' ).
			self assert: (project dependencies explanation includesSubstring: missing) ]
]

{ #category : 'tests' }
SbomFolderScannerTest >> testPackageOfAnotherRepository [

	self plant: 'Lib' body: 'spec package: ''Lib-Core''' tag: 'v1'.
	tool commit: (tool baseline: 'Tool' body: 'spec package: ''Lib-Core'' with: [ spec repository: ''github://owner/lib:v1/src'' ]').
	self components in: [ :components |
			components do: [ :each | self assertEmpty: each gaps ].
			self assert: (self namesOf: components first packages) equals: #( 'BaselineOfTool' ).
			self assert: (self namesOf: components first needs) equals: #( 'lib' ).
			self assert: (self namesOf: components second packages) equals: #( 'Lib-Core' ) ]
]

{ #category : 'tests' }
SbomFolderScannerTest >> testPackageThatADependencyLacks [

	self plant: 'Lib' body: 'spec package: ''Lib-Core''; package: ''Lib-Gone''' tag: 'v1'.
	tool commit: (tool baseline: 'Tool' body: (self baselineNeeding: 'github://owner/lib:v1/src' named: 'Lib'))
		, (tool package: 'Tool-Core' method: '^ 1').
	self components in: [ :components |
			self assertEmpty: components first gaps.
			self assert: (components second dependencies explanation includesSubstring: 'Lib-Gone') ]
]

{ #category : 'tests' }
SbomFolderScannerTest >> testTagThatDoesNotExist [

	self plant: 'Lib' body: 'spec package: ''Lib-Core''' tag: 'v1'.
	tool commit: (tool baseline: 'Tool' body: (self baselineNeeding: 'github://owner/lib:v7/src' named: 'Lib')).
	self assert: self components second commit isUnknown
]

{ #category : 'tests' }
SbomFolderScannerTest >> testTwoRepositoriesWithOneBaseline [

	| lib |
	self plant: 'Lib' body: 'spec package: ''Lib-Core''' tag: 'v1'.
	lib := self plant.
	network
		at: 'https://github.com/other/lib'
		references: { ('refs/tags/v1' -> (lib commit: (lib baseline: 'Lib' body: 'spec package: ''Lib-Core'''))) }
		history: lib history.
	self plant: 'Base' body: 'spec baseline: ''Lib'' with: [ spec repository: ''github://other/lib:v1/src'' ]' tag: 'v1'.
	tool commit: (tool
			 baseline: 'Tool'
			 body:
			 'spec baseline: ''Lib'' with: [ spec repository: ''github://owner/lib:v1/src'' ]; baseline: ''Base'' with: [ spec repository: ''github://owner/base:v1/src'' ]').
	(self components select: [ :each | each name = 'lib' ]) in: [ :found |
			self assert: found size equals: 2.
			self assert: (found allSatisfy: [ :each | each gaps includesKey: 'dependencies' ]) ]
]

{ #category : 'tests' }
SbomFolderScannerTest >> testTwoVersionsOfOneProject [
	"Metacello takes one of the two when it loads, and nothing here says which one"

	| lib first second |
	lib := self plant.
	first := lib commit: (lib baseline: 'Lib' body: 'spec package: ''Lib-Core''').
	second := lib commit: { ('README.md' -> 'Read me') }.
	network
		at: 'https://github.com/owner/lib'
		references: {
				('refs/tags/v1' -> first).
				('refs/tags/v2' -> second) }
		history: lib history.
	self plant: 'Base' body: 'spec baseline: ''Lib'' with: [ spec repository: ''github://owner/lib:v2/src'' ]' tag: 'v1'.
	tool commit: (tool
			 baseline: 'Tool'
			 body:
			 'spec baseline: ''Lib'' with: [ spec repository: ''github://owner/lib:v1/src'' ]; baseline: ''Base'' with: [ spec repository: ''github://owner/base:v1/src'' ]').
	self components in: [ :components |
			| project |
			project := components detect: [ :each | each name = 'lib' ].
			self assert: project references asArray equals: #( 'v1' 'v2' ).
			self assert: project commit isUnknown.
			self assert: (project gaps includesKey: 'commit') ]
]

{ #category : 'tests' }
SbomFolderScannerTest >> testVersionOfPharo [
	"A dependency for another version of Pharo is not one of this"

	tool commit:
		(tool baseline: 'Tool' body: 'spec package: ''Tool-Core''. spec for: #''pharo13.x'' do: [ spec package: ''Tool-Old'' ]').
	self assert: (self namesOf: self components first packages) equals: #( 'BaselineOfTool' 'Tool-Core' ).
	self
		assert: (self namesOf: (self scanner
					  pharoVersion: 13;
					  components) first packages)
		equals: #( 'BaselineOfTool' 'Tool-Core' 'Tool-Old' )
]

{ #category : 'tests' }
SbomFolderScannerTest >> testWithoutNetwork [
	"The direct dependencies are known, and nothing more"

	| components |
	network := SbomNetwork forbidden.
	tool commit: (tool baseline: 'Tool' body: (self baselineNeeding: 'github://owner/lib:v1/src' named: 'Lib')).
	components := self components.
	self assert: (self namesOf: components) equals: #( 'tool' 'lib' ).
	self assert: components second gaps keys asArray equals: #( 'commit' 'dependencies' )
]
