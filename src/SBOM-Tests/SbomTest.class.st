"
I make whole bills, of an image and of a folder, and test what people read in them: nothing private, and the same file for the same image.
"
Class {
	#name : 'SbomTest',
	#superclass : 'TestCase',
	#instVars : [
		'planted'
	],
	#category : 'SBOM-Tests-Facade',
	#package : 'SBOM-Tests',
	#tag : 'Facade'
}

{ #category : 'tests' }
SbomTest >> assertNothingPrivateIn: aBill except: aCollection [

	| everything |
	everything := {
		              planted folder pathString.
		              planted folder basename.
		              FileLocator home asFileReference pathString.
		              FileLocator imageDirectory asFileReference pathString.
		              'somebody'.
		              'secret'.
		              'example.org'.
		              'owner/tool'.
		              'Tool-Core'.
		              'BaselineOfTool' }.
	SbomDocument specVersions do: [ :version |
			| json |
			json := (aBill documentIn: version) json.
			(everything difference: aCollection) do: [ :each |
				self deny: (json includesSubstring: each) description: each , ' is in the file' ] ]
]

{ #category : 'running' }
SbomTest >> image [
	"One of Pharo's packages, one of a public project, one of the private project in the clone, and one made by hand"

	| image time |
	time := DateAndTime year: 2025 month: 1 day: 1.
	image := SbomFakeImage new.
	image
		addPharoPackage: 'Kernel' at: time;
		addPackage: 'Public-Core' from: 'github://owner/public:v1.0.0/src' at: time + 1 day;
		addPackage: 'Tool-Core' from: 'tonel://' , (planted folder / 'src') pathString at: DateAndTime now + 1 minute;
		addPackage: 'Mine'.
	^ image
]

{ #category : 'running' }
SbomTest >> setUp [

	super setUp.
	planted := SbomPlantedRepository new.
	planted cloneOf: 'https://somebody:secret@example.org/owner/tool.git'.
	planted commit: (planted baseline: 'Tool' body: 'spec package: ''Tool-Core''') , (planted package: 'Tool-Core' method: '^ 1')
		, { ('LICENSE' -> SbomLicenceTextTest mit) }
]

{ #category : 'running' }
SbomTest >> tearDown [

	planted delete.
	super tearDown
]

{ #category : 'tests' }
SbomTest >> testFolder [

	| bill subject |
	bill := Sbom new showPrivate ofFolder: planted folder.
	subject := bill subject.
	self assert: bill name equals: 'tool'.
	self assert: subject licence value equals: 'MIT'.
	self assert: subject contentHash isKnown.
	self assert: subject commit isKnown.
	self assert: (subject packages collect: [ :each | each name ] as: Array) equals: #( 'BaselineOfTool' 'Tool-Core' ).
	self assert: bill isComplete.
	self assertEmpty: bill unknownLicences
]

{ #category : 'tests' }
SbomTest >> testFolderKeepsItsNameForItself [

	| bill |
	bill := Sbom new ofFolder: planted folder.
	self assert: bill name equals: 'private-project-1'.
	self deny: bill isComplete
]

{ #category : 'tests' }
SbomTest >> testImage [

	| bill |
	bill := (Sbom new image: self image) ofImage.
	self assert: (bill projects collect: [ :each | each displayName ] as: Array) equals: #( 'pharo' 'public' 'private-project-1' ).
	self assert: bill subject isNil.
	self deny: bill isComplete.
	self assert: bill name equals: 'Pharo image'.
	self assert: (bill components detect: [ :each | each name = 'Mine' ]) contentHash value size equals: 64
]

{ #category : 'tests' }
SbomTest >> testImageWithPrivateNames [

	| bill |
	bill := (Sbom new
		         image: self image;
		         showPrivate;
		         yourself) ofImage.
	self assertCollection: (bill projects collect: [ :each | each displayName ]) includesAll: #( 'tool' ).
	self assert: (bill projects detect: [ :each | each name = 'tool' ]) origin repositoryUrl equals: 'https://example.org/owner/tool'
]

{ #category : 'tests' }
SbomTest >> testNothingPrivateInAFile [
	"A project loaded from a clone on the disk, whose address holds a name and a password"

	self assertNothingPrivateIn: (Sbom new image: self image) ofImage except: #(  ).
	self assertNothingPrivateIn: (Sbom new ofFolder: planted folder) except: #(  )
]

{ #category : 'tests' }
SbomTest >> testPrivateNamesOnRequest [
	"The names were asked for. The path, the user and the password never are."

	| asked |
	asked := #( 'example.org' 'owner/tool' 'Tool-Core' 'BaselineOfTool' ).
	self
		assertNothingPrivateIn: (Sbom new
				 image: self image;
				 showPrivate;
				 yourself) ofImage
		except: asked.
	self assertNothingPrivateIn: (Sbom new showPrivate ofFolder: planted folder) except: asked
]

{ #category : 'tests' }
SbomTest >> testSameImageGivesTheSameFile [

	| one other |
	one := (Sbom new image: self image) ofImage.
	other := (Sbom new image: self image) ofImage.
	other
		createdAt: one createdAt;
		serialNumber: one serialNumber.
	self assert: one json equals: other json
]
