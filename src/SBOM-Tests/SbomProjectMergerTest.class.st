"
I test which parts of one repository become one component.
"
Class {
	#name : 'SbomProjectMergerTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Model',
	#package : 'SBOM-Tests',
	#tag : 'Model'
}

{ #category : 'running' }
SbomProjectMergerTest >> merge: aCollection [

	^ (SbomProjectMerger merge: aCollection) collect: [ :each | each packages collect: [ :package | package name ] as: Array ]
]

{ #category : 'running' }
SbomProjectMergerTest >> projectAt: anAddressOrNil commit: aDigitOrNil package: aName [

	^ SbomProject new
		  name: aName;
		  provenance: (anAddressOrNil
				   ifNil: [ SbomFact unknownBecause: 'A test says so' ]
				   ifNotNil: [ :address | SbomFact read: (SbomOrigin fromAddress: address) from: 'A test says it' ]);
		  commit: (aDigitOrNil
				   ifNil: [ SbomFact unknownBecause: 'A test says so' ]
				   ifNotNil: [ :digit | SbomFact read: (String new: 40 withAll: digit) from: 'A test says it' ]);
		  packages: { (SbomPackage named: aName) };
		  yourself
]

{ #category : 'tests' }
SbomProjectMergerTest >> testOtherCommitOrOtherRepository [
	"A fork can hold the same commit, and it stays another component"

	self
		assert: (self merge: {
					 (self projectAt: 'github://owner/tool' commit: $a package: 'A').
					 (self projectAt: 'github://owner/tool' commit: $b package: 'B').
					 (self projectAt: 'github://other/tool' commit: $a package: 'C') })
		equals: #( #( 'A' ) #( 'B' ) #( 'C' ) )
]

{ #category : 'tests' }
SbomProjectMergerTest >> testPartWithoutAnAddress [

	self
		assert: (self merge: {
					 (self projectAt: nil commit: $a package: 'A').
					 (self projectAt: 'github://owner/tool' commit: $a package: 'B') })
		equals: #( #( 'A' 'B' ) )
]

{ #category : 'tests' }
SbomProjectMergerTest >> testSameCommit [

	self
		assert: (self merge: {
					 (self projectAt: 'github://owner/tool' commit: $a package: 'Tool-UI').
					 (self projectAt: 'https://github.com/Owner/Tool.git' commit: $a package: 'Tool-Core') })
		equals: #( #( 'Tool-Core' 'Tool-UI' ) )
]

{ #category : 'tests' }
SbomProjectMergerTest >> testUnknownCommitsStayApart [

	self
		assert: (self merge: {
					 (self projectAt: 'github://owner/tool' commit: nil package: 'A').
					 (self projectAt: 'github://owner/tool' commit: nil package: 'B') })
		equals: #( #( 'A' ) #( 'B' ) )
]
