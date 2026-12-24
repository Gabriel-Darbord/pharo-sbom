"
I read the running image for the scanner: its packages, what Metacello and Iceberg registered, its version, its virtual machine. I only read. Asking me anything leaves the image as it was.

```smalltalk
SbomImage new pharoCommit.
SbomImage new packages select: [ :each | each isChanged ]
```

The tests replace me with an image they describe.
"
Class {
	#name : 'SbomImage',
	#superclass : 'Object',
	#instVars : [
		'packages',
		'codes'
	],
	#category : 'SBOM-Image',
	#package : 'SBOM',
	#tag : 'Image'
}

{ #category : 'accessing' }
SbomImage >> baselineNamed: aString [
	"What the loaded baseline of that name declares, or nil"

	| baselineClass |
	baselineClass := self class environment at: ('BaselineOf' , aString) asSymbol ifAbsent: [ ^ nil ].
	^ SbomBaselineReader readClass: baselineClass
]

{ #category : 'accessing' }
SbomImage >> baselineNames [

	^ BaselineOf allSubclasses collect: [ :each | each name asString withoutPrefix: 'BaselineOf' ] as: Set
]

{ #category : 'accessing' }
SbomImage >> classNameFor: aName [
	"The name of the class behind aName, which can be an old name of it, or nil"

	^ self class environment at: aName ifPresent: [ :found | found isClassOrTrait ifTrue: [ found name ] ] ifAbsent: [ nil ]
]

{ #category : 'accessing' }
SbomImage >> clones [
	"The clones on this computer that the image was loaded from: those of Iceberg, and the folders that Metacello was given"

	| folders |
	folders := self repositoryFolders asOrderedCollection.
	self packages do: [ :package |
		package origins select: [ :each | each isDisk ] thenDo: [ :each | folders add: each location asFileReference ] ].
	^ (folders asSet
		   collect: [ :each |
				   [ SbomClone around: each ]
					   on: Error
					   do: [ nil ] ]
		   as: OrderedCollection) reject: [ :each | each isNil ]
]

{ #category : 'accessing' }
SbomImage >> codeOf: aPackage [
	"I read a package once: I serve for one bill, which takes a few moments"

	^ codes at: aPackage name ifAbsentPut: [ SbomCode ofLoadedPackage: aPackage name ]
]

{ #category : 'accessing' }
SbomImage >> directory [
	"The folder of the image file"

	^ FileLocator imageDirectory asFileReference
]

{ #category : 'private' }
SbomImage >> downloadFolders [
	"Where the repositories of GitHub, GitLab and Bitbucket keep their archives. Asking them would create the folders, so I read the variable of GitHub, which some tools for CI set, and I know the names of the others."

	| chosen folders |
	chosen := (MCGitHubRepository classVariableNamed: #CacheDirectory) value.
	folders := #( 'github-cache' 'gitlab-cache' 'bitbucket-cache' ) collect: [ :each | self directory / each ] as: OrderedCollection.
	chosen ifNotNil: [ folders add: chosen asFileReference ].
	^ (folders collect: [ :each | each asAbsolute ] as: Set) asArray
]

{ #category : 'accessing' }
SbomImage >> downloadsOf: anOrigin [
	"The folders of the archives of that repository that Metacello left on disk, for every version"

	| project |
	project := self downloadFolders collect: [ :each | each resolveString: anOrigin path ] thenSelect: [ :each | each isDirectory ].
	^ project flatCollect: [ :each | each directories flatCollect: [ :version | version directories ] ]
]

{ #category : 'testing' }
SbomImage >> has: aCode in: aPackage [
	"Whether a load of aCode, or nil, leaves the code that aPackage has here"

	| code |
	aCode ifNil: [ ^ false ].
	code := self codeOf: aPackage.
	^ aCode = code or: [ (aCode asLoadedWith: [ :name | self classNameFor: name ]) = code ]
]

{ #category : 'accessing' }
SbomImage >> icebergCommits [
	"The commit Iceberg registered for each repository, by the name of the repository. Two repositories of one name at different commits have none."

	| commits clashes |
	commits := Dictionary new.
	clashes := Set new.
	IceRepository registry do: [ :each |
			(self registeredCommitOf: each) ifNotNil: [ :commit |
				(commits at: each name asString ifAbsentPut: [ commit ]) = commit ifFalse: [ clashes add: each name asString ] ] ].
	clashes do: [ :each | commits removeKey: each ].
	^ commits
]

{ #category : 'initialization' }
SbomImage >> initialize [

	super initialize.
	codes := Dictionary new
]

{ #category : 'accessing' }
SbomImage >> licenceText [

	^ Smalltalk licenseString
]

{ #category : 'accessing' }
SbomImage >> machineDirectory [

	^ Smalltalk vm directory asFileReference
]

{ #category : 'accessing' }
SbomImage >> machineVersion [
	"What the virtual machine says of itself, such as `v12.0.6-beta+0.bebdbaca8 - Commit: bebdbaca8 - Date: ...`"

	^ Smalltalk vm interpreterSourceVersion asString
]

{ #category : 'accessing' }
SbomImage >> packages [
	"The packages Monticello knows, by name. The registry is read as it is, because asking a package for its working copy could create one."

	^ packages ifNil: [
		  packages := (MCWorkingCopy registry values asArray collect: [ :each | SbomPackage fromWorkingCopy: each ]) sorted:
			              #name ascending ]
]

{ #category : 'accessing' }
SbomImage >> pharoCommit [

	^ SystemVersion current commitHash
]

{ #category : 'accessing' }
SbomImage >> pharoVersion [
	"Such as `14.0.0+build.830`: the digits, and the build that tells two images of the same version apart"

	^ String streamContents: [ :stream |
			  | version |
			  version := SystemVersion current.
			  stream
				  print: version major;
				  nextPut: $.;
				  print: version minor;
				  nextPut: $.;
				  print: version patch.
			  version build ifNotNil: [ :build |
					  stream
						  nextPutAll: '+build.';
						  nextPutAll: build asString ] ]
]

{ #category : 'private' }
SbomImage >> registeredCommitOf: aRepository [

	^ [ aRepository workingCopy referenceCommit id asString ]
		  on: Error
		  do: [ nil ]
]

{ #category : 'accessing' }
SbomImage >> registrations [
	"The projects Metacello loaded, each as an entry with its baseline, its address and what was asked of it"

	^ (MetacelloProjectRegistration registry registrations asArray collect: [ :each |
			   (SbomBaselineEntry new setKind: #project name: each projectName asString)
				   baselineName: (each projectSpec className asString withoutPrefix: 'BaselineOf');
				   address: (each repositoryDescriptions ifEmpty: [ '' ] ifNotEmpty: [ :addresses | addresses first ]);
				   loads: (each projectSpec loads ifNotNil: [ :loads | loads asArray collect: [ :load | load asString ] ]);
				   yourself ]) sorted: #name ascending
]

{ #category : 'private' }
SbomImage >> repositoryFolders [
	"Iceberg can know a repository without its files"

	^ IceRepository registry asArray
		  collect: [ :each |
				  [ each location asFileReference ]
					  on: Error
					  do: [ nil ] ]
		  thenReject: [ :each | each isNil ]
]
