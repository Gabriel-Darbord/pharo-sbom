"
I test in which component each package of an image goes, and that the scanner says how it knows it.
"
Class {
	#name : 'SbomImageScannerTest',
	#superclass : 'TestCase',
	#instVars : [
		'image',
		'buildTime',
		'laterTime'
	],
	#category : 'SBOM-Tests-Image',
	#package : 'SBOM-Tests',
	#tag : 'Image'
}

{ #category : 'running' }
SbomImageScannerTest >> commit: aDigit [

	^ String new: 40 withAll: aDigit
]

{ #category : 'running' }
SbomImageScannerTest >> componentNamed: aString [

	^ self components detect: [ :each | each name = aString ]
]

{ #category : 'running' }
SbomImageScannerTest >> components [

	^ (SbomImageScanner on: image) components
]

{ #category : 'running' }
SbomImageScannerTest >> namesOf: aProject [

	^ aProject packages collect: [ :each | each name ] as: Array
]

{ #category : 'running' }
SbomImageScannerTest >> setUp [

	super setUp.
	buildTime := DateAndTime
		             year: 2025
		             month: 1
		             day: 1
		             hour: 10
		             minute: 0
		             second: 0.
	laterTime := DateAndTime year: 2025 month: 6 day: 1.
	image := SbomFakeImage new.
	image addPharoPackage: 'Kernel' at: buildTime
]

{ #category : 'tests' }
SbomImageScannerTest >> testAddressFoundThroughARegistration [
	"The package lost the address of its load, and one registered project declares it"

	| tool |
	image register: 'Tool' at: 'github://owner/tool:v1.0.0/src' declaring: #( 'Tool-Core' ).
	(image addPackage: 'Tool-Core') loadedAt: laterTime.
	tool := self componentNamed: 'tool'.
	self assert: tool provenance certainty equals: #computed
]

{ #category : 'tests' }
SbomImageScannerTest >> testChangedPackage [

	| tool |
	(image addPackage: 'Tool-Core' from: 'github://owner/tool:v1.0.0/src' at: laterTime) isChanged: true.
	image addPackage: 'Tool-Tests' from: 'github://owner/tool:v1.0.0/src' at: laterTime.
	tool := self componentNamed: 'tool'.
	self assert: (tool changedPackages collect: [ :each | each name ] as: Array) equals: #( 'Tool-Core' )
]

{ #category : 'tests' }
SbomImageScannerTest >> testIcebergCommitCountsForTheBuildOnly [
	"Pharo's build registers its projects in Iceberg with their commit. A project loaded again later has another one."

	image icebergCommits
		at: 'old' put: (self commit: $a);
		at: 'new' put: (self commit: $b).
	image addPackage: 'Old-Core' from: 'github://owner/old:v1/src' at: buildTime + 5 minutes.
	image addPackage: 'New-Core' from: 'github://owner/new:v1/src' at: laterTime.
	self assert: (self componentNamed: 'old') commit value equals: (self commit: $a).
	self assert: (self componentNamed: 'new') commit isUnknown
]

{ #category : 'tests' }
SbomImageScannerTest >> testMasterIsNoReference [
	"Monticello writes master when nobody asked for a branch"

	image addPackage: 'Tool-Core' from: 'github://owner/tool:master/src' at: laterTime.
	self assertEmpty: (self componentNamed: 'tool') references
]

{ #category : 'tests' }
SbomImageScannerTest >> testOneRepositoryAtTwoCommits [

	| tools |
	#( 'Tool-Core' $a 'Tool-Tests' $a 'Tool-UI' $b ) pairsDo: [ :name :digit |
			(image addPackage: name)
				origins: { (SbomOrigin fromAddress: 'https://github.com/owner/tool.git') };
				commit: (self commit: digit) ].
	tools := self components select: [ :each | each name = 'tool' ].
	self
		assertCollection: (tools collect: [ :each | self namesOf: each ])
		hasSameElements: #( #( 'Tool-Core' 'Tool-Tests' ) #( 'Tool-UI' ) )
]

{ #category : 'tests' }
SbomImageScannerTest >> testPackageMadeByHand [

	| mine |
	(image addPackage: 'Mine') isChanged: true.
	mine := self componentNamed: 'Mine'.
	self deny: mine isProject.
	self assert: mine provenance isUnknown.
	self assert: (mine provenance explanation includesSubstring: 'made or filed in here').
	self assert: (mine gaps includesKey: 'origin')
]

{ #category : 'tests' }
SbomImageScannerTest >> testPackageWithItsAddressOnly [

	| tool |
	image register: 'Tool' at: 'github://owner/tool:v1.x.x/src' declaring: #( 'Tool-Core' ).
	image addPackage: 'Tool-Core' from: 'github://owner/tool:v1.x.x/src' at: laterTime.
	image addPackage: 'BaselineOfTool' from: 'github://owner/tool:v1.x.x/src' at: laterTime.
	tool := self componentNamed: 'tool'.
	self assert: (self namesOf: tool) equals: #( 'BaselineOfTool' 'Tool-Core' ).
	self assert: tool referenceAsked equals: 'v1.x.x'.
	self assert: tool origin directory equals: 'src'.
	self assert: tool commit isUnknown.
	self assert: (tool gaps includesKey: 'commit')
]

{ #category : 'tests' }
SbomImageScannerTest >> testPackageWithItsCommit [

	| tool |
	(image addPackage: 'Tool-Core')
		origins: { (SbomOrigin fromAddress: 'git@github.com:owner/tool.git') };
		commit: (self commit: $a).
	tool := self componentNamed: 'tool'.
	self assert: tool provenance certainty equals: #read.
	self assert: tool origin key equals: 'github.com/owner/tool'.
	self assert: tool commit certainty equals: #read.
	self assert: tool commit value equals: (self commit: $a)
]

{ #category : 'tests' }
SbomImageScannerTest >> testPharo [

	| pharo |
	(image addPackage: 'Collections') loadedAt: buildTime - 1 minute.
	pharo := self components first.
	self assert: pharo isPharo.
	self assert: (self namesOf: pharo) equals: #( 'Collections' 'Kernel' ).
	self assert: pharo version value equals: '14.0.0+build.1'.
	self assert: pharo commit certainty equals: #read
]

{ #category : 'tests' }
SbomImageScannerTest >> testSeveralAddressesDecideNothing [

	| package |
	package := image addPackage: 'Tool-Core' from: 'github://owner/tool:v1.0.0/src' at: laterTime.
	package origins: package origins , { (SbomOrigin fromAddress: 'github://other/tool:v1.0.0/src') }.
	self assert: (self componentNamed: 'Tool-Core') provenance isUnknown
]

{ #category : 'tests' }
SbomImageScannerTest >> testThisImage [
	"Every package goes into one component, and nothing is lost"

	| components names |
	image := SbomImage new.
	components := self components.
	names := components flatCollect: [ :each |
			         each isProject
				         ifTrue: [ self namesOf: each ]
				         ifFalse: [ { each name } ] ].
	self assertCollection: names hasSameElements: (image packages collect: [ :each | each name ]).
	self assert: components first isPharo
]

{ #category : 'tests' }
SbomImageScannerTest >> testTwoRegistrationsDecideNothing [

	| loose |
	image register: 'Tool' at: 'github://owner/tool:v1.0.0/src' declaring: #( 'Tool-Core' ).
	image register: 'Fork' at: 'github://other/tool:v1.0.0/src' declaring: #( 'Tool-Core' ).
	(image addPackage: 'Tool-Core') loadedAt: laterTime.
	loose := self componentNamed: 'Tool-Core'.
	self deny: loose isProject.
	self assert: loose provenance isUnknown.
	self assert: (loose provenance explanation includesSubstring: 'Several')
]
