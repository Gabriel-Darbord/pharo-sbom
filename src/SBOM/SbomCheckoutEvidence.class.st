"
I look into the clone that a project was loaded from, when it is on this computer. The log that git keeps of the clone says which commit it was at when the load took place. I trust it only when that commit holds the code of the image, because files that nobody committed could have been loaded.

I never write in the clone, and no bill holds its folder.
"
Class {
	#name : 'SbomCheckoutEvidence',
	#superclass : 'SbomCommitEvidence',
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'private' }
SbomCheckoutEvidence >> cloneOf: aProject [

	| origin |
	origin := aProject origin.
	(origin isNil or: [ origin isDisk not ]) ifTrue: [ ^ nil ].
	^ [ SbomClone around: origin location asFileReference ]
		  on: Error
		  do: [ nil ]
]

{ #category : 'accessing' }
SbomCheckoutEvidence >> factFor: aProject [

	| clone history |
	clone := self cloneOf: aProject.
	clone ifNil: [ ^ SbomFact unknownBecause: 'The project was not loaded from a clone that is still on this computer' ].
	history := [ clone history ]
		           on: Error
		           do: [ ^ SbomFact unknownBecause: 'The clone that the project was loaded from cannot be read' ].
	^ [ self factFor: aProject in: clone history: history ] ensure: [ history release ]
]

{ #category : 'private' }
SbomCheckoutEvidence >> factFor: aProject in: aClone history: aHistory [

	| commit same |
	commit := (aProject loadedAt ifNotNil: [ :time | aClone commitAt: time ]) ifNotNil: [ :id | aHistory commitNamed: id ].
	(commit isNotNil and: [ self hasCodeOf: aProject in: [ :name | aHistory codeOf: name in: aClone directory at: commit ] ])
		ifTrue: [
		^ SbomFact compute: commit id from: 'The clone was at this commit during the load, and the commit has the code of the image' ].
	same := self commits: (self commitsOf: aHistory withCodeOf: aProject in: aClone directory) before: aProject loadedAt.
	same size = 1 ifTrue: [ ^ SbomFact compute: same first id from: 'It is the only commit of the clone with the code of the image' ].
	^ SbomFact unknownBecause: (same
			   ifEmpty: [ 'No commit of the clone has the code of the image: files that nobody committed were loaded' ]
			   ifNotEmpty: [ 'Several commits of the clone have the code of the image: ' , (self list: same) ])
]

{ #category : 'testing' }
SbomCheckoutEvidence >> isFor: aProject [

	^ aProject provenance isKnown and: [ aProject origin isDisk ]
]

{ #category : 'accessing' }
SbomCheckoutEvidence >> provenanceOf: aProject [
	"The repository behind the clone, or nil"

	^ ((self cloneOf: aProject) ifNotNil: [ :clone | clone origin ]) ifNotNil: [ :origin |
		  SbomFact compute: origin from: 'The folder of the load is a clone of this repository' ]
]
