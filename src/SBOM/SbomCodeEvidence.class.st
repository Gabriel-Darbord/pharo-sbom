"
I compare the code of the image with every commit of the repository.

I know the commit when only one has the code, when it is older than the load, and when the tag or the branch that was asked for still leads to it. A tag that is gone, or that is now in another history, says that commits left the server, and the one of the load can be among them.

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

{ #category : 'testing' }
SbomCodeEvidence >> does: aProject stillLeadTo: aCommitId in: aHistory [
	"Whether the tag or the branch of the load, or the main branch when none was asked for, has the commit in its history now. When it is gone or was made again, other commits can be gone with it."

	| references |
	references := aProject references ifEmpty: [ { nil } ].
	^ references allSatisfy: [ :each |
			  | now |
			  now := network commitOf: (aProject origin copy reference: each).
			  now isKnown and: [ aHistory does: now value leadTo: aCommitId ] ]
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
	^ (self does: aProject stillLeadTo: fact value in: history)
		  ifTrue: [ fact ]
		  ifFalse: [
				  SbomFact unknownBecause: 'One commit has the code of the image: ' , (fact value first: 10)
					  , '. The tag or branch that was asked for does not lead to it, so the commit of the load can be gone' ]
]

{ #category : 'testing' }
SbomCodeEvidence >> isFor: aProject [

	^ self isInRepository: aProject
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
