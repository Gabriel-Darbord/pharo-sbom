"
I am a network that knows only what a test tells it, and that writes down what it was asked.
"
Class {
	#name : 'SbomFakeNetwork',
	#superclass : 'SbomNetwork',
	#instVars : [
		'answers'
	],
	#category : 'SBOM-Tests-Support',
	#package : 'SBOM-Tests',
	#tag : 'Support'
}

{ #category : 'private' }
SbomFakeNetwork >> askReferencesOf: anOrigin [

	^ nil
]

{ #category : 'adding' }
SbomFakeNetwork >> at: aUrl answer: aString [

	answers at: aUrl put: aString utf8Encoded
]

{ #category : 'adding' }
SbomFakeNetwork >> at: anAddress references: pairs history: aHistory [
	"What the server of anAddress says: full names of tags and branches, each with its commit"

	| lines key |
	key := (SbomOrigin fromAddress: anAddress) key.
	lines := String streamContents: [ :stream |
			         pairs do: [ :each |
					         | line |
					         line := each value , ' ' , each key , String lf.
					         stream
						         nextPutAll: ((line size + 4 printStringBase: 16) padLeftTo: 4 with: $0);
						         nextPutAll: line ] ].
	references at: key put: (SbomReferences fromPackets: lines).
	histories at: key put: aHistory
]

{ #category : 'accessing' }
SbomFakeNetwork >> get: aUrl [

	^ answers at: aUrl ifAbsent: [ nil ]
]

{ #category : 'initialization' }
SbomFakeNetwork >> initialize [

	super initialize.
	answers := Dictionary new.
	isAllowed := true
]
