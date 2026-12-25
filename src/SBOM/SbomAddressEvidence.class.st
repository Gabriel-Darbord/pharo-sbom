"
I read the commit in the address, when somebody loaded a project by its commit: `github://owner/project:0123456789abcdef0123456789abcdef01234567`.
"
Class {
	#name : 'SbomAddressEvidence',
	#superclass : 'SbomCommitEvidence',
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'accessing' }
SbomAddressEvidence >> factFor: aProject [

	^ (self isFor: aProject)
		  ifTrue: [ SbomFact read: aProject referenceAsked asLowercase from: 'The address of the load names the commit' ]
		  ifFalse: [ SbomFact unknownBecause: 'The address of the load names no commit' ]
]

{ #category : 'testing' }
SbomAddressEvidence >> isFor: aProject [

	| reference |
	reference := aProject referenceAsked.
	^ reference isNotNil and: [
		  reference size = 40 and: [ reference allSatisfy: [ :each | '0123456789abcdefABCDEF' includes: each ] ] ]
]
