"
I test that a baseline is read from its source as Metacello reads it, that none of its code runs, and that the reader says what it cannot follow.
"
Class {
	#name : 'SbomBaselineReaderTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Checkout',
	#package : 'SBOM-Tests',
	#tag : 'Checkout'
}

{ #category : 'running' }
SbomBaselineReaderTest >> namesOf: aCollection [

	^ (aCollection collect: [ :each | each name ]) sorted asArray
]

{ #category : 'running' }
SbomBaselineReaderTest >> read: aString [

	^ self read: aString with: #(  )
]

{ #category : 'running' }
SbomBaselineReaderTest >> read: aString with: pairs [
	"The baseline whose main method has aString as its body, with more methods given as selector and source"

	| sources |
	sources := Dictionary newFromPairs: pairs.
	sources at: #baseline: put: 'baseline: spec

	<baseline>
	' , aString.
	^ SbomBaselineReader readSources: sources name: 'Tool' pharo: 14
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testAgreesWithMetacello [
	"The baselines of this image, read by both. Those that need a value of the running system must say so."

	BaselineOf allSubclasses do: [ :each |
			| baseline |
			baseline := SbomBaselineReader readClass: each.
			baseline doubts ifEmpty: [
					| version |
					version := each version.
					self assert: each name -> (self namesOf: baseline packages) equals: each name -> (self namesOf: version packages).
					self assert: each name -> (self namesOf: baseline projects) equals: each name -> (self namesOf: version projects) ] ]
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testBlockThatRunsItself [

	self denyEmpty: (self read: '| again | again := [ true ifTrue: again. spec package: ''A'' ]. true ifTrue: again') doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testCodeDoesNotRun [

	| baseline |
	self class environment removeKey: #SbomPlanted ifAbsent: [ ].
	baseline := self read:
		            'Smalltalk at: #SbomPlanted put: true. self class environment at: #SbomPlanted put: true. spec package: ''Tool'''.
	self deny: (self class environment includesKey: #SbomPlanted).
	self assertEmpty: baseline doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testDoubts [
	"What could change the baseline and cannot be followed is said"

	#( 'spec package: OSPlatform current name' 'OSPlatform current isWindows ifTrue: [ spec package: ''W'' ]'
	   'Other new baseline: spec' 'spec unheardOf: ''W''' ) do: [ :each | self assert: (self read: each) doubts size equals: 1 ]
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testLongMethodsCalledOften [
	"Nothing in the long method is a message. To parse it once more, to look at a block without reading it, and to build a list take time too."

	| assignments names |
	assignments := String streamContents: [ :stream | 3000 timesRepeat: [ stream nextPutAll: 'a := 1. ' ] ].
	names := String streamContents: [ :stream | 3000 timesRepeat: [ stream nextPutAll: ' Tool' ] ].
	{
		'self long'.
		('3 foo: [ {1} ]' format: { assignments }).
		('spec group: ''All'' with: #( {1} )' format: { names }) } do: [ :each |
			| baseline time |
			time := [
				        baseline := self read: ('(1 to: 90) do: [ :i | (1 to: 90) do: [ :j | {1} ] ]' format: { each }) with: {
						                    #long.
						                    ('long ' , assignments) } ] timeToRun.
			self assert: baseline doubts size equals: 1.
			self assert: time < 10 seconds ]
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testMethodThatCallsItself [

	self denyEmpty: (self read: 'self again: spec' with: #( #again: 'again: spec self again: spec' )) doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testMethodsOfTheBaseline [

	| baseline |
	baseline := self
		            read: 'self json: spec. #( ''A'' ''B'' ) do: [ :each | spec package: ''Tool-'' , each ]'
		            with:
			            #( #json: 'json: spec spec baseline: ''NeoJSON'' with: [ spec repository: ''github://svenvc/NeoJSON:'' , self version ]'
			               #version 'version ^ ''v17''' ).
	self assert: (baseline entryNamed: 'NeoJSON') address equals: 'github://svenvc/NeoJSON:v17'.
	self assert: (self namesOf: baseline packages) equals: #( 'Tool-A' 'Tool-B' ).
	self assertEmpty: baseline doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testMethodsThatCallEachOther [

	self denyEmpty:
		(self read: 'self one: spec' with: #( #one: 'one: spec self other: spec' #other: 'other: spec self one: spec' )) doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testNamesThatNothingDeclares [
	"Metacello stops at such a name, so what it would load is not known"

	| baseline |
	baseline := self read:
		            'spec package: ''A'' with: [ spec requires: ''Gone'' ]; package: ''B''; group: ''default'' with: #( ''B'' ); group: ''All'' with: #( ''A'' ''B'' )'.
	self assertEmpty: (baseline undeclaredNamesReachedFrom: nil).
	self assert: (baseline undeclaredNamesReachedFrom: #( 'All' )) asArray equals: #( 'Gone' ).
	self assert: (baseline undeclaredNamesReachedFrom: #( 'Servr' 'B' )) asArray equals: #( 'Servr' ).
	self assert: (baseline undeclaredNamesReachedFrom: #( 'ALL' )) asArray equals: #( 'Gone' ).
	self assert: (self namesOf: (baseline entriesReachedFrom: #( 'ALL' ))) equals: #( 'A' 'B' )
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testNotEmptyIsNotSent [
	"Pharo 15 prints a warning when somebody sends notEmpty, and the bill can go to the same output"

	| baseline warnings |
	warnings := OrderedCollection new.
	[
		baseline := self read:
			            '#( ''A'' ) notEmpty ifTrue: [ spec package: ''Tool'' ]. '''' isNotEmpty ifTrue: [ spec package: ''Other'' ]' ]
		on: Deprecation
		do: [ :warning |
				warnings add: warning messageText.
				warning resume ].
	self assertEmpty: warnings.
	self assert: (self namesOf: baseline packages) equals: #( 'Tool' ).
	self assertEmpty: baseline doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testNothingIsReadAfterTheLastStep [

	| baseline |
	baseline := self read: 'spec package: ''Before''. self long. spec package: ''After''' with: {
			            #long.
			            (String streamContents: [ :stream |
					             stream nextPutAll: 'long '.
					             SbomBaselineReader mostSteps timesRepeat: [ stream nextPutAll: 'a := 1. ' ] ]) }.
	self assert: (self namesOf: baseline packages) equals: #( 'Before' ).
	self denyEmpty: baseline doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testPackagesAndGroups [

	| baseline |
	baseline := self read: 'spec for: #common do: [
		spec package: ''Tool''; package: ''Tool-Tests'' with: [ spec requires: #( ''Tool'' ) ].
		spec group: ''default'' with: ''Tool''; group: ''Tests'' with: #( ''Tool-Tests'' ) ]'.
	self assert: (self namesOf: baseline packages) equals: #( 'Tool' 'Tool-Tests' ).
	self assert: (baseline entryNamed: 'Tool-Tests') needs asArray equals: #( 'Tool' ).
	self assert: (self namesOf: (baseline entriesReachedFrom: nil)) equals: #( 'Tool' ).
	self assert: (self namesOf: (baseline entriesReachedFrom: #( 'Tests' ))) equals: #( 'Tool' 'Tool-Tests' ).
	self assertEmpty: baseline doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testProjects [

	| baseline json |
	baseline := self read: 'spec
		baseline: ''NeoJSON'' with: [ spec repository: ''github://svenvc/NeoJSON:v17/repository''; loads: #core ];
		project: ''Other'' with: [ spec className: ''BaselineOfNeoCSV''; repository: ''github://svenvc/NeoCSV'' ]'.
	json := baseline entryNamed: 'NeoJSON'.
	self assert: json isProject.
	self assert: json baselineName equals: 'NeoJSON'.
	self assert: json address equals: 'github://svenvc/NeoJSON:v17/repository'.
	self assert: json loads equals: #( 'core' ).
	self assert: (baseline entryNamed: 'Other') baselineName equals: 'NeoCSV'
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testSameRepository [

	self
		assert:
			((self read: 'spec baseline: ''Part'' with: [ spec repository: (self packageRepositoryURLForSpec: spec) ]') entryNamed: 'Part')
				address
		equals: SbomBaselineReader sameRepository
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testTooLargeValues [
	"A text that doubles at each turn, and a list of all the versions since a very old one"

	self denyEmpty: (self read: '| name | name := ''ab''. (1 to: 90) do: [ :each | name := name , name ]. spec package: name') doubts.
	self denyEmpty: (self read:
			 '| list | list := #( 1 2 ). (1 to: 90) do: [ :each | list := { list. list } ]. list = list ifTrue: [ spec package: ''A'' ]')
			doubts.
	self denyEmpty: (self read: 'spec for: (self pharoVersionsFrom: -1000000000) do: [ spec package: ''A'' ]') doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testTooManySteps [
	"Each method calls the next one ten times, so to follow them all would never end"

	| pairs |
	pairs := (1 to: 20) flatCollect: [ :each |
			         {
				         ('step' , each asString , ':') asSymbol.
				         ('step{1}: spec 1 to: 10 do: [ :i | ]. (1 to: 10) do: [ :i | self step{2}: spec ]' format: {
						          each.
						          (each + 1) }) } ].
	self denyEmpty: (self read: 'self step1: spec' with: pairs) doubts
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testVersionOfPharoAsked [

	self
		assert: (self namesOf: (self read: '| major | major := SystemVersion current major.
			major < 14 ifTrue: [ spec package: ''Old'' ] ifFalse: [ spec package: ''New'' ]') packages)
		equals: #( 'New' )
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testVersionsCountedByTheBaseline [

	| baseline |
	baseline := self
		            read: 'spec for: (self versionsSince: 12) do: [ spec package: ''New'' ]'
		            with: { #versionsSince:. 'versionsSince: aNumber

	^ (aNumber to: SystemVersion current major) collect: [ :each | (''pharo'' , each asString , ''.x'') asSymbol ]' }.
	self assert: (self namesOf: baseline packages) equals: #( 'New' ).
	self assert: baseline systems asArray equals: #( 'pharo12.x' 'pharo13.x' 'pharo14.x' )
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testVersionsOfPharo [
	"The attribute of another version is left out, and the most precise attribute has the last word whatever the order in the method"

	| baseline |
	baseline := self read: 'spec for: #''pharo14.x'' do: [ spec baseline: ''A'' with: [ spec repository: ''github://a/a:new'' ] ].
		spec for: #common do: [ spec baseline: ''A'' with: [ spec repository: ''github://a/a:old'' ] ].
		spec for: #( #''pharo13.x'' ) do: [ spec package: ''Old'' ].
		spec for: (self pharoVersionsFrom: 12) do: [ spec package: ''New'' ]'.
	self assert: (baseline entryNamed: 'A') address equals: 'github://a/a:new'.
	self assert: (self namesOf: baseline packages) equals: #( 'New' )
]

{ #category : 'tests' }
SbomBaselineReaderTest >> testWithoutDefaultGroupEverythingIsLoaded [

	self
		assert:
		(self namesOf: ((self read: 'spec package: ''A''; package: ''B''. spec group: ''Few'' with: ''A''') entriesReachedFrom: nil))
		equals: #( 'A' 'B' )
]
