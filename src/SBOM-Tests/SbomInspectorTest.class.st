"
I test the tables that the inspector shows for a bill and for a component, without opening a window.
"
Class {
	#name : 'SbomInspectorTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-UI',
	#package : 'SBOM-Tests',
	#tag : 'UI'
}

{ #category : 'running' }
SbomInspectorTest >> project [

	^ SbomProject new
		  name: 'owner/tool';
		  provenance: (SbomFact read: (SbomOrigin fromAddress: 'github://owner/tool:v1.0.0/src') from: 'Metacello knows it');
		  version: (SbomFact read: 'v1.0.0' from: 'The tag');
		  licence: (SbomFact compute: 'MIT' from: 'The text');
		  yourself
]

{ #category : 'running' }
SbomInspectorTest >> rowsOf: aTable [
	"The text in each cell, line by line"

	^ aTable items asArray collect: [ :item | aTable columns collect: [ :each | each evaluation value: item ] as: Array ]
]

{ #category : 'tests' }
SbomInspectorTest >> testComponents [

	| bill rows |
	bill := SbomBill new components: { self project }.
	rows := self rowsOf: (bill inspectionComponents: SpPresenter new).
	self assert: rows equals: #( #( 'owner/tool' 'project' 'v1.0.0' '' 'MIT' 'commit' ) )
]

{ #category : 'tests' }
SbomInspectorTest >> testFacts [

	| rows |
	rows := self rowsOf: (self project inspectionFacts: SpPresenter new).
	self assert: (rows collect: [ :each | each first ]) equals: #( 'origin' 'commit' 'version' 'licence' 'hash' 'dependencies' ).
	self assert: rows third equals: #( 'version' 'v1.0.0' 'read' 'The tag' ).
	self assert: rows first second equals: 'https://github.com/owner/tool'
]

{ #category : 'tests' }
SbomInspectorTest >> testFile [

	| bill |
	bill := SbomBill new components: { self project }.
	self assert: (bill inspectionFile: SpPresenter new) text asString equals: bill json
]
