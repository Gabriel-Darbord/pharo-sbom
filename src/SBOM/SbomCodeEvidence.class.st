"
I compare the code of the image with every commit of the repository.

- One commit has the code: this is it.
- Several commits have it, because some commits change only a page of documentation: when the address asked for a full version such as `v1.2.3`, and the server says that this tag names one of them, I take that one.
- Otherwise I do not choose, and I name the commits that are possible.

A tag that moves, such as `v1.x.x`, and a branch do not decide between several commits: nothing says where they were at the time of the load.
"
Class {
	#name : 'SbomCodeEvidence',
	#superclass : 'SbomCommitEvidence',
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'private' }
SbomCodeEvidence >> chooseIn: aCollection for: aProject [

	| reference commit |
	reference := aProject referenceAsked.
	(reference isNotNil and: [ self isFullVersion: reference ]) ifTrue: [
			commit := (network referencesOf: aProject origin) commitNamed: reference.
			(aCollection anySatisfy: [ :each | each id = commit ]) ifTrue: [
				^ SbomFact compute: commit from: 'The tag ' , reference , ' names this commit, and the commit has the code of the image' ] ].
	^ SbomFact unknownBecause: 'Several commits have the code of the image: ' , (self list: aCollection)
]

{ #category : 'accessing' }
SbomCodeEvidence >> factFor: aProject [

	| history same |
	(self isFor: aProject) ifFalse: [ ^ SbomFact unknownBecause: 'No repository is known to compare the code with' ].
	history := (network historyOf: aProject origin) ifNil: [ ^ SbomFact unknownBecause: self silence ].
	same := self commitsOf: history withCodeOf: aProject in: aProject origin directory.
	same ifEmpty: [ ^ SbomFact unknownBecause: 'No commit of a branch or a tag has the code of the image' ].
	same := self commits: same before: aProject loadedAt.
	same size = 1 ifTrue: [
		^ SbomFact compute: same first id from: 'It is the only commit of the repository with the code of the image' ].
	^ self chooseIn: same for: aProject
]

{ #category : 'testing' }
SbomCodeEvidence >> isFor: aProject [

	^ self isInRepository: aProject
]

{ #category : 'testing' }
SbomCodeEvidence >> isFullVersion: aString [
	"Whether people expect the tag never to move: at least three numbers, and no `x` among them"

	| parts |
	parts := (aString withoutPrefix: 'v') splitOn: $..
	^ parts size >= 3 and: [ (parts first: 3) allSatisfy: [ :each | each isNotEmpty and: [ each first isDigit ] ] ]
]
