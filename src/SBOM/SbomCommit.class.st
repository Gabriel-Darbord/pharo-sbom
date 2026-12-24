"
I am a commit of a history: its name of 40 digits, the time somebody made it, and the tree git keeps for its content.
"
Class {
	#name : 'SbomCommit',
	#superclass : 'Object',
	#instVars : [
		'id',
		'time',
		'tree'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'instance creation' }
SbomCommit class >> id: aString time: aDateAndTime tree: aGitTree [

	^ self new setId: aString time: aDateAndTime tree: aGitTree
]

{ #category : 'testing' }
SbomCommit class >> isCommitId: aString [

	^ aString size = 40 and: [ aString allSatisfy: [ :each | '0123456789abcdef' includes: each ] ]
]

{ #category : 'accessing' }
SbomCommit >> id [

	^ id
]

{ #category : 'printing' }
SbomCommit >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: id;
		nextPut: $)
]

{ #category : 'initialization' }
SbomCommit >> setId: aString time: aDateAndTime tree: aGitTree [

	id := aString.
	time := aDateAndTime.
	tree := aGitTree
]

{ #category : 'accessing' }
SbomCommit >> time [

	^ time
]

{ #category : 'accessing' }
SbomCommit >> tree [

	^ tree
]
