"
I test that the code of a package compares equal exactly when it is the same code.
"
Class {
	#name : 'SbomCodeTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Commits',
	#package : 'SBOM-Tests',
	#tag : 'Commits'
}

{ #category : 'running' }
SbomCodeTest >> classDefinition: aName under: aSuperclassName [

	| folder reader |
	folder := (FileSystem memory root / 'Tool') ensureCreateDirectory.
	folder / 'package.st' writeStreamDo: [ :stream | stream nextPutAll: 'Package { #name : ''Tool'' }' ].
	folder / (aName , '.class.st') writeStreamDo: [ :stream |
			stream nextPutAll: (('Class {
	#name : ''NAME'',
	#superclass : ''SUPERCLASS'',
	#category : ''Tool'',
	#package : ''Tool''
}
' copyReplaceAll: 'NAME' with: aName) copyReplaceAll: 'SUPERCLASS' with: aSuperclassName) ].
	reader := TonelReader on: folder parent fileName: 'Tool'.
	reader loadDefinitions.
	^ reader definitions detect: [ :each | each isClassDefinition ]
]

{ #category : 'running' }
SbomCodeTest >> load: aCode in: names [
	"What an image that has the classes of these names makes of aCode"

	^ aCode asLoadedWith: [ :name | (names includes: name) ifTrue: [ name ] ]
]

{ #category : 'running' }
SbomCodeTest >> method: aSource in: aClassName protocol: aProtocol [

	^ MCMethodDefinition
		  className: aClassName
		  classIsMeta: false
		  selector: (OCParser parseMethod: aSource) selector
		  category: aProtocol
		  timeStamp: ''
		  source: aSource
]

{ #category : 'tests' }
SbomCodeTest >> testClassThatHasANewName [

	| old new |
	old := SbomCode ofDefinitions: {
			       (self method: 'tool ^ 1' in: 'OldParser' protocol: '*Tool').
			       (self classDefinition: 'Tool' under: 'OldParser') }.
	new := SbomCode ofDefinitions: {
			       (self method: 'tool ^ 1' in: 'Parser' protocol: '*Tool').
			       (self classDefinition: 'Tool' under: 'Parser') }.
	self deny: old equals: new.
	self
		assert: (old asLoadedWith: [ :name |
					 name = 'OldParser'
						 ifTrue: [ 'Parser' ]
						 ifFalse: [ name ] ])
		equals: new
]

{ #category : 'tests' }
SbomCodeTest >> testLineEndingsDoNotCount [

	| one other |
	one := SbomCode ofDefinitions: { (self method: 'tool' , String cr , '^ 1' in: 'Tool' protocol: 'accessing') }.
	other := SbomCode ofDefinitions: { (self method: 'tool' , String crlf , '^ 1 ' in: 'Tool' protocol: 'accessing ') }.
	self assert: one equals: other.
	self assert: one sha256 equals: other sha256
]

{ #category : 'tests' }
SbomCodeTest >> testLoadedPackage [

	self assert: (SbomCode ofLoadedPackage: 'SBOM') equals: (SbomCode ofLoadedPackage: 'SBOM').
	self deny: (SbomCode ofLoadedPackage: 'SBOM') equals: (SbomCode ofLoadedPackage: 'SBOM-Tests').
	self assert: (SbomCode ofLoadedPackage: 'SBOM') sha256 size equals: 64
]

{ #category : 'tests' }
SbomCodeTest >> testOrderDoesNotCount [

	| one other |
	one := self method: 'tool ^ 1' in: 'Tool' protocol: 'accessing'.
	other := self method: 'made ^ 1' in: 'Tool' protocol: 'accessing'.
	self
		assert: (SbomCode ofDefinitions: {
					 one.
					 other })
		equals: (SbomCode ofDefinitions: {
					 other.
					 one })
]

{ #category : 'tests' }
SbomCodeTest >> testSourceAndProtocolCount [

	| codes |
	codes := {
		         (self method: 'tool ^ 1' in: 'Tool' protocol: 'accessing').
		         (self method: 'tool ^ 2' in: 'Tool' protocol: 'accessing').
		         (self method: 'tool ^ 1' in: 'Tool' protocol: 'testing').
		         (self method: 'tool ^ 1' in: 'Other' protocol: 'accessing') } collect: [ :each |
		         (SbomCode ofDefinitions: { each }) sha256 ].
	self assert: codes asSet size equals: 4
]

{ #category : 'tests' }
SbomCodeTest >> testWithoutWhatALoadLeavesOut [
	"A class goes only when its superclass is missing too"

	| method code |
	method := self method: 'tool ^ 1' in: 'Tool' protocol: 'accessing'.
	code := SbomCode ofDefinitions: {
			        method.
			        (self classDefinition: 'Tool' under: 'Missing').
			        (self classDefinition: 'Other' under: 'Object').
			        (self method: 'tool ^ 1' in: 'Absent' protocol: '*Tool') }.
	self assert: (self load: code in: #( 'Object' 'Other' )) size equals: 1.
	self assert: (self load: code in: #( 'Object' )) size equals: 1.
	self assert: (self load: code in: #( 'Object' 'Other' 'Missing' 'Tool' 'Absent' )) equals: code
]
