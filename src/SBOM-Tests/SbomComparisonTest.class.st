"
I test what a comparison of two CycloneDX files says: components added, removed and changed.
"
Class {
	#name : 'SbomComparisonTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-CycloneDX',
	#package : 'SBOM-Tests',
	#tag : 'CycloneDX'
}

{ #category : 'running' }
SbomComparisonTest >> compare: aString with: anotherString [

	^ (self documentWith: aString) compareWith: (self documentWith: anotherString)
]

{ #category : 'running' }
SbomComparisonTest >> documentWith: aString [

	^ SbomDocument fromJson: '{"bomFormat":"CycloneDX","components":[' , aString , ']}'
]

{ #category : 'tests' }
SbomComparisonTest >> testAddedAndRemoved [

	| comparison |
	comparison := self compare: '{"name":"a"},{"name":"b","version":"1"}' with: '{"name":"c"},{"name":"a"}'.
	self assert: comparison asString lines equals: #( '+ c' '- b 1' )
]

{ #category : 'tests' }
SbomComparisonTest >> testNewVersion [
	"The package URL without its version says that it is the same component"

	| comparison |
	comparison := self
		              compare: '{"name":"a","group":"g","version":"1","purl":"pkg:github/g/a@11"}'
		              with: '{"name":"A","group":"g","version":"2","purl":"pkg:github/g/a@22"}'.
	self
		assert: comparison asString lines
		equals: #( '~ g/A version: 1 -> 2' '~ g/A package URL: pkg:github/g/a@11 -> pkg:github/g/a@22' )
]

{ #category : 'tests' }
SbomComparisonTest >> testPackages [

	| comparison |
	comparison := self
		              compare: '{"name":"a","properties":[{"name":"pharo:package","value":"A"},{"name":"pharo:package","value":"B"}]}'
		              with: '{"name":"a","properties":[{"name":"pharo:package","value":"B"},{"name":"pharo:package","value":"C"}]}'.
	self assert: comparison asString lines equals: #( '~ a packages: +C -A' )
]

{ #category : 'tests' }
SbomComparisonTest >> testSame [

	self assertEmpty: (self compare: '{"name":"a"}' with: '{"name":"a"}')
]

{ #category : 'tests' }
SbomComparisonTest >> testTwoVersionsOfOneComponent [
	"The one that stays the same is not mixed up with the one that changes"

	| comparison |
	comparison := self
		              compare: '{"name":"a","version":"1"},{"name":"a","version":"2"}'
		              with: '{"name":"a","version":"3"},{"name":"a","version":"1"}'.
	self assert: comparison asString lines equals: #( '~ a version: 2 -> 3' )
]
