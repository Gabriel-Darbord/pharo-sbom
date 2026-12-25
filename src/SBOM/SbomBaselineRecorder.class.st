"
I stand for the object a baseline method calls `spec`. I note what the method tells me in an SbomBaseline.

`current` is the entry whose block is being read, because Metacello uses one `spec` for all the levels. `conditionals` holds the blocks of `for:do:`. They are read after the method, from the most general attribute to the most precise one, as Metacello does.
"
Class {
	#name : 'SbomBaselineRecorder',
	#superclass : 'Object',
	#instVars : [
		'reader',
		'baseline',
		'current',
		'conditionals'
	],
	#category : 'SBOM-Checkout',
	#package : 'SBOM',
	#tag : 'Checkout'
}

{ #category : 'accessing' }
SbomBaselineRecorder class >> ignoredSelectors [
	"The messages that describe the baseline, or act when it is loaded, and declare nothing"

	^ #( blessing: author: timestamp: description: preLoadDoIt: postLoadDoIt: file: versionString: value: value: strict: supplyingAnswers:
	     yourself project )
]

{ #category : 'instance creation' }
SbomBaselineRecorder class >> reader: aReader baseline: aBaseline [

	^ self new setReader: aReader baseline: aBaseline
]

{ #category : 'accessing' }
SbomBaselineRecorder class >> recordedSelectors [
	"The messages that change what the baseline declares. Each has a method whose name starts with `note`."

	^ #( for:do: package: package:with: package:overrides: group:with: group:overrides: baseline: baseline:with: configuration:
	     configuration:with: project: project:with: project:overrides: project:copyFrom:with: removePackage: removeProject:
	     removeGroup: requires: includes: loads: loads:from: className: repository: repositories: )
]

{ #category : 'accessing' }
SbomBaselineRecorder >> baseline [

	^ baseline
]

{ #category : 'recording' }
SbomBaselineRecorder >> doubt: aSelector [
	"A known baseline gives a few doubts, and thousands would take long to write down"

	reader takeSteps: 20.
	baseline addDoubt: 'The baseline sends ' , aSelector , ' with something that only running it would tell'
]

{ #category : 'private' }
SbomBaselineRecorder >> during: anEntry read: aBlockNode [

	| previous |
	(reader isBlock: aBlockNode) ifFalse: [ ^ self ].
	previous := current.
	current := anEntry.
	reader valueOf: aBlockNode.
	current := previous
]

{ #category : 'private' }
SbomBaselineRecorder >> namesIn: anObject [
	"A baseline gives one name, or a collection of them"

	| names |
	names := (anObject isString or: [ anObject isCollection not ])
		         ifTrue: [ { anObject asString } ]
		         ifFalse: [ anObject asArray collect: [ :each | each asString ] ].
	reader takeSteps: names size.
	^ names
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteBaseline: aName [

	self project: aName baseline: aName with: nil
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteBaseline: aName with: aBlock [

	self project: aName baseline: aName with: aBlock
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteClassName: aName [

	(current isNotNil and: [ aName beginsWith: 'BaselineOf' ]) ifTrue: [
		current baselineName: (aName asString withoutPrefix: 'BaselineOf') ]
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteConfiguration: aName [

	self project: aName baseline: nil with: nil
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteConfiguration: aName with: aBlock [

	self project: aName baseline: nil with: aBlock
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteFor: attributes do: aBlock [
	"The block is read later, with the variables of the method that holds it"

	baseline addSystems: (self namesIn: attributes).
	conditionals add: attributes -> (reader laterValueOf: aBlock)
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteGroup: aName overrides: names [

	(baseline entryNamed: aName asString kind: #group) replaceNeeds: (self namesIn: names)
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteGroup: aName with: names [

	(baseline entryNamed: aName asString kind: #group) addNeeds: (self namesIn: names)
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteIncludes: names [

	self noteRequires: names
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteLoads: names [

	current ifNotNil: [ current loads: (self namesIn: names) ]
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteLoads: names from: anAddress [

	self
		noteLoads: names;
		noteRepository: anAddress
]

{ #category : 'messages' }
SbomBaselineRecorder >> notePackage: aName [

	baseline entryNamed: aName asString kind: #package
]

{ #category : 'messages' }
SbomBaselineRecorder >> notePackage: aName overrides: aBlock [

	baseline removeEntryNamed: aName asString.
	self notePackage: aName with: aBlock
]

{ #category : 'messages' }
SbomBaselineRecorder >> notePackage: aName with: aBlock [

	self during: (baseline entryNamed: aName asString kind: #package) read: aBlock
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteProject: aName [

	self project: aName baseline: nil with: nil
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteProject: aName copyFrom: otherName with: aBlock [

	(baseline entryNamed: otherName asString) ifNil: [ self doubt: #project:copyFrom:with: ] ifNotNil: [ :other |
			reader takeSteps: other needs size.
			baseline addEntry: (other copyNamed: aName asString).
			self project: aName baseline: nil with: aBlock ]
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteProject: aName overrides: aBlock [

	baseline removeEntryNamed: aName asString.
	self project: aName baseline: nil with: aBlock
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteProject: aName with: aBlock [

	self project: aName baseline: nil with: aBlock
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteRemoveGroup: aName [

	baseline removeEntryNamed: aName asString
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteRemovePackage: aName [

	baseline removeEntryNamed: aName asString
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteRemoveProject: aName [

	baseline removeEntryNamed: aName asString
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteRepositories: aBlock [

	self during: current read: aBlock
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteRepository: anAddress [
	"Without an entry, it is the address of the baseline itself, which the caller knows better"

	current ifNotNil: [ current address: anAddress asString ]
]

{ #category : 'messages' }
SbomBaselineRecorder >> noteRequires: names [

	current ifNotNil: [ current addNeeds: (self namesIn: names) ]
]

{ #category : 'private' }
SbomBaselineRecorder >> project: aName baseline: aBaselineName with: aBlock [

	| entry |
	entry := baseline entryNamed: aName asString kind: #project.
	aBaselineName ifNotNil: [ entry baselineName: aBaselineName asString ].
	self during: entry read: aBlock
]

{ #category : 'recording' }
SbomBaselineRecorder >> receive: aSelector arguments: anArray [
	"Note one message sent to `spec`. A baseline sends only a few messages, so any other one is a doubt."

	(self class ignoredSelectors includes: aSelector) ifTrue: [ ^ self ].
	(self class recordedSelectors includes: aSelector) ifFalse: [
			self doubt: aSelector.
			^ self ].
	(anArray anySatisfy: [ :each | reader isUndecided: each ]) ifTrue: [
			self doubt: aSelector.
			^ self ].
	self perform: ('note' , aSelector capitalized) asSymbol withArguments: anArray
]

{ #category : 'recording' }
SbomBaselineRecorder >> runConditionalsFor: attributes [
	"The most general attribute comes first, so that the precise ones have the last word"

	attributes do: [ :attribute |
		conditionals copy do: [ :pair | ((self namesIn: pair key) includes: attribute) ifTrue: [ pair value value ] ] ]
]

{ #category : 'initialization' }
SbomBaselineRecorder >> setReader: aReader baseline: aBaseline [

	reader := aReader.
	baseline := aBaseline.
	conditionals := OrderedCollection new
]
