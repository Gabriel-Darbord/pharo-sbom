"
I am the part of the truth check that runs inside the images. `checks/truth/run.sh` starts me, and asks git for the true commits.

One case takes two runs of one image, with a folder for what they say:

```smalltalk
(SbomTruthCheck in: '/tmp/case' asFileReference) load.
""""here the script reads loaded.txt, and writes the commits that git names in truth.txt""""
(SbomTruthCheck in: '/tmp/case' asFileReference) measure
```

`case.json` in the folder says what to do:

- `baseline`, `address` and `loads`: what Metacello is asked;
- `iceberg`: whether Iceberg takes part in the load;
- `recorded`: whether `SbomLoadRecorder` watches it;
- `pretend`: a tag to write in the place of the one that was loaded. The image then looks as if that tag had named the loaded commit, and had moved since;
- `clean`: whether to delete the downloads that Metacello leaves next to the image.

`measure` writes `result.json`: for each project that the case loaded, the true commit, the commit that each way finds alone, the commit in the bill, and whether the bill lost the project. `SbomTruthReport` counts them.
"
Class {
	#name : 'SbomTruthCheck',
	#superclass : 'Object',
	#instVars : [
		'image',
		'network',
		'folder',
		'case'
	],
	#category : 'SBOM-Checks',
	#package : 'SBOM-Checks'
}

{ #category : 'instance creation' }
SbomTruthCheck class >> in: aFolder [

	^ self new setFolder: aFolder
]

{ #category : 'testing' }
SbomTruthCheck >> isCodeOf: aProject at: aTruth [
	"Whether the library reads the same code, and the same tree, at the true commit. It checks the truth itself: false says that git was asked about another load. Answer nil when the network does not know the repository."

	| history commit |
	aProject origin isGit ifFalse: [ ^ nil ].
	history := (network historyOf: aProject origin) ifNil: [ ^ nil ].
	commit := (history commitNamed: aTruth first) ifNil: [ ^ false ].
	^ (history nameOfFolder: '' at: commit) = aTruth second and: [
			  (aProject packages reject: [ :each | each isChanged ]) allSatisfy: [ :each |
				  image has: (history codeOf: each name in: aProject origin directory at: commit) in: each ] ]
]

{ #category : 'loading' }
SbomTruthCheck >> load [
	"Run the case, and write the address of each project that Metacello registered for it"

	| before run |
	before := self registeredAddresses.
	Iceberg enableMetacelloIntegration: (case at: 'iceberg').
	run := [ self runMetacello ].
	(case at: 'recorded')
		ifTrue: [ SbomLoadRecorder record: run ]
		ifFalse: [ run value ].
	self write: (self registeredAddresses reject: [ :each | before includes: each ]) to: 'loaded.txt'.
	(case at: 'pretend') ifNotNil: [ :tag | self pretend: tag ].
	(case at: 'clean') ifTrue: [ image downloadFolders do: [ :each | each ensureDeleteAll ] ]
]

{ #category : 'measuring' }
SbomTruthCheck >> lostAmong: keys kept: projects [
	"A result for each repository that Metacello loaded and the scanner does not know"

	| known |
	known := projects collect: [ :each | each origin key ] as: Set.
	^ keys sorted reject: [ :each | known includes: each ] thenCollect: [ :each |
			  OrderedDictionary new
				  at: 'pharo' put: image pharoVersion;
				  at: 'case' put: folder basename;
				  at: 'project' put: each;
				  at: 'lost' put: true;
				  yourself ]
]

{ #category : 'measuring' }
SbomTruthCheck >> measure [
	"For each project of the case: the truth, what each way finds alone, and what the bill says"

	| kept bill truths results |
	truths := self truths.
	[
		kept := (SbomImageScanner on: image) components.
		bill := Sbom new
			        allowNetwork;
			        showPrivate;
			        ofImage.
		kept := kept select: [ :each | each isProject and: [ each origin isNotNil and: [ truths includesKey: each origin key ] ] ].
		results := kept
			           collect: [ :each | self measure: each truth: (truths at: each origin key) in: bill projects ]
			           as: OrderedCollection.
		results addAll: (self lostAmong: truths keys kept: kept).
		folder / 'result.json' writeStreamDo: [ :stream | STONJSON put: results asArray onStreamPretty: stream ] ] ensure: [
		network release ]
]

{ #category : 'measuring' }
SbomTruthCheck >> measure: aProject truth: aTruth in: projects [

	| result found listed |
	result := OrderedDictionary new.
	listed := self projectOf: aProject in: projects.
	found := self ways collect: [ :way | (way image: image network: network) factFor: aProject ].
	found at: 'image' put: aProject commit.
	listed ifNotNil: [ found at: 'bill' put: listed commit ].
	result
		at: 'pharo' put: image pharoVersion;
		at: 'case' put: folder basename;
		at: 'project' put: aProject origin key;
		at: 'lost' put: listed isNil;
		at: 'asked' put: aProject references asArray;
		at: 'truth' put: aTruth first;
		at: 'tree' put: aTruth second;
		at: 'sameCode' put: (self isCodeOf: aProject at: aTruth);
		at: 'changed' put: (aProject changedPackages collect: [ :each | each name ] as: Array);
		at: 'found' put: (found collect: [ :fact |
						 OrderedDictionary new
							 at: 'commit' put: fact value;
							 at: 'why' put: fact explanation;
							 yourself ]).
	^ result
]

{ #category : 'loading' }
SbomTruthCheck >> pretend: aTag [
	"Write aTag where Metacello and Monticello keep the tag of the load"

	| old |
	old := (SbomOrigin fromAddress: (case at: 'address')) reference.
	MetacelloProjectRegistration registry registrations do: [ :each |
			each projectName = (case at: 'baseline') ifTrue: [
				(self repositorySpecsOf: each projectSpec) do: [ :spec | spec description: (spec description copyReplaceAll: old with: aTag) ] ] ].
	MCWorkingCopy registry valuesDo: [ :copy |
			copy repositoryGroup repositories do: [ :each |
				((each isKindOf: MCGitHubRepository) and: [ each projectVersion = old ]) ifTrue: [
					each instVarNamed: #projectVersion put: aTag ] ] ]
]

{ #category : 'private' }
SbomTruthCheck >> projectOf: aProject in: projects [
	"The bill can have joined aProject with another part, so I look for one of its packages. Answer nil when the bill lost it."

	| name |
	name := aProject packages first name.
	^ projects detect: [ :each | each packages anySatisfy: [ :package | package name = name ] ] ifNone: [ nil ]
]

{ #category : 'private' }
SbomTruthCheck >> registeredAddresses [

	^ image registrations collect: [ :each | each address ] as: Set
]

{ #category : 'private' }
SbomTruthCheck >> repositorySpecsOf: aProjectSpec [
	"Pharo 14 keeps them in a list, and Pharo 13 in a dictionary that it calls `map`"

	| selector |
	selector := #( repositorySpecs map ) detect: [ :each | aProjectSpec repositories respondsTo: each ].
	^ (aProjectSpec repositories perform: selector) asArray
]

{ #category : 'loading' }
SbomTruthCheck >> runMetacello [

	| metacello |
	metacello := Metacello new.
	metacello
		baseline: (case at: 'baseline');
		repository: (case at: 'address');
		onConflictUseLoaded;
		onUpgradeUseLoaded;
		onWarningLog.
	(case at: 'loads') ifNil: [ metacello load ] ifNotNil: [ :loads | metacello load: loads ]
]

{ #category : 'initialization' }
SbomTruthCheck >> setFolder: aFolder [

	folder := aFolder.
	image := SbomImage new.
	network := SbomNetwork allowed.
	case := folder / 'case.json' readStreamDo: [ :stream | STONJSON fromStream: stream ]
]

{ #category : 'private' }
SbomTruthCheck >> truths [
	"What git says, a commit and its tree, by the key of the repository"

	| truths |
	truths := Dictionary new.
	(folder / 'truth.txt') contents linesDo: [ :line |
			| fields |
			fields := line splitOn: $|.
			fields size = 3 ifTrue: [ truths at: fields first put: fields allButFirst ] ].
	^ truths
]

{ #category : 'accessing' }
SbomTruthCheck >> ways [

	^ OrderedDictionary new
		  at: 'server' put: SbomServerEvidence;
		  at: 'code' put: SbomCodeEvidence;
		  at: 'recorder' put: SbomNoteEvidence;
		  at: 'download' put: SbomDownloadEvidence;
		  at: 'clone' put: SbomCheckoutEvidence;
		  yourself
]

{ #category : 'private' }
SbomTruthCheck >> write: addresses to: aFileName [
	"One line for each repository: its key, its address for git, and what was asked for"

	| lines |
	lines := addresses
		         collect: [ :each |
				         | origin |
				         origin := SbomOrigin fromAddress: each.
				         '|' join: {
						         origin key.
						         (origin repositoryUrl ifNil: [ origin location asString ]).
						         (origin reference ifNil: [ '' ]).
						         origin directory } ]
		         as: Set.
	folder / aFileName writeStreamDo: [ :stream |
			lines asArray sorted do: [ :each |
					stream
						nextPutAll: each;
						lf ] ]
]
