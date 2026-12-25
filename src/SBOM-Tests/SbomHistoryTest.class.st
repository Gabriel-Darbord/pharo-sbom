"
I test the reading of commits, on a small repository that I plant in a temporary folder.
"
Class {
	#name : 'SbomHistoryTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Commits',
	#package : 'SBOM-Tests',
	#tag : 'Commits'
}

{ #category : 'tests' }
SbomHistoryTest >> testReadingARepository [

	| planted history first second |
	planted := SbomPlantedRepository new.
	[
		first := planted
			         commit: {
					         ('LICENSE' -> 'MIT').
					         ('src/Tool/package.st' -> 'Package { #name : ''Tool'' }') }
			         at: DateAndTime now - 1 day.
		planted tag: 'v1.0.0'.
		second := planted commit: { ('README.md' -> 'Read me') }.
		history := SbomHistory at: planted folder.
		self assert: (history commits collect: [ :each | each id ]) equals: {
				second.
				first }.
		self assert: (history commitNamed: 'v1.0.0') id equals: first.
		self assert: (history commitNamed: (second first: 7)) id equals: second.
		self assert: (history commitNamed: 'nothing') isNil.
		self assert: (history fileAt: 'LICENSE' of: (history commitNamed: first)) utf8Decoded equals: 'MIT'.
		self assert: (history fileAt: 'README.md' of: (history commitNamed: first)) isNil.
		self assertCollection: (history namesIn: '' of: (history commitNamed: second)) hasSameElements: #( 'LICENSE' 'README.md'
		   'src' ).
		self
			assert: (history nameOfFolder: 'src' at: (history commitNamed: first))
			equals: (history nameOfFolder: 'src' at: (history commitNamed: second)).
		self assert: (history codeOf: 'Tool' in: 'src' at: (history commitNamed: first)) size equals: 0.
		self assert: (history codeOf: 'Other' in: 'src' at: (history commitNamed: first)) isNil ] ensure: [
			history ifNotNil: [ history release ].
			planted delete ]
]
