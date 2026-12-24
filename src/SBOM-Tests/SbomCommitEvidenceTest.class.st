"
I test each way to find a commit, and the order in which SbomCommitFinder asks them, against a git repository that I make.

Its second commit changes a method, and the third only a page of documentation: so the code alone tells the first from the second, and not the second from the third.
"
Class {
	#name : 'SbomCommitEvidenceTest',
	#superclass : 'TestCase',
	#instVars : [
		'planted',
		'image',
		'network',
		'history',
		'first',
		'second',
		'third',
		'address'
	],
	#category : 'SBOM-Tests-Commits',
	#package : 'SBOM-Tests',
	#tag : 'Commits'
}

{ #category : 'running' }
SbomCommitEvidenceTest >> ask: aClass for: aProject [

	^ (aClass image: image network: network) factFor: aProject
]

{ #category : 'running' }
SbomCommitEvidenceTest >> filesAnswering: aNumber [

	^ {
		  ('src/Tool/package.st' -> 'Package { #name : ''Tool'' }').
		  ('src/Tool/SbomToolOfATest.class.st' -> ('Class {
	#name : ''SbomToolOfATest'',
	#superclass : ''Object'',
	#category : ''Tool'',
	#package : ''Tool''
}

{ #category : ''accessing'' }
SbomToolOfATest >> answer [

	^ ' , aNumber printString , '
]
')) }
]

{ #category : 'running' }
SbomCommitEvidenceTest >> find: aProject [

	^ (SbomCommitFinder image: image network: network) commitOf: aProject
]

{ #category : 'running' }
SbomCommitEvidenceTest >> projectAt: aReference withCodeOf: aCommit [
	"The project as an image has it after a load without Iceberg"

	| origin |
	origin := (SbomOrigin fromAddress: address)
		          directory: 'src';
		          reference: aReference;
		          yourself.
	image code: (history codeOf: 'Tool' in: 'src' at: (history commitNamed: aCommit)) of: 'Tool'.
	^ self projectFrom: origin
]

{ #category : 'running' }
SbomCommitEvidenceTest >> projectFrom: anOrigin [

	| package project |
	package := (image addPackage: 'Tool')
		           origins: { anOrigin };
		           loadedAt: DateAndTime now;
		           yourself.
	project := SbomProject new
		           name: 'tool';
		           provenance: (SbomFact read: anOrigin from: 'A test says it');
		           packages: { package };
		           yourself.
	anOrigin reference ifNotNil: [ :reference | project addReference: reference ].
	^ project
]

{ #category : 'running' }
SbomCommitEvidenceTest >> setUp [

	super setUp.
	address := 'https://github.com/owner/tool.git'.
	planted := SbomPlantedRepository new.
	first := planted commit: (self filesAnswering: 1) at: DateAndTime now - 3 days.
	planted tag: 'v1.0.0'.
	second := planted commit: (self filesAnswering: 2) at: DateAndTime now - 2 days.
	planted tag: 'v1.1.0'.
	third := planted commit: { ('README.md' -> 'Read me') } at: DateAndTime now - 2 days.
	planted tag: 'v1.x.x'.
	history := SbomHistory at: planted folder.
	network := SbomFakeNetwork new.
	network
		at: address
		references: {
				('refs/tags/v1.0.0' -> first).
				('refs/tags/v1.1.0' -> second).
				('refs/tags/v1.x.x' -> third).
				('refs/heads/main' -> third).
				('HEAD' -> third) }
		history: history.
	image := SbomFakeImage new
]

{ #category : 'running' }
SbomCommitEvidenceTest >> tearDown [

	history release.
	planted delete.
	super tearDown
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testAddress [

	self assert: (self find: (self projectAt: second withCodeOf: second)) certainty equals: #read.
	self assert: (self find: (self projectAt: second withCodeOf: second)) value equals: second
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testChangedPackageSaysNothing [

	| project |
	project := self projectAt: 'v1.0.0' withCodeOf: first.
	project packages first isChanged: true.
	self assert: (self find: project) isUnknown
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testCloneOnDisk [

	| project fact |
	image code: (history codeOf: 'Tool' in: 'src' at: (history commitNamed: first)) of: 'Tool'.
	project := self projectFrom: (SbomOrigin disk: (planted folder / 'src') fullName).
	fact := self find: project.
	self assert: fact value equals: first.
	self deny: (fact explanation includesSubstring: planted folder basename)
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testCodeOfNoCommit [

	| project fact |
	project := self projectAt: 'v1.0.0' withCodeOf: first.
	image code: (SbomCode ofDefinitions: #(  )) of: 'Tool'.
	fact := self find: project.
	self assert: fact isUnknown.
	self assert: (fact explanation includesSubstring: 'No commit')
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testCodeOfOneCommit [

	| fact |
	fact := self ask: SbomCodeEvidence for: (self projectAt: 'v1.0.0' withCodeOf: first).
	self assert: fact certainty equals: #computed.
	self assert: fact value equals: first
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testCodeOfSeveralCommits [
	"The full version decides, and the tag that moves does not"

	| fact |
	self assert: (self ask: SbomCodeEvidence for: (self projectAt: 'v1.1.0' withCodeOf: second)) value equals: second.
	fact := self ask: SbomCodeEvidence for: (self projectAt: 'v1.x.x' withCodeOf: second).
	self assert: fact isUnknown.
	self assert: (fact explanation includesSubstring: (second first: 10)).
	self assert: (fact explanation includesSubstring: (third first: 10))
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testCommitMadeAfterTheLoad [
	"A commit that did not exist yet was not loaded"

	| project |
	project := self projectAt: nil withCodeOf: second.
	project packages first loadedAt: DateAndTime now - 30 days.
	self assert: (self ask: SbomCodeEvidence for: project) isUnknown
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testDownload [

	| project folder |
	project := self projectAt: 'v1.x.x' withCodeOf: second.
	folder := image directory / 'github-cache' / 'owner' / 'tool' / 'v1.x.x' / ('owner-tool-' , (second first: 7)).
	(self filesAnswering: 2) do: [ :each |
			| file |
			file := folder resolveString: each key.
			file parent ensureCreateDirectory.
			file writeStreamDo: [ :stream | stream nextPutAll: each value ] ].
	self assert: (self find: project) value equals: second.
	network := SbomNetwork forbidden.
	self assert: (self find: project) isUnknown.
	self assert: ((self find: project) explanation includesSubstring: (second first: 7))
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testFindIn [
	"A commit that the image kept stays"

	| known unknown |
	known := self projectAt: 'v1.0.0' withCodeOf: first.
	known commit: (SbomFact read: second from: 'A test says it').
	unknown := self projectAt: 'v1.0.0' withCodeOf: first.
	(SbomCommitFinder image: image network: network) findIn: {
			known.
			unknown }.
	self assert: known commit value equals: second.
	self assert: unknown commit value equals: first
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testNoteOfTheRecorder [

	| project |
	project := self projectAt: 'v1.x.x' withCodeOf: second.
	[
		SbomLoadRecorder noteCommit: third for: project packages first.
		self assert: (self find: project) value equals: third.
		project packages first loadedAt: DateAndTime now + 1 hour.
		self assert: (self find: project) isUnknown ] ensure: [ SbomLoadRecorder notes removeKey: 'Tool' ]
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testServerRightAfterALoad [

	| server |
	server := SbomServerEvidence image: image network: network.
	self assert: (server confirmedFactFor: (self projectAt: 'v1.x.x' withCodeOf: third)) value equals: third.
	self assert: (server confirmedFactFor: (self projectAt: 'v1.x.x' withCodeOf: first)) isUnknown
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testTagThatMoved [
	"The image has the code of the first commit, and the tag names the third now. The server alone is wrong, and the finder is right."

	| project |
	project := self projectAt: 'v1.x.x' withCodeOf: first.
	self assert: (self ask: SbomServerEvidence for: project) value equals: third.
	self assert: (self find: project) value equals: first
]

{ #category : 'tests' }
SbomCommitEvidenceTest >> testWithoutNetwork [
	"No commit, and the reason"

	| fact |
	network := SbomNetwork forbidden.
	fact := self find: (self projectAt: 'v1.0.0' withCodeOf: first).
	self assert: fact isUnknown.
	self assert: (fact explanation includesSubstring: 'Nobody allowed the network')
]
