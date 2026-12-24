"
I test what a bill becomes in each version of CycloneDX.
"
Class {
	#name : 'SbomDocumentWriterTest',
	#superclass : 'TestCase',
	#instVars : [
		'project',
		'bill'
	],
	#category : 'SBOM-Tests-CycloneDX',
	#package : 'SBOM-Tests',
	#tag : 'CycloneDX'
}

{ #category : 'running' }
SbomDocumentWriterTest >> commit [

	^ String new: 40 withAll: $a
]

{ #category : 'running' }
SbomDocumentWriterTest >> setUp [

	| changed |
	super setUp.
	changed := SbomPackage named: 'Tool-Core'.
	changed isChanged: true.
	project := SbomProject new.
	project
		name: 'tool';
		provenance: (SbomFact read: (SbomOrigin fromAddress: 'github://owner/tool:v1.0.0/src') from: 'A test');
		commit: (SbomFact compute: self commit from: 'A test');
		version: (SbomFact read: 'v1.0.0' from: 'A test');
		licence: (SbomFact read: 'MIT' from: 'A test');
		contentHash: (SbomFact compute: (String new: 64 withAll: $b) from: 'A test');
		addReference: 'v1.0.0';
		addPackage: changed.
	bill := SbomBill new components: { project }
]

{ #category : 'tests' }
SbomDocumentWriterTest >> testDependencies [
	"Two that need each other are still reached from the image"

	| other document |
	other := SbomProject new.
	other
		name: 'other';
		addNeed: project.
	project addNeed: other.
	bill components: {
			project.
			other }.
	document := bill documentIn: '1.7'.
	self assert: (document subject needs collect: [ :each | each name ]) equals: #( 'tool' ).
	self assert: ((document componentNamed: 'tool') needs collect: [ :each | each name ]) equals: #( 'other' )
]

{ #category : 'tests' }
SbomDocumentWriterTest >> testHiddenProject [

	| document json |
	project alias: 'private-project-1'.
	project addNote: 'BaselineOfTool is not fully understood'.
	project dependencies: (SbomFact unknownBecause: 'https://github.com/owner/tool').
	document := bill documentIn: '1.7'.
	json := document json.
	{
		'owner'.
		'Tool'.
		'v1.0.0'.
		self commit } do: [ :each | self deny: (json includesSubstring: each) description: each , ' is in the file' ].
	self assert: ((document componentNamed: 'private-project-1') propertiesNamed: 'pharo:package:count') asArray equals: #( '1' )
]

{ #category : 'tests' }
SbomDocumentWriterTest >> testOlderVersions [
	"What a version of CycloneDX does not have would make the file invalid"

	| keys |
	keys := [ :specVersion | ((bill documentIn: specVersion) contents at: 'components') first keys ].
	self assert: ((keys value: '1.7') includes: 'swhid').
	self deny: ((keys value: '1.5') includes: 'swhid').
	self assert: (((bill documentIn: '1.5') contents at: 'metadata') at: 'tools') isDictionary.
	self deny: (((bill documentIn: '1.4') contents at: 'metadata') at: 'tools') isDictionary.
	self should: [ bill documentIn: '1.8' ] raise: SbomError
]

{ #category : 'tests' }
SbomDocumentWriterTest >> testPlantedPath [
	"Whatever let the path in, nothing is written"

	project version: (SbomFact read: '/Users/somebody/tool' from: 'A test').
	self should: [ bill json ] raise: SbomError
]

{ #category : 'tests' }
SbomDocumentWriterTest >> testProject [

	| tool |
	tool := (bill documentIn: '1.7') componentNamed: 'tool'.
	self assert: tool group equals: 'owner'.
	self assert: tool version equals: 'v1.0.0'.
	self assert: tool packageUrl equals: 'pkg:github/owner/tool@' , self commit.
	self assert: tool reference equals: tool packageUrl.
	self assert: tool licences equals: #( 'MIT' ).
	self assert: tool hashes equals: { (String new: 64 withAll: $b) }.
	self assert: (tool propertiesNamed: 'pharo:commit') asArray equals: { self commit }.
	self assert: (tool propertiesNamed: 'pharo:known:commit') asArray equals: #( 'computed: A test' ).
	self assert: (tool propertiesNamed: 'pharo:requested') asArray equals: #( 'v1.0.0' ).
	self assert: (tool propertiesNamed: 'pharo:package:changed') asArray equals: #( 'Tool-Core' )
]

{ #category : 'tests' }
SbomDocumentWriterTest >> testSameBillGivesTheSameFile [

	self assert: bill json equals: bill json
]

{ #category : 'tests' }
SbomDocumentWriterTest >> testTimestamp [

	bill createdAt: (DateAndTime fromString: '2025-01-02T03:04:05.678+02:00').
	self assert: (((bill documentIn: '1.7') contents at: 'metadata') at: 'timestamp') equals: '2025-01-02T01:04:05Z'
]

{ #category : 'tests' }
SbomDocumentWriterTest >> testUnknownDependencies [
	"No list of dependencies is not the same as no dependencies"

	| compositions |
	project dependencies: (SbomFact unknownBecause: 'A test').
	compositions := (bill documentIn: '1.7') contents at: 'compositions'.
	self assert: (compositions collect: [ :each | each at: 'aggregate' ]) equals: #( 'unknown' )
]
