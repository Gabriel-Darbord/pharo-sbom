"
I test who needs whom, from baselines and from what was asked of each.
"
Class {
	#name : 'SbomDependencyGraphTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Model',
	#package : 'SBOM-Tests',
	#tag : 'Model'
}

{ #category : 'running' }
SbomDependencyGraphTest >> connect: aCollection sources: aDictionary [

	(SbomDependencyGraph projects: aCollection baselines: [ :name |
			 aDictionary at: name ifPresent: [ :source |
				 SbomBaselineReader readSources: (Dictionary with: #baseline: -> ('baseline: spec <baseline> ' , source)) name: name pharo: 14 ] ])
		connect
]

{ #category : 'running' }
SbomDependencyGraphTest >> project: aName [

	^ SbomProject new
		  name: aName;
		  addBaselineName: aName;
		  provenance: (SbomFact read: (SbomOrigin fromAddress: 'github://owner/' , aName) from: 'A test says it');
		  yourself
]

{ #category : 'tests' }
SbomDependencyGraphTest >> testDefaultGroup [
	"Extra is loaded, but this project did not ask for it"

	| tool base extra |
	tool := self project: 'Tool'.
	base := self project: 'Base'.
	extra := self project: 'Extra'.
	self
		connect: {
				tool.
				base.
				extra }
		sources: (Dictionary with: 'Tool' -> self toolSource).
	self assert: tool needs asArray equals: { base }
]

{ #category : 'tests' }
SbomDependencyGraphTest >> testDoubtBecomesANote [

	| tool |
	tool := self project: 'Tool'.
	self connect: { tool } sources: (Dictionary with: 'Tool' -> 'Foreign fill: spec').
	self assert: tool notes size equals: 1
]

{ #category : 'tests' }
SbomDependencyGraphTest >> testGroupAskedByAnotherProject [

	| top tool extra |
	top := self project: 'Top'.
	top addLoads: #( 'default' ) for: 'Top'.
	tool := self project: 'Tool'.
	extra := self project: 'Extra'.
	self
		connect: {
				top.
				tool.
				extra }
		sources: (Dictionary
				 with: 'Tool' -> self toolSource
				 with: 'Top' -> 'spec baseline: ''Tool'' with: [ spec repository: ''github://owner/Tool''; loads: #( ''More'' ) ]').
	self assert: top needs asArray equals: { tool }.
	self assert: tool needs asArray equals: { extra }
]

{ #category : 'tests' }
SbomDependencyGraphTest >> testGroupThatWasAsked [

	| tool base extra |
	tool := self project: 'Tool'.
	tool addLoads: #( 'More' ) for: 'Tool'.
	base := self project: 'Base'.
	extra := self project: 'Extra'.
	self
		connect: {
				tool.
				base.
				extra }
		sources: (Dictionary with: 'Tool' -> self toolSource).
	self assert: tool needs asArray equals: { extra }
]

{ #category : 'tests' }
SbomDependencyGraphTest >> testProjectsThatNeedEachOther [

	| one other |
	one := self project: 'One'.
	other := self project: 'Other'.
	self
		connect: {
				one.
				other }
		sources: (Dictionary
				 with: 'One' -> 'spec baseline: ''Other'' with: [ spec repository: ''github://owner/Other'' ]'
				 with: 'Other' -> 'spec baseline: ''One'' with: [ spec repository: ''github://owner/One'' ]').
	self assert: one needs asArray equals: { other }.
	self assert: other needs asArray equals: { one }
]

{ #category : 'running' }
SbomDependencyGraphTest >> toolSource [

	^ 'spec baseline: ''Base'' with: [ spec repository: ''github://owner/Base'' ].
	spec baseline: ''Extra'' with: [ spec repository: ''github://owner/Extra'' ].
	spec package: ''Core'' with: [ spec requires: #( ''Base'' ) ].
	spec package: ''More'' with: [ spec requires: #( ''Extra'' ) ].
	spec group: ''default'' with: #( ''Core'' )'
]
