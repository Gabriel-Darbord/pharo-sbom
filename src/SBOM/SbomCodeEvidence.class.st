"
I compare the code of the image with every commit of the repository.

I know the commit when only one has the code, when it is older than the load, and when what was asked for shows that no commit was lost: a branch still has the commit in its history, or a tag names it now. A tag that names another commit was made again since the load. The commit that it named then can have left the server, and I can have found only its neighbour with the same code.

Otherwise I do not choose, and I name the commits that are possible. Several commits often have the same code, because some change only a page of documentation. The tag that was asked for does not decide between them, not even a full version such as `v1.2.3`: people make tags again, and nothing says what a tag named at the time of the load.

```smalltalk
(SbomCodeEvidence image: SbomImage new network: SbomNetwork allowed) factFor: aProject
```
"
Class {
	#name : 'SbomCodeEvidence',
	#superclass : 'SbomCommitEvidence',
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'private' }
SbomCodeEvidence >> doubtOn: aCommitId of: aProject in: aHistory [
	"Why another commit can have been loaded, one that is gone now, or nil. A branch grows, so it keeps the commit of the load in its history. A tag does not grow: when it names another commit now, somebody made it again, and nothing keeps the commit that it named before."

	| references |
	references := aProject references ifEmpty: [ { nil } ].
	references do: [ :each |
			| now |
			now := network commitOf: (aProject origin copy reference: each).
			(now isKnown and: [ aHistory does: now value leadTo: aCommitId ]) ifFalse: [
				^ 'The tag or branch that was asked for does not lead to it, so the commit of the load can be gone' ].
			(now value ~= aCommitId and: [ self isTag: each of: aProject ]) ifTrue: [
					^ '{1} names {2} now, so somebody made the tag again since the load, and the commit that it named then can be gone' format:
						  {
							  each.
							  (now value first: 10) } ] ].
	^ nil
]

{ #category : 'accessing' }
SbomCodeEvidence >> factFor: aProject [

	| history same fact |
	(self isFor: aProject) ifFalse: [ ^ SbomFact unknownBecause: 'No repository is known to compare the code with' ].
	history := (network historyOf: aProject origin) ifNil: [ ^ SbomFact unknownBecause: self silence ].
	same := self commitsOf: history withCodeOf: aProject in: aProject origin directory.
	fact := self
		        oneOf: same
		        loadedAt: aProject loadedAt
		        from:
		        'Of the commits that the repository has now, only this one has the code of the image, and what was asked for still leads to it'.
	fact isUnknown ifTrue: [ ^ SbomFact unknownBecause: fact explanation , (self placeOfReferenceOf: aProject among: same) ].
	^ (self doubtOn: fact value of: aProject in: history) ifNil: [ fact ] ifNotNil: [ :doubt |
			  SbomFact unknownBecause: ('One commit has the code of the image: {1}. {2}' format: {
						   (fact value first: 10).
						   doubt }) ]
]

{ #category : 'testing' }
SbomCodeEvidence >> isFor: aProject [

	^ self isInRepository: aProject
]

{ #category : 'testing' }
SbomCodeEvidence >> isTag: aStringOrNil of: aProject [

	^ aStringOrNil isNotNil and: [ (network referencesOf: aProject origin) hasTagNamed: aStringOrNil ]
]

{ #category : 'private' }
SbomCodeEvidence >> placeOfReferenceOf: aProject among: aCollection [
	"One sentence more for the reader, when the tag that was asked for names one of the commits now. It is a good guess, and no more."

	| reference now |
	reference := aProject referenceAsked ifNil: [ ^ '' ].
	now := (network referencesOf: aProject origin) commitNamed: reference.
	^ (aCollection anySatisfy: [ :each | each id = now ])
		  ifTrue: [
				  '. {1} names {2} now, and nothing says what it named during the load' format: {
						  reference.
						  (now first: 10) } ]
		  ifFalse: [ '' ]
]
