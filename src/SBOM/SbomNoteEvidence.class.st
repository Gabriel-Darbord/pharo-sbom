"
I read the notes of `SbomLoadRecorder`. A note is about one load of a package, so I use it only while the package still has the time of that load.
"
Class {
	#name : 'SbomNoteEvidence',
	#superclass : 'SbomCommitEvidence',
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'accessing' }
SbomNoteEvidence >> factFor: aProject [

	| commits |
	commits := aProject packages collect: [ :each | SbomLoadRecorder commitOf: each ] as: Set.
	^ (commits size = 1 and: [ commits anyOne isNotNil ])
		  ifTrue: [ SbomFact read: commits anyOne from: 'The recorder wrote the commit down during the load' ]
		  ifFalse: [ SbomFact unknownBecause: 'The recorder wrote down no single commit for the project' ]
]

{ #category : 'testing' }
SbomNoteEvidence >> isFor: aProject [

	^ aProject packages isNotEmpty and: [ aProject packages allSatisfy: [ :each | (SbomLoadRecorder commitOf: each) isNotNil ] ]
]
