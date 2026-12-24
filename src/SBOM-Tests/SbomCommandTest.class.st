"
I run the command on a planted project, as the command line does, and test its exit status and what it writes.
"
Class {
	#name : 'SbomCommandTest',
	#superclass : 'TestCase',
	#instVars : [
		'planted',
		'output',
		'errors'
	],
	#category : 'SBOM-Tests-Command',
	#package : 'SBOM-Tests',
	#tag : 'Command'
}

{ #category : 'running' }
SbomCommandTest >> setUp [

	super setUp.
	planted := SbomPlantedRepository new.
	planted cloneOf: 'https://github.com/owner/tool.git'.
	planted commit: (planted baseline: 'Tool' body: 'spec package: ''Tool-Core''') , (planted package: 'Tool-Core' method: '^ 1')
]

{ #category : 'running' }
SbomCommandTest >> statusOf: aCollection [
	"Run the command with these words after `sbom` on the planted project, and answer its exit status"

	| context |
	context := ClapContext withAll: { SbomCommand commandSpecification }.
	context
		setStdio: ClapPluggableStdio onByteArrays;
		arguments: {
				'sbom'.
				'--folder'.
				planted folder pathString } , aCollection;
		executeToExit: [ :exit | exit ].
	output := context binaryStdout contents utf8Decoded.
	errors := context binaryStderr contents utf8Decoded.
	^ context exitStatus
]

{ #category : 'running' }
SbomCommandTest >> tearDown [

	planted delete.
	super tearDown
]

{ #category : 'tests' }
SbomCommandTest >> testAccept [

	self assert: (self statusOf: #( '--accept' 'other,private-project-1' )) equals: 0
]

{ #category : 'tests' }
SbomCommandTest >> testCompare [

	| file |
	file := planted folder / 'bom.json'.
	self statusOf: {
			'--show-private'.
			'--output'.
			file pathString }.
	planted commit: (planted package: 'Tool-Core' method: '^ 2').
	self statusOf: {
			'--show-private'.
			'--compare'.
			file pathString }.
	self assert: (errors includesSubstring: '~ owner/tool version: ')
]

{ #category : 'tests' }
SbomCommandTest >> testComplete [

	self assert: (self statusOf: #( '--show-private' )) equals: 0.
	self assert: (SbomDocument fromJson: output) subject name equals: 'tool'
]

{ #category : 'tests' }
SbomCommandTest >> testErrors [

	self assert: (self statusOf: #( '--format' '9' )) equals: 1.
	self assertEmpty: output.
	self assert: (self statusOf: #( '--pharo' 'x' )) equals: 1.
	self assert: (self statusOf: #( '--no-such-option' )) equals: 1
]

{ #category : 'tests' }
SbomCommandTest >> testFormatAndOutput [

	| file |
	file := planted folder / 'bom.json'.
	self
		assert: (self statusOf: {
					 '--show-private'.
					 '--format'.
					 '1.5'.
					 '--output'.
					 file pathString })
		equals: 0.
	self assertEmpty: output.
	self assert: (SbomDocument fromFile: file) specVersion equals: '1.5'
]

{ #category : 'tests' }
SbomCommandTest >> testLicences [

	self assert: (self statusOf: #( '--show-private' '--licences' )) equals: 2.
	self assert: (errors includesSubstring: 'licence: The project has no licence file')
]

{ #category : 'tests' }
SbomCommandTest >> testSomethingUnknown [
	"Without the network nothing shows that the repository is public"

	self assert: (self statusOf: #(  )) equals: 2.
	self assert: (SbomDocument fromJson: output) subject name equals: 'private-project-1'.
	self assert: (errors includesSubstring: 'private-project-1').
	self assert: (errors includesSubstring: 'origin: Nothing shows')
]
