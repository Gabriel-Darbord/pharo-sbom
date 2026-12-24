"
I test the version, the licence and the hash of a project, from planted repositories.
"
Class {
	#name : 'SbomDetailsTest',
	#superclass : 'TestCase',
	#instVars : [
		'planted',
		'network',
		'project'
	],
	#category : 'SBOM-Tests-Details',
	#package : 'SBOM-Tests',
	#tag : 'Details'
}

{ #category : 'running' }
SbomDetailsTest >> codeWith: aSelector [

	^ SbomCode withParts: { ('Tool ' , aSelector -> #Tool) } superclasses: Dictionary new
]

{ #category : 'running' }
SbomDetailsTest >> commit: pairs tags: aCollection [
	"Put the commit on the network, with these tags"

	| commit |
	commit := planted commit: pairs.
	project commit: (SbomFact read: commit from: 'A test').
	network
		at: 'https://github.com/owner/tool'
		references: (aCollection collect: [ :each | 'refs/tags/' , each -> commit ])
		history: planted history
]

{ #category : 'running' }
SbomDetailsTest >> details [

	^ SbomDetails sources: (SbomSources clones: #(  ) network: network) network: network
]

{ #category : 'running' }
SbomDetailsTest >> setUp [

	super setUp.
	planted := SbomPlantedRepository new.
	network := SbomFakeNetwork new.
	project := SbomProject new.
	project provenance: (SbomFact read: (SbomOrigin fromAddress: 'github://owner/tool/src') from: 'A test')
]

{ #category : 'running' }
SbomDetailsTest >> tearDown [

	planted delete.
	super tearDown
]

{ #category : 'tests' }
SbomDetailsTest >> testHash [
	"The order of the packages does not count, and their code does"

	| hash one two |
	one := SbomPackage named: 'One'.
	two := SbomPackage named: 'Two'.
	hash := [ :packages :methods | (self details hashOf: packages code: [ :each | self codeWith: (methods at: each name) ]) value ].
	self
		assert: (hash
				 value: {
						 one.
						 two }
				 value: (Dictionary newFromPairs: #( 'One' 'a' 'Two' 'b' )))
		equals: (hash
				 value: {
						 two.
						 one }
				 value: (Dictionary newFromPairs: #( 'One' 'a' 'Two' 'b' ))).
	self
		deny: (hash
				 value: {
						 one.
						 two }
				 value: (Dictionary newFromPairs: #( 'One' 'a' 'Two' 'b' )))
		equals: (hash
				 value: {
						 one.
						 two }
				 value: (Dictionary newFromPairs: #( 'One' 'a' 'Two' 'c' )))
]

{ #category : 'tests' }
SbomDetailsTest >> testHashWithoutCode [

	self assert: (self details hashOf: { (SbomPackage named: 'One') } code: [ :each | nil ]) isUnknown
]

{ #category : 'tests' }
SbomDetailsTest >> testLicence [

	self commit: { ('LICENSE' -> SbomLicenceTextTest mit) } tags: #(  ).
	self assert: (self details licenceOf: project) value equals: 'MIT'
]

{ #category : 'tests' }
SbomDetailsTest >> testNoLicence [

	self commit: { ('a.txt' -> 'a') } tags: #(  ).
	self assert: ((self details licenceOf: project) explanation includesSubstring: 'no licence file')
]

{ #category : 'tests' }
SbomDetailsTest >> testTwoLicences [

	self
		commit: {
				('LICENSE' -> SbomLicenceTextTest mit).
				('LICENSE.bsd' -> SbomLicenceTextTest bsd) }
		tags: #(  ).
	self assert: (self details licenceOf: project) isUnknown
]

{ #category : 'tests' }
SbomDetailsTest >> testVersion [
	"The highest version, by its numbers. A tag that moves is no version."

	self commit: { ('a.txt' -> 'a') } tags: #( 'v1.9.0' 'v1.10.0' 'v1' 'v1.x.x' 'latest' ).
	self assert: (self details versionOf: project) value equals: 'v1.10.0'
]

{ #category : 'tests' }
SbomDetailsTest >> testVersionAskedFor [

	self commit: { ('a.txt' -> 'a') } tags: #( 'v1.9.0' 'v1.10.0' ).
	project addReference: 'v1.9.0'.
	self assert: (self details versionOf: project) value equals: 'v1.9.0'
]

{ #category : 'tests' }
SbomDetailsTest >> testVersionFromACloneOnThisComputer [

	self commit: { ('a.txt' -> 'a') } tags: #(  ).
	planted
		cloneOf: 'https://github.com/owner/tool.git';
		tag: 'v2.1.0'.
	network := SbomNetwork forbidden.
	self
		assert:
			((SbomDetails sources: (SbomSources clones: { (SbomClone around: planted folder) } network: network) network: network)
				 versionOf: project) value
		equals: 'v2.1.0'
]

{ #category : 'tests' }
SbomDetailsTest >> testVersionThatPointsElsewhere [
	"The tag that was asked for has moved since"

	self commit: { ('a.txt' -> 'a') } tags: #( 'v1.9.0' ).
	project addReference: 'v1.9.0'.
	project commit: (SbomFact read: (String new: 40 withAll: $a) from: 'A test').
	self assert: (self details versionOf: project) isUnknown
]

{ #category : 'tests' }
SbomDetailsTest >> testVersionWithoutNetwork [

	self commit: { ('a.txt' -> 'a') } tags: #( 'v1.9.0' ).
	network := SbomNetwork forbidden.
	self assert: (self details versionOf: project) isUnknown
]
