"
I find the components of an image. Each package belongs to one of these, in this order:

1. Pharo, when a baseline that comes with Pharo declares the package, or when the package was loaded while Pharo itself was built, and nothing names another address;
2. a project, when the image kept the address or the commit the package was loaded from, or when a project that Metacello registered declares the package;
3. nothing: it is a loose package, and a note says why.

The packages of one repository at one commit make one component. A repository whose packages come from two commits gives two.

```smalltalk
(SbomImageScanner on: SbomImage new) components
```

I read what the image holds and ask nobody. A commit I do not find is left to `SbomCommitFinder`.
"
Class {
	#name : 'SbomImageScanner',
	#superclass : 'Object',
	#instVars : [
		'image',
		'projects',
		'loosePackages',
		'pharoPackages',
		'addressBook',
		'buildTimes'
	],
	#category : 'SBOM-Image',
	#package : 'SBOM',
	#tag : 'Image'
}

{ #category : 'instance creation' }
SbomImageScanner class >> on: anImage [

	^ self new setImage: anImage
]

{ #category : 'private' }
SbomImageScanner >> add: aPackage from: aProvenance [

	| commit project |
	commit := aPackage commit
		          ifNil: [ SbomFact unknownBecause: 'The image keeps the address of the load, but not its commit' ]
		          ifNotNil: [ :id | SbomFact read: id from: 'Iceberg kept the commit of the load' ].
	project := projects at: (self keyOf: aProvenance value commit: commit) ifAbsentPut: [
			           SbomProject new
				           name: aPackage name;
				           provenance: aProvenance;
				           commit: commit;
				           yourself ].
	project packages add: aPackage
]

{ #category : 'private' }
SbomImageScanner >> addLoose: aPackage because: aFact [

	loosePackages add: (SbomLoosePackage new
			 package: aPackage;
			 provenance: aFact;
			 yourself)
]

{ #category : 'accessing' }
SbomImageScanner >> components [
	"Pharo first, then the other projects and the packages without an origin, by name"

	| pharo others |
	addressBook := SbomAddressBook on: image.
	self findPharoPackages.
	pharo := self makePharo.
	image packages do: [ :each | self place: each ].
	self describeProjects.
	self useIcebergCommits.
	self publishNamesOfPharo.
	others := (projects values copyWithout: pharo) sorted: [ :one :other |
			          one name = other name
				          ifTrue: [ one reference <= other reference ]
				          ifFalse: [ one name caseInsensitiveLessOrEqual: other name ] ].
	^ (SbomProjectMerger merge: { pharo } , others) , loosePackages
]

{ #category : 'private' }
SbomImageScanner >> describeProjects [
	"Give each project its baselines, its name and what was asked of Metacello. A repository at two commits has two projects. The one that holds the baseline is the one that was asked for."

	projects do: [ :project |
			project packages do: [ :each |
				(each name beginsWith: 'BaselineOf') ifTrue: [ project addBaselineName: (each name withoutPrefix: 'BaselineOf') ] ].
			project isPharo ifFalse: [ self nameProject: project ] ].
	addressBook registrationsDo: [ :registration :origin |
			projects do: [ :project |
					((project isAt: origin) and: [ project baselineNames includes: registration baselineName ]) ifTrue: [
						project asksAt: origin baseline: registration baselineName loads: registration loads ] ] ].
	projects do: [ :project | self readReferenceOf: project ]
]

{ #category : 'private' }
SbomImageScanner >> findBuildTimesUntil: aDateAndTime [
	"The build of Pharo goes on after its own packages, with the projects it takes from other repositories. It ends at the first pause."

	| end |
	end := aDateAndTime.
	(image packages collect: [ :each | each loadedAt ] thenReject: [ :each | each isNil or: [ each <= aDateAndTime ] ]) sorted do: [
		:each | each - end <= self longestPause ifTrue: [ end := each ] ].
	buildTimes := (pharoPackages collect: [ :each | each loadedAt ]) min -> end
]

{ #category : 'private' }
SbomImageScanner >> findPharoPackages [
	"What Pharo's own baselines declare, and what was loaded no later than the last of these. Pharo's build leaves neither an address nor a commit on its own packages."

	| candidates declared last |
	candidates := image packages select: [ :each |
		              each loadedAt isNotNil and: [ each origins isEmpty and: [ (addressBook originsOf: each name) isEmpty ] ] ].
	declared := self packagesDeclaredByPharo.
	pharoPackages := (candidates select: [ :each | declared includes: each name ]) asOrderedCollection.
	pharoPackages ifEmpty: [ ^ self ].
	last := (pharoPackages collect: [ :each | each loadedAt ]) max.
	candidates do: [ :each | (each loadedAt <= last and: [ (pharoPackages includes: each) not ]) ifTrue: [ pharoPackages add: each ] ].
	self findBuildTimesUntil: last
]

{ #category : 'initialization' }
SbomImageScanner >> initialize [

	super initialize.
	projects := OrderedDictionary new.
	loosePackages := OrderedCollection new
]

{ #category : 'testing' }
SbomImageScanner >> isFromBuild: aProject [

	^ aProject packages allSatisfy: [ :each |
		  each loadedAt isNotNil and: [ each loadedAt between: buildTimes key and: buildTimes value ] ]
]

{ #category : 'testing' }
SbomImageScanner >> isOneRepository: aCollection [

	^ (aCollection collect: [ :each | each key ] as: Set) size = 1
]

{ #category : 'private' }
SbomImageScanner >> keyOf: anOriginOrNil commit: aFact [

	^ (anOriginOrNil ifNotNil: [ anOriginOrNil key ]) -> aFact value
]

{ #category : 'private' }
SbomImageScanner >> longestPause [
	"Between two loads of the same build"

	^ 10 minutes
]

{ #category : 'private' }
SbomImageScanner >> makePharo [

	| pharo |
	pharo := SbomProject new.
	pharo
		name: 'pharo';
		provenance: (SbomFact compute: SbomOrigin pharo from: 'Pharo is built from this repository');
		packages: (pharoPackages sorted: #name ascending);
		version: (SbomFact read: image pharoVersion from: 'The image says its version');
		commit: (self pharoCommitIn: image pharoCommit);
		publicity: (SbomFact read: true from: 'Pharo is public').
	self register: pharo.
	^ pharo
]

{ #category : 'private' }
SbomImageScanner >> nameProject: aProject [

	(aProject origin ifNotNil: [ :origin | origin name ])
		ifNotNil: [ :name | aProject name: name ]
		ifNil: [ aProject baselineNames ifNotEmpty: [ :names | aProject name: names first ] ]
]

{ #category : 'private' }
SbomImageScanner >> packagesDeclaredByPharo [

	| names |
	names := Set new.
	image baselineNames reject: [ :each | addressBook knowsBaseline: each ] thenDo: [ :each |
			names add: 'BaselineOf' , each.
			(image baselineNamed: each) ifNotNil: [ :baseline | names addAll: (baseline packages collect: [ :package | package name ]) ] ].
	^ names
]

{ #category : 'private' }
SbomImageScanner >> pharoCommitIn: aStringOrNil [

	^ (aStringOrNil isNotNil and: [ aStringOrNil size = 40 ])
		  ifTrue: [ SbomFact read: aStringOrNil from: 'The image says the commit of Pharo it was built from' ]
		  ifFalse: [ SbomFact unknownBecause: 'The image does not say the commit of Pharo it was built from' ]
]

{ #category : 'private' }
SbomImageScanner >> place: aPackage [

	| provenance |
	(pharoPackages includes: aPackage) ifTrue: [ ^ self ].
	aPackage isLoaded ifFalse: [
			^ self
				  addLoose: aPackage
				  because: (SbomFact unknownBecause: 'The package was made or filed in here: the image has no trace of a load') ].
	provenance := self provenanceOf: aPackage.
	(provenance isUnknown and: [ aPackage commit isNil ])
		ifTrue: [ self addLoose: aPackage because: provenance ]
		ifFalse: [ self add: aPackage from: provenance ]
]

{ #category : 'private' }
SbomImageScanner >> provenanceDeclaredIn: aCollection [

	aCollection ifEmpty: [ ^ SbomFact unknownBecause: 'The package was loaded, but the image did not keep the address' ].
	^ (self isOneRepository: aCollection)
		  ifTrue: [
		  SbomFact compute: aCollection first from: 'A project that Metacello registered at this address declares the package' ]
		  ifFalse: [ SbomFact unknownBecause: 'Several projects that Metacello registered declare the package' ]
]

{ #category : 'private' }
SbomImageScanner >> provenanceOf: aPackage [
	"The one repository of aPackage. When the image kept several addresses, a project that Metacello registered decides."

	| declared kept |
	declared := addressBook originsOf: aPackage name.
	kept := aPackage origins reject: [ :each | each isUseless ].
	kept ifEmpty: [ ^ self provenanceDeclaredIn: declared ].
	kept
		detect: [ :each | declared anySatisfy: [ :other | other key = each key ] ]
		ifFound: [ :each | ^ SbomFact read: each from: 'The image kept the address of the load, and Metacello registered it' ].
	(aPackage commit isNotNil or: [ self isOneRepository: kept ]) ifTrue: [
		^ SbomFact read: kept first from: 'The image kept the address of the load' ].
	^ SbomFact unknownBecause: 'The image keeps several addresses for the package, and nothing says which one served'
]

{ #category : 'private' }
SbomImageScanner >> publishNamesOfPharo [
	"A package without an address stays unnamed, because it can come from a private repository. The names that Pharo's own baselines give are public."

	| declared |
	declared := self packagesDeclaredByPharo.
	projects values
		select: [ :each | each provenance isUnknown and: [ each packages allSatisfy: [ :package | declared includes: package name ] ] ]
		thenDo: [ :each | each publicity: (SbomFact read: true from: 'The baselines of Pharo declare its packages') ]
]

{ #category : 'private' }
SbomImageScanner >> readReferenceOf: aProject [
	"Without a registration, the address the package keeps names the tag. Monticello writes `master` there also when nobody asked for a branch, so `master` says nothing."

	(aProject references isEmpty and: [ aProject provenance isKnown ]) ifTrue: [
		aProject origin reference ifNotNil: [ :reference | reference = 'master' ifFalse: [ aProject addReference: reference ] ] ]
]

{ #category : 'private' }
SbomImageScanner >> register: aProject [

	projects at: (self keyOf: aProject origin commit: aProject commit) put: aProject
]

{ #category : 'initialization' }
SbomImageScanner >> setImage: anImage [

	image := anImage
]

{ #category : 'private' }
SbomImageScanner >> useIcebergCommits [
	"The build of Pharo loads projects without their commit, and registers their repositories in Iceberg with it. This says nothing of a package loaded again later."

	| commits |
	buildTimes ifNil: [ ^ self ].
	commits := image icebergCommits.
	projects values select: [ :each | each commit isUnknown and: [ self isFromBuild: each ] ] thenDo: [ :project |
			({ project name } , project baselineNames collect: [ :name | commits at: name ifAbsent: [ nil ] ] as: Set)
				remove: nil ifAbsent: [ ];
				in: [ :found |
						found size = 1 ifTrue: [
								project commit:
										(SbomFact read: found anyOne from: 'Iceberg registered the repository at this commit when Pharo was built') ] ] ]
]
