"
I test the reading of what a git server says of its tags and branches.
"
Class {
	#name : 'SbomReferencesTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Commits',
	#package : 'SBOM-Tests',
	#tag : 'Commits'
}

{ #category : 'running' }
SbomReferencesTest >> id: aDigit [

	^ String new: 40 withAll: aDigit
]

{ #category : 'running' }
SbomReferencesTest >> packetsFrom: aCollection [

	^ String streamContents: [ :stream |
			  aCollection do: [ :each |
					  stream
						  nextPutAll: ((each size + 5 printStringBase: 16) padLeftTo: 4 with: $0);
						  nextPutAll: each;
						  lf ].
			  stream nextPutAll: '0000' ]
]

{ #category : 'running' }
SbomReferencesTest >> references [
	"v1.0.0 is a tag with a message, v2.0.0 has none, and `both` names a tag and a branch"

	^ SbomReferences fromPackets: '001e# service=git-upload-pack' , String lf , '0000' , (self packetsFrom: {
				   ((self id: $a) , ' HEAD' , (String with: Character null) , 'multi_ack symref=HEAD:refs/heads/main').
				   ((self id: $a) , ' refs/heads/main').
				   ((self id: $b) , ' refs/heads/both').
				   ((self id: $c) , ' refs/tags/both').
				   ((self id: $d) , ' refs/tags/v1.0.0').
				   ((self id: $a) , ' refs/tags/v1.0.0^{}').
				   ((self id: $a) , ' refs/tags/v2.0.0') })
]

{ #category : 'tests' }
SbomReferencesTest >> testCommitNamed [

	self assert: (self references commitNamed: 'main') equals: (self id: $a).
	self assert: (self references commitNamed: 'v1.0.0') equals: (self id: $a).
	self assert: (self references commitNamed: 'v3') isNil
]

{ #category : 'tests' }
SbomReferencesTest >> testCommitsStartingWith [
	"An archive of a tag with a message has the name of the tag object"

	self assert: (self references commitsStartingWith: 'ddddddd') asArray equals: { (self id: $a) }.
	self assert: (self references commitsStartingWith: 'bbbbbbb') asArray equals: { (self id: $b) }.
	self assertEmpty: (self references commitsStartingWith: 'eeeeeee')
]

{ #category : 'tests' }
SbomReferencesTest >> testHeadBranch [

	self assert: self references headBranch equals: 'main'
]

{ #category : 'tests' }
SbomReferencesTest >> testTagAndBranchThatDisagree [

	self assert: (self references commitNamed: 'both') isNil
]

{ #category : 'tests' }
SbomReferencesTest >> testTagsOf [

	self assertCollection: (self references tagsOf: (self id: $a)) hasSameElements: #( 'v1.0.0' 'v2.0.0' )
]
