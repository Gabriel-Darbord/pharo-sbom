"
I read the archives that Metacello downloaded and left next to the image, such as `github-cache/owner/project/v1.0.0/owner-project-0123456/`. The name of the folder ends with the first digits of a commit, or of the tag object when the tag has a message.

I trust a folder only when its code is the code of the image. The whole commit then comes from the server, so without the network I know its first digits only, and I say so.
"
Class {
	#name : 'SbomDownloadEvidence',
	#superclass : 'SbomCommitEvidence',
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'private' }
SbomDownloadEvidence >> commitStartingWith: aString of: aProject [

	| origin found |
	aString size = 40 ifTrue: [ ^ SbomFact read: aString from: 'The download that Metacello left has the name of the commit' ].
	origin := aProject origin.
	found := (network referencesOf: origin) ifNil: [ #(  ) ] ifNotNil: [ :references | references commitsStartingWith: aString ].
	found size = 1 ifTrue: [ ^ self factFrom: found anyOne ].
	^ ((network historyOf: origin) ifNotNil: [ :history | history commitNamed: aString ])
		  ifNil: [ SbomFact unknownBecause: 'The download that Metacello left names only the first digits: ' , aString ]
		  ifNotNil: [ :commit | self factFrom: commit id ]
]

{ #category : 'private' }
SbomDownloadEvidence >> digitsIn: aFolderName [
	"The digits after the last dash, or nil when they are not the start of a commit"

	| digits |
	digits := (aFolderName splitOn: $-) last.
	^ (digits size >= 7 and: [ digits allSatisfy: [ :each | '0123456789abcdef' includes: each ] ]) ifTrue: [ digits ]
]

{ #category : 'accessing' }
SbomDownloadEvidence >> factFor: aProject [

	| folders digits |
	(self isFor: aProject) ifFalse: [ ^ SbomFact unknownBecause: 'Metacello left no download' ].
	folders := (image downloadsOf: aProject origin) select: [ :each | self isDownload: each of: aProject ].
	digits := folders collect: [ :each | self digitsIn: each basename ] as: Set.
	digits size = 1 ifFalse: [
		^ SbomFact unknownBecause: 'Metacello left downloads, but not one that alone has the code of the image' ].
	^ self commitStartingWith: digits anyOne of: aProject
]

{ #category : 'private' }
SbomDownloadEvidence >> factFrom: aCommit [

	^ SbomFact
		  compute: aCommit
		  from: 'The download that Metacello left has the first digits of this commit, and the code of the image'
]

{ #category : 'testing' }
SbomDownloadEvidence >> isDownload: aFolder of: aProject [

	| directory files |
	(self digitsIn: aFolder basename) ifNil: [ ^ false ].
	directory := aProject origin directory.
	files := SbomPackageFiles in: (directory isEmpty
			          ifTrue: [ aFolder ]
			          ifFalse: [ aFolder resolveString: directory ]).
	^ self hasCodeOf: aProject in: [ :name | files codeOf: name ]
]

{ #category : 'testing' }
SbomDownloadEvidence >> isFor: aProject [

	^ (self isInRepository: aProject) and: [ (image downloadsOf: aProject origin) isNotEmpty ]
]
