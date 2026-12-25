"
I look into the clone that a project was loaded from, when it is on this computer. The log that git keeps of the clone says which commit it was at when the load took place. I trust it only when that commit holds the code of the image, because files that nobody committed could have been loaded.

When the log says nothing of that time, I compare the code with the commits of the clone, as `SbomCodeEvidence` does with those of a server.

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

	| id commit |
	id := aProject loadedAt ifNotNil: [ :time | aClone commitAt: time ].
	id ifNil: [ ^ self factWithoutLogFor: aProject in: aClone history: aHistory ].
	commit := aHistory commitNamed: id.
	^ (commit isNotNil and: [ self hasCodeOf: aProject in: [ :name | aHistory codeOf: name in: aClone directory at: commit ] ])
		  ifTrue: [ SbomFact compute: id from: 'The clone was at this commit during the load, and the commit has the code of the image' ]
		  ifFalse: [
				  SbomFact unknownBecause:
					  'The commit of the clone during the load does not have the code of the image: files that nobody committed were loaded' ]
]

{ #category : 'private' }
SbomCheckoutEvidence >> factWithoutLogFor: aProject in: aClone history: aHistory [
	"The clone was made again since the load, or its log does not go back so far. When it moved too, the commit of the load can be gone from it."

	| fact |
	fact := self
		        oneOf: (self commitsOf: aHistory withCodeOf: aProject in: aClone directory)
		        loadedAt: aProject loadedAt
		        from: 'It is the only commit of the clone with the code of the image, and the clone is still at it'.
	^ (fact isUnknown or: [ self isAt: fact value in: aHistory ])
		  ifTrue: [ fact ]
		  ifFalse: [
				  SbomFact unknownBecause:
					  'The clone is at another commit than the only one with the code of the image, and its log does not say where it was' ]
]

{ #category : 'testing' }
SbomCheckoutEvidence >> isAt: aCommitId in: aHistory [

	^ (aHistory commitNamed: 'HEAD') ifNil: [ false ] ifNotNil: [ :now | now id = aCommitId ]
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
