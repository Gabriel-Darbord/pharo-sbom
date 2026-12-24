"
I find the files and the tags of a project at its commit, near first and far last: in a clone on this computer, in the download that Metacello left, then on the server, when the network is allowed.

```smalltalk
sources := SbomSources image: SbomImage new network: SbomNetwork forbidden.
(sources filesOf: project) licenceFiles.
sources tagsOf: project.
sources release
```

I only read a clone. A download counts only when the end of its name is the start of the commit.
"
Class {
	#name : 'SbomSources',
	#superclass : 'Object',
	#instVars : [
		'clones',
		'image',
		'network',
		'histories'
	],
	#category : 'SBOM-Details',
	#package : 'SBOM',
	#tag : 'Details'
}

{ #category : 'instance creation' }
SbomSources class >> clones: aCollection network: aNetwork [
	"For a project in a folder, without an image"

	^ self new setClones: aCollection image: nil network: aNetwork
]

{ #category : 'instance creation' }
SbomSources class >> image: anImage network: aNetwork [

	^ self new setClones: anImage clones image: anImage network: aNetwork
]

{ #category : 'private' }
SbomSources >> downloadOf: aProject [

	image ifNil: [ ^ nil ].
	^ (image downloadsOf: aProject origin)
		  detect: [ :each |
				  | digits |
				  digits := (each basename splitOn: $-) last.
				  digits size >= 7 and: [ aProject commit value beginsWith: digits ] ]
		  ifFound: [ :folder | SbomProjectFiles in: folder directory: aProject origin directory ]
		  ifNone: [ nil ]
]

{ #category : 'private' }
SbomSources >> filesIn: aHistoryOrNil of: aProject [

	aHistoryOrNil ifNil: [ ^ nil ].
	^ (aHistoryOrNil commitNamed: aProject commit value) ifNotNil: [ :commit |
		  aHistoryOrNil filesAt: commit directory: aProject origin directory ]
]

{ #category : 'accessing' }
SbomSources >> filesOf: aProject [
	"The files at the root of the project, and its baselines, or nil"

	(aProject commit isUnknown or: [ aProject origin isNil or: [ aProject origin isGit not ] ]) ifTrue: [ ^ nil ].
	^ (self filesIn: (self historyNear: aProject) of: aProject) ifNil: [
		  (self downloadOf: aProject) ifNil: [ self filesIn: (network historyOf: aProject origin) of: aProject ] ]
]

{ #category : 'private' }
SbomSources >> historyNear: aProject [
	"The history of a clone on this computer that holds the commit, or nil"

	clones select: [ :each | each origin isNotNil and: [ aProject isAt: each origin ] ] thenDo: [ :each |
			| history |
			history := self historyOf: each.
			(history isNotNil and: [ (history commitNamed: aProject commit value) isNotNil ]) ifTrue: [ ^ history ] ].
	^ nil
]

{ #category : 'private' }
SbomSources >> historyOf: aClone [

	^ histories at: aClone root ifAbsentPut: [
			  [ aClone history ]
				  on: Error
				  do: [ nil ] ]
]

{ #category : 'releasing' }
SbomSources >> release [

	histories do: [ :each | each ifNotNil: [ each release ] ].
	histories := Dictionary new
]

{ #category : 'initialization' }
SbomSources >> setClones: aCollection image: anImageOrNil network: aNetwork [

	clones := aCollection.
	image := anImageOrNil.
	network := aNetwork.
	histories := Dictionary new
]

{ #category : 'accessing' }
SbomSources >> tagsOf: aProject [
	"The names of the tags that point to the commit, or nil when neither a server nor a clone says it"

	aProject commit isUnknown ifTrue: [ ^ nil ].
	(network referencesOf: aProject origin) ifNotNil: [ :references | ^ references tagsOf: aProject commit value ].
	^ (self historyNear: aProject) ifNotNil: [ :history | history tagsAt: aProject commit value ]
]
