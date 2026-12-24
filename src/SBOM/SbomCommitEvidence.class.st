"
I am one way to find the commit a project was loaded from, when the image did not keep it. My subclasses answer `factFor:` with the commit, or with the reason why they do not know it.

- `SbomAddressEvidence`: the address itself names the commit.
- `SbomNoteEvidence`: `SbomLoadRecorder` wrote the commit down right after the load.
- `SbomDownloadEvidence`: Metacello left its download on disk, in a folder named after the commit.
- `SbomCheckoutEvidence`: the project was loaded from a clone on this computer.
- `SbomCodeEvidence`: one commit of the repository holds the code of the image.
- `SbomServerEvidence`: the commit that the tag or the branch names now. It is a guess when the tag moved after the load, so no bill uses it alone.

```smalltalk
(SbomCodeEvidence image: SbomImage new network: SbomNetwork allowed) factFor: aProject
```
"
Class {
	#name : 'SbomCommitEvidence',
	#superclass : 'Object',
	#instVars : [
		'image',
		'network'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'instance creation' }
SbomCommitEvidence class >> image: anImage network: aNetwork [

	^ self new setImage: anImage network: aNetwork
]

{ #category : 'private' }
SbomCommitEvidence >> commits: aCollection before: aDateAndTime [
	"Without the commits made after the load. The clocks of two computers can differ, so one day more is left."

	aDateAndTime ifNil: [ ^ aCollection ].
	^ aCollection reject: [ :each | each time > (aDateAndTime + 1 day) ]
]

{ #category : 'private' }
SbomCommitEvidence >> commitsOf: aHistory withCodeOf: aProject in: aPath [
	"Many commits change nothing in the folder of the code, so I compare each content of the folder once"

	| known |
	known := Dictionary new.
	^ aHistory commits select: [ :commit |
			  known
				  at: (aHistory nameOfFolder: aPath at: commit)
				  ifAbsentPut: [ self hasCodeOf: aProject in: [ :name | aHistory codeOf: name in: aPath at: commit ] ] ]
]

{ #category : 'accessing' }
SbomCommitEvidence >> factFor: aProject [
	"The commit aProject was loaded from, or the reason why I do not know it"

	^ self subclassResponsibility
]

{ #category : 'testing' }
SbomCommitEvidence >> hasCodeOf: aProject in: aBlock [
	"Whether aBlock answers, for the name of each package, the code the image has. A package changed after the load says nothing, and neither does a project that has no other."

	| packages |
	packages := aProject packages reject: [ :each | each isChanged ].
	^ packages isNotEmpty and: [ packages allSatisfy: [ :each | image has: (aBlock value: each name) in: each ] ]
]

{ #category : 'testing' }
SbomCommitEvidence >> isFor: aProject [
	"Whether it makes sense to ask me about aProject. When it does not, my answer is no reason worth reading."

	^ self subclassResponsibility
]

{ #category : 'testing' }
SbomCommitEvidence >> isInRepository: aProject [

	^ aProject provenance isKnown and: [ aProject origin isGit ]
]

{ #category : 'private' }
SbomCommitEvidence >> list: aCollection [
	"The first commits of aCollection, for a reader"

	| names |
	names := (aCollection first: (5 min: aCollection size)) collect: [ :each | each id first: 10 ].
	^ String streamContents: [ :stream |
			  names do: [ :each | stream nextPutAll: each ] separatedBy: [ stream nextPutAll: ', ' ].
			  aCollection size > names size ifTrue: [
					  stream
						  nextPutAll: ' and ';
						  print: aCollection size - names size;
						  nextPutAll: ' more' ] ]
]

{ #category : 'initialization' }
SbomCommitEvidence >> setImage: anImage network: aNetwork [

	image := anImage.
	network := aNetwork
]

{ #category : 'private' }
SbomCommitEvidence >> silence [
	"Why the server told nothing"

	^ network isAllowed
		  ifTrue: [ 'The server did not show the repository to somebody it does not know' ]
		  ifFalse: [ 'Nobody allowed the network, so the server was not asked' ]
]
