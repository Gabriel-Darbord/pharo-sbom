"
I test package URLs with the cases of the specification, and with what this library needs beyond them.
"
Class {
	#name : 'SbomPackageUrlTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-PackageUrl',
	#package : 'SBOM-Tests',
	#tag : 'PackageUrl'
}

{ #category : 'running' }
SbomPackageUrlTest >> answerFor: aCase [
	"What the library makes of the input of aCase: a parsed URL as its parts, a built or a read one as text"

	| input url type |
	input := aCase at: 'input'.
	type := aCase at: 'test_type'.
	url := type = 'build'
		       ifTrue: [ self build: input ]
		       ifFalse: [ SbomPackageUrl fromString: input ].
	^ type = 'parse'
		  ifTrue: [ self partsOf: url ]
		  ifFalse: [ url asString ]
]

{ #category : 'running' }
SbomPackageUrlTest >> build: aDictionary [

	^ SbomPackageUrl
		  type: (aDictionary at: 'type')
		  namespace: (aDictionary at: 'namespace')
		  name: (aDictionary at: 'name')
		  version: (aDictionary at: 'version')
		  qualifiers: (aDictionary at: 'qualifiers')
		  subpath: (aDictionary at: 'subpath')
]

{ #category : 'running' }
SbomPackageUrlTest >> partsOf: aPackageUrl [

	^ Dictionary new
		  at: 'type' put: aPackageUrl type;
		  at: 'namespace' put: aPackageUrl namespace;
		  at: 'name' put: aPackageUrl name;
		  at: 'version' put: aPackageUrl version;
		  at: 'qualifiers' put: (aPackageUrl qualifiers ifEmpty: [ nil ]);
		  at: 'subpath' put: aPackageUrl subpath;
		  yourself
]

{ #category : 'tests' }
SbomPackageUrlTest >> testEqualWhenCanonicalFormIsTheSame [

	self
		assert: (SbomPackageUrl fromString: 'pkg://GitHub/Acme/Tool/@v1')
		equals: (SbomPackageUrl fromString: 'pkg:github/acme/tool@v1')
]

{ #category : 'tests - specification' }
SbomPackageUrlTest >> testGenericCases [

	self denyEmpty: SbomPurlSpecificationCases generic.
	SbomPurlSpecificationCases generic do: [ :each | self verify: each ]
]

{ #category : 'tests - specification' }
SbomPackageUrlTest >> testGitHubCases [

	self denyEmpty: SbomPurlSpecificationCases github.
	SbomPurlSpecificationCases github do: [ :each | self verify: each ]
]

{ #category : 'tests' }
SbomPackageUrlTest >> testOtherHostKeepsItsCase [

	self
		assert: (SbomPackageUrl
				 type: 'git'
				 namespace: 'gitlab.com/Acme'
				 name: 'Tool'
				 version: nil) asString
		equals: 'pkg:git/gitlab.com/Acme/Tool'
]

{ #category : 'tests - specification' }
SbomPackageUrlTest >> testSpecificationCases [

	self denyEmpty: SbomPurlSpecificationCases specification.
	SbomPurlSpecificationCases specification do: [ :each | self verify: each ]
]

{ #category : 'tests' }
SbomPackageUrlTest >> testVersionIsEncoded [

	| accented |
	accented := (Character value: 233) asString.
	self
		assert: (SbomPackageUrl
				 type: 'github'
				 namespace: 'Acme'
				 name: 'Tool'
				 version: 'release/1 ' , accented) asString
		equals: 'pkg:github/acme/tool@release%2F1%20%C3%A9'
]

{ #category : 'running' }
SbomPackageUrlTest >> verify: aCase [

	| description |
	description := aCase at: 'test_case_id'.
	(aCase at: 'expected_failure')
		ifTrue: [ self should: [ self answerFor: aCase ] raise: SbomError description: description ]
		ifFalse: [ self assert: description -> (self answerFor: aCase) equals: description -> (aCase at: 'expected_output') ]
]
