"
I am the virtual machine that runs the image. I read my version from the text the machine gives about itself, such as

	v12.0.6-beta+0.bebdbaca8 - Commit: bebdbaca8 - Date: 2026-10-23 12:06:15 +0200

It holds the first digits of the commit only. My commit is known when the server of pharo-vm has one tag or branch whose commit starts with them.
"
Class {
	#name : 'SbomMachine',
	#superclass : 'SbomComponent',
	#instVars : [
		'text'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'visiting' }
SbomMachine >> acceptVisitor: aVisitor [

	^ aVisitor visitMachine: self
]

{ #category : 'accessing' }
SbomMachine >> gaps [

	| gaps |
	gaps := super gaps.
	version isUnknown ifTrue: [ gaps at: 'version' put: version ].
	^ gaps
]

{ #category : 'initialization' }
SbomMachine >> initialize [

	super initialize.
	licence := SbomFact unknownBecause: 'Nobody looks for the licence of native code'
]

{ #category : 'accessing' }
SbomMachine >> kind [

	^ 'virtual-machine'
]

{ #category : 'accessing' }
SbomMachine >> packageUrl [
	"The whole commit when it is known, or its first digits, which git understands too"

	^ self origin packageUrlAt: (commit value ifNil: [ self shortCommit ifNil: [ version value ] ])
]

{ #category : 'accessing' }
SbomMachine >> shortCommit [
	"The first digits of my commit, or nil"

	| words index |
	words := text substrings: ' '.
	index := words indexOf: 'Commit:'.
	^ index = 0 ifFalse: [ words at: index + 1 ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
SbomMachine >> text: aString [
	"What the machine says of itself. Its first word is the version."

	text := aString.
	name := 'pharo-vm'.
	provenance := SbomFact
		              compute: (SbomOrigin fromAddress: 'https://github.com/pharo-project/pharo-vm')
		              from: 'Pharo runs on the virtual machine of this repository'.
	version := (text substrings: ' ')
		           ifEmpty: [ SbomFact unknownBecause: 'The virtual machine does not say its version' ]
		           ifNotEmpty: [ :words | SbomFact read: words first from: 'The virtual machine says its version' ].
	commit := SbomFact unknownBecause: 'The virtual machine says only the first digits of its commit'
]
