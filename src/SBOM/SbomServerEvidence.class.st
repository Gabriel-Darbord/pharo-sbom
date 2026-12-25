"
I ask the server which commit the tag or the branch names now. This is the commit of the load only when the tag did not move since, and nobody can know that from the answer. I serve right after a load, and to measure how often such a guess is wrong.
"
Class {
	#name : 'SbomServerEvidence',
	#superclass : 'SbomCommitEvidence',
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'accessing' }
SbomServerEvidence >> confirmedFactFor: aProject [
	"The same, when the commit also has the code of the image"

	^ (self factFor: aProject) ifKnown: [ :id |
			  | history commit |
			  history := network historyOf: aProject origin.
			  commit := history ifNotNil: [ history commitNamed: id ].
			  (commit isNotNil and: [
				   self hasCodeOf: aProject in: [ :name | history codeOf: name in: aProject origin directory at: commit ] ])
				  ifTrue: [
				  SbomFact compute: id from: 'The server named this commit right after the load, and the commit has the code of the image' ]
				  ifFalse: [ SbomFact unknownBecause: 'The commit that the server names has other code than the image' ] ]
]

{ #category : 'accessing' }
SbomServerEvidence >> factFor: aProject [

	| references name |
	(self isFor: aProject) ifFalse: [
		^ SbomFact unknownBecause: 'No server is known for the project, or it was asked for with several tags or branches' ].
	references := (network referencesOf: aProject origin) ifNil: [ ^ SbomFact unknownBecause: self silence ].
	name := aProject referenceAsked ifNil: [ references headBranch ].
	^ (name ifNotNil: [ references commitNamed: name ])
		  ifNil: [ SbomFact unknownBecause: 'The server has no single tag or branch of the name that was asked for' ]
		  ifNotNil: [ :commit | SbomFact compute: commit from: 'The server says that ' , name , ' names this commit now' ]
]

{ #category : 'testing' }
SbomServerEvidence >> isFor: aProject [

	^ (self isInRepository: aProject) and: [ aProject references size <= 1 ]
]
