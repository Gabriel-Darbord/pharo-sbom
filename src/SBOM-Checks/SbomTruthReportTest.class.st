"
I plant faults in the results of the truth check, to see that the report finds them.
"
Class {
	#name : 'SbomTruthReportTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Checks',
	#package : 'SBOM-Checks'
}

{ #category : 'running' }
SbomTruthReportTest >> resultWith: aCommitOrNil [
	"A result whose true commit is aaa..., and whose bill says aCommitOrNil"

	| fact |
	fact := Dictionary newFromPairs: {
			        'commit'.
			        aCommitOrNil.
			        'why'.
			        'A reason' }.
	^ Dictionary newFromPairs: {
			  'case'.
			  'tool-tag-14'.
			  'project'.
			  'github.com/owner/tool'.
			  'lost'.
			  false.
			  'asked'.
			  #( 'v1' ).
			  'truth'.
			  self trueCommit.
			  'tree'.
			  self trueCommit.
			  'sameCode'.
			  true.
			  'found'.
			  (#( 'image' 'server' 'code' 'recorder' 'download' 'clone' 'bill' ) collect: [ :each | each -> fact ]) asDictionary }
]

{ #category : 'tests' }
SbomTruthReportTest >> testCorrectCommit [

	| report |
	report := SbomTruthReport results: { (self resultWith: self trueCommit) }.
	self assertEmpty: report problems.
	self assert: (report count: #right of: 'bill') equals: 1
]

{ #category : 'tests' }
SbomTruthReportTest >> testNoResultIsAProblem [

	self deny: (SbomTruthReport results: #(  )) isPassed
]

{ #category : 'tests' }
SbomTruthReportTest >> testPlantedFalseCommit [

	| report |
	report := SbomTruthReport results: { (self resultWith: (String new: 40 withAll: $b)) }.
	self assert: report problems asArray equals: #( 'tool-tag-14, owner/tool has a wrong commit in the bill' )
]

{ #category : 'tests' }
SbomTruthReportTest >> testPlantedLostProject [

	| report lost |
	lost := (self resultWith: nil)
		        at: 'lost' put: true;
		        yourself.
	report := SbomTruthReport results: {
			          (self resultWith: self trueCommit).
			          lost }.
	self assert: report problems asArray equals: #( 'tool-tag-14, owner/tool is not in the bill' )
]

{ #category : 'tests' }
SbomTruthReportTest >> testUnknownCommitNeedsAReason [

	| result |
	result := self resultWith: nil.
	self assertEmpty: (SbomTruthReport results: { result }) problems.
	((result at: 'found') at: 'bill') at: 'why' put: ''.
	self deny: (SbomTruthReport results: { result }) isPassed
]

{ #category : 'running' }
SbomTruthReportTest >> trueCommit [

	^ String new: 40 withAll: $a
]
