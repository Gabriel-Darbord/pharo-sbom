"
I find the components of a project in a folder, from its baselines. Nothing is loaded.

```smalltalk
(SbomFolderScanner new
	folder: '/path/to/clone' asFileReference;
	network: SbomNetwork allowed;
	baselines: #( 'Tool' );
	groups: #( 'Tests' );
	components) first
```

The first component is the project of the folder. The others are the projects that a load would take now, each with the packages that the groups reach.

I resolve a tag or a branch with the server, and I read the baseline of the dependency at that commit, without loading it, and so on. Without the network I know the direct dependencies only, and their commits stay unknown.

When baselines ask for one repository at two commits, its commit is unknown: Metacello decides during the load.
"
Class {
	#name : 'SbomFolderScanner',
	#superclass : 'Object',
	#instVars : [
		'files',
		'clone',
		'history',
		'network',
		'pharoVersion',
		'asked',
		'groups',
		'projects',
		'owners',
		'baselines',
		'requests',
		'pending',
		'filesOfProjects',
		'packageNames'
	],
	#category : 'SBOM-Checkout',
	#package : 'SBOM',
	#tag : 'Checkout'
}

{ #category : 'private' }
SbomFolderScanner >> ask: aCollectionOrNil of: aBaselineName in: aProject [

	| known new |
	self claim: aBaselineName for: aProject.
	known := requests at: aProject -> aBaselineName ifAbsentPut: [ Set new ].
	new := (aCollectionOrNil isEmptyOrNil
		        ifTrue: [ #( 'default' ) ]
		        ifFalse: [ aCollectionOrNil ]) reject: [ :each | known includes: each ].
	new ifEmpty: [ ^ self ].
	known addAll: new.
	aProject addLoads: new for: aBaselineName.
	pending add: {
			aProject.
			aBaselineName.
			new }
]

{ #category : 'private' }
SbomFolderScanner >> baselineNamed: aBaselineName of: aProject [

	| baseline source |
	baselines at: aBaselineName ifPresent: [ :known | (owners at: aBaselineName) == aProject ifTrue: [ ^ known ] ].
	source := self filesOf: aProject.
	baseline := source ifNotNil: [ source baselineNamed: aBaselineName pharo: pharoVersion ].
	baseline ifNil: [
			aProject dependencies: (SbomFact unknownBecause: (self reasonFor: aBaselineName without: source)).
			^ nil ].
	^ baselines at: aBaselineName ifAbsentPut: [ baseline ]
]

{ #category : 'configuring' }
SbomFolderScanner >> baselines: aCollectionOrNil [
	"The names after `BaselineOf` to start from. Without them, all the baselines of the folder."

	asked := aCollectionOrNil
]

{ #category : 'private' }
SbomFolderScanner >> claim: aBaselineName for: aProject [
	"Metacello loads one baseline of a name, so two repositories that offer it cannot both be loaded. The reason does not say the name, because one of the two can be private."

	| owner |
	aProject addBaselineName: aBaselineName.
	owner := owners at: aBaselineName ifAbsentPut: [ aProject ].
	owner == aProject ifTrue: [ ^ self ].
	{
		owner.
		aProject } do: [ :each |
			each dependencies:
				(SbomFact unknownBecause:
					 'Another repository offers a baseline of the same name, and Metacello takes one of them when it loads') ]
]

{ #category : 'accessing' }
SbomFolderScanner >> clone [
	"The clone that holds the folder, or nil"

	^ clone
]

{ #category : 'accessing' }
SbomFolderScanner >> codeOf: aPackage in: aProject [
	"The code of a package at the commit of its project, or nil. The files of a dependency hold only its baselines, so its code comes from its history."

	| source commits |
	source := (self filesOf: aProject) ifNil: [ ^ nil ].
	aProject == self root ifTrue: [ ^ source packageFiles codeOf: aPackage name ].
	commits := network historyOf: aProject origin.
	^ commits codeOf: aPackage name in: source directory at: (commits commitNamed: aProject commit value)
]

{ #category : 'private' }
SbomFolderScanner >> commitOfRoot [

	clone ifNil: [ ^ SbomFact unknownBecause: 'The folder is not inside a clone of git' ].
	^ (history ifNotNil: [ history commitNamed: 'HEAD' ])
		  ifNil: [ SbomFact unknownBecause: 'The clone has no commit' ]
		  ifNotNil: [ :commit | SbomFact read: commit id from: 'The clone is at this commit' ]
]

{ #category : 'accessing' }
SbomFolderScanner >> components [

	projects at: 'root' put: self makeRoot.
	(self namesOfRoot: self root) do: [ :each | self ask: groups of: each in: self root ].
	self followRequests.
	self markChangesIn: self root.
	projects do: [ :each | each packages sort: #name ascending ].
	(SbomDependencyGraph projects: projects values baselines: [ :name | baselines at: name ifAbsent: [ nil ] ]) connect.
	^ projects values
]

{ #category : 'private' }
SbomFolderScanner >> downloadFilesOf: aProject [

	| commits |
	(aProject origin isNil or: [ aProject commit isUnknown ]) ifTrue: [ ^ nil ].
	commits := (network historyOf: aProject origin) ifNil: [ ^ nil ].
	^ (commits commitNamed: aProject commit value) ifNotNil: [ :commit |
		  commits filesAt: commit directory: aProject origin directory ]
]

{ #category : 'accessing' }
SbomFolderScanner >> filesOf: aProject [
	"The files of a project at its commit, or nil. Those of the folder are the ones on the disk."

	aProject == self root ifTrue: [ ^ files ].
	^ filesOfProjects at: aProject ifAbsentPut: [ self downloadFilesOf: aProject ]
]

{ #category : 'configuring' }
SbomFolderScanner >> folder: aFileReference [

	clone := SbomClone around: aFileReference.
	files := clone
		         ifNil: [ SbomProjectFiles in: aFileReference asAbsolute directory: '' ]
		         ifNotNil: [ SbomProjectFiles in: clone root directory: clone directory ].
	history := clone ifNotNil: [ self historyOfClone ]
]

{ #category : 'private' }
SbomFolderScanner >> follow: aBaselineName of: aProject groups: aCollection [

	| baseline |
	baseline := (self baselineNamed: aBaselineName of: aProject) ifNil: [ ^ self ].
	aProject
		addSystems: baseline systems;
		addPackage: (SbomPackage named: 'BaselineOf' , aBaselineName).
	(baseline entriesReachedFrom: aCollection) do: [ :entry |
			entry isPackage
				ifTrue: [ self followPackage: entry of: aBaselineName in: aProject ]
				ifFalse: [ self followProject: entry from: aProject ] ]
]

{ #category : 'private' }
SbomFolderScanner >> followPackage: anEntry of: aBaselineName in: aProject [
	"A baseline can take one package from another repository"

	| project names |
	project := anEntry address ifNil: [ aProject ] ifNotNil: [ self ownerOf: anEntry in: aProject ].
	project addPackage: (SbomPackage named: anEntry name).
	names := self packageNamesOf: project.
	(names isNil or: [ names includes: anEntry name ]) ifFalse: [
		aProject addDoubt: 'The package ' , anEntry name , ' is not in the files of its repository' of: aBaselineName ]
]

{ #category : 'private' }
SbomFolderScanner >> followProject: anEntry from: aProject [

	| project |
	project := self ownerOf: anEntry in: aProject.
	anEntry baselineName
		ifNil: [ project dependencies: (SbomFact unknownBecause: 'The project has a configuration, and only baselines are read') ]
		ifNotNil: [ :name | self ask: anEntry loads of: name in: project ]
]

{ #category : 'private' }
SbomFolderScanner >> followRequests [

	[ pending isEmpty ] whileFalse: [
			| request |
			request := pending removeFirst.
			self follow: request second of: request first groups: request third ]
]

{ #category : 'configuring' }
SbomFolderScanner >> groups: aCollectionOrNil [
	"What to load of these baselines. Without it, their default group."

	groups := aCollectionOrNil
]

{ #category : 'private' }
SbomFolderScanner >> historyOfClone [

	^ [ clone history ]
		  on: Error
		  do: [ nil ]
]

{ #category : 'initialization' }
SbomFolderScanner >> initialize [

	super initialize.
	network := SbomNetwork forbidden.
	pharoVersion := SystemVersion current major.
	projects := OrderedDictionary new.
	owners := Dictionary new.
	baselines := Dictionary new.
	requests := Dictionary new.
	filesOfProjects := IdentityDictionary new.
	packageNames := IdentityDictionary new.
	pending := OrderedCollection new
]

{ #category : 'private' }
SbomFolderScanner >> makeRoot [

	| root |
	root := self newProject.
	root
		provenance: self provenanceOfRoot;
		commit: self commitOfRoot;
		name: (root origin
				 ifNil: [ files baselineNames ifEmpty: [ 'project' ] ifNotEmpty: [ :names | names first ] ]
				 ifNotNil: [ :origin | origin name ]).
	^ root
]

{ #category : 'private' }
SbomFolderScanner >> markChangesIn: aProject [
	"A package whose files are not those of the commit"

	| commit |
	aProject commit isUnknown ifTrue: [ ^ self ].
	commit := history commitNamed: 'HEAD'.
	aProject packages do: [ :each |
		each isChanged: (files packageFiles codeOf: each name) ~= (history codeOf: each name in: files directory at: commit) ]
]

{ #category : 'private' }
SbomFolderScanner >> namesOfRoot: aProject [

	| names |
	names := asked isEmptyOrNil
		         ifTrue: [ files baselineNames ]
		         ifFalse: [ asked ].
	names ifEmpty: [ aProject dependencies: (SbomFact unknownBecause: 'The folder holds no baseline') ].
	^ names
]

{ #category : 'configuring' }
SbomFolderScanner >> network: aNetwork [

	network := aNetwork
]

{ #category : 'private' }
SbomFolderScanner >> newProject [

	^ SbomProject new
		  isDeclared: true;
		  yourself
]

{ #category : 'private' }
SbomFolderScanner >> note: aCommit in: aProject [
	"Another baseline asks for the same repository"

	(aProject commit isKnown and: [ aProject commit value ~= aCommit value ]) ifTrue: [
			aProject commit:
				(SbomFact unknownBecause: 'Baselines ask for several versions of the project, and Metacello takes one of them when it loads') ].
	^ aProject
]

{ #category : 'private' }
SbomFolderScanner >> ownerOf: anEntry in: aProject [
	"The project whose repository holds the entry"

	^ (anEntry address = SbomBaselineReader sameRepository or: [ anEntry address = '' ])
		  ifTrue: [ aProject ]
		  ifFalse: [ self projectFor: anEntry ]
]

{ #category : 'private' }
SbomFolderScanner >> packageNamesOf: aProject [
	"The packages in the files of a project at its commit, or nil. The files of a dependency hold only its baselines, so the names come from its history."

	^ packageNames at: aProject ifAbsentPut: [
			  (self filesOf: aProject) ifNotNil: [ :source |
					  aProject == self root
						  ifTrue: [ source packageFiles packageNames asSet ]
						  ifFalse: [
								  | commits |
								  commits := network historyOf: aProject origin.
								  (commits namesIn: source directory of: (commits commitNamed: aProject commit value))
									  collect: [ :each | each withoutSuffix: '.package' ]
									  as: Set ] ] ]
]

{ #category : 'configuring' }
SbomFolderScanner >> pharoVersion: aNumber [
	"The version of Pharo for which the baselines are read. Without it, the one of this image."

	pharoVersion := aNumber
]

{ #category : 'private' }
SbomFolderScanner >> projectFor: anEntry [
	"A baseline can also name the repository of the folder by its full address"

	| origin commit |
	origin := anEntry address ifNotNil: [ :address | SbomOrigin fromAddress: address ].
	(origin isNil or: [ origin isUseless or: [ origin isDisk ] ]) ifTrue: [ ^ self projectWithoutAddressFor: anEntry ].
	(self root isAt: origin) ifTrue: [ ^ self root ].
	commit := network commitOf: origin.
	^ (projects at: origin key ifPresent: [ :project | self note: commit in: project ] ifAbsentPut: [
				   self newProject
					   name: origin name;
					   provenance: (SbomFact read: origin from: 'A baseline names this address');
					   commit: commit;
					   yourself ])
		  addReference: origin reference;
		  yourself
]

{ #category : 'private' }
SbomFolderScanner >> projectWithoutAddressFor: anEntry [

	^ projects at: 'baseline:' , anEntry name ifAbsentPut: [
			  self newProject
				  name: anEntry name;
				  provenance: (SbomFact unknownBecause: 'The baseline names no server for this project');
				  commit: (SbomFact unknownBecause: 'The baseline names no server for this project');
				  yourself ]
]

{ #category : 'private' }
SbomFolderScanner >> provenanceOfRoot [

	| origin |
	clone ifNil: [ ^ SbomFact unknownBecause: 'The folder is not inside a clone of git' ].
	origin := clone origin ifNil: [ ^ SbomFact unknownBecause: 'The clone names no repository on a server' ].
	origin directory: files directory.
	^ SbomFact read: origin from: 'The clone names this repository as its origin'
]

{ #category : 'private' }
SbomFolderScanner >> reasonFor: aBaselineName without: someFilesOrNil [

	^ someFilesOrNil
		  ifNil: [ 'BaselineOf' , aBaselineName , ' was not read. ' , network silence ]
		  ifNotNil: [ 'BaselineOf' , aBaselineName , ' is not in the files of the project' ]
]

{ #category : 'accessing' }
SbomFolderScanner >> root [

	^ projects at: 'root'
]
