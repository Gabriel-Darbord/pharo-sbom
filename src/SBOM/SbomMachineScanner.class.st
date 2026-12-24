"
I find the virtual machine and the native libraries that come with it, from the folder it was started in.

```smalltalk
(SbomMachineScanner version: Smalltalk vm interpreterSourceVersion directory: Smalltalk vm directory asFileReference) components
```

The files of the plugins belong to the virtual machine itself, so they are not components. A link to a file is not a second file. A library that Pharo loads from the system, outside the folder of the machine, is not listed: it does not come with Pharo.
"
Class {
	#name : 'SbomMachineScanner',
	#superclass : 'Object',
	#instVars : [
		'text',
		'directory'
	],
	#category : 'SBOM-Machine',
	#package : 'SBOM',
	#tag : 'Machine'
}

{ #category : 'instance creation' }
SbomMachineScanner class >> version: aString directory: aFileReference [

	^ self new setText: aString directory: aFileReference
]

{ #category : 'accessing' }
SbomMachineScanner >> components [
	"The virtual machine, then its libraries by name"

	| machine libraries |
	machine := SbomMachine new text: text.
	libraries := self libraries.
	libraries do: [ :each | machine addNeed: each ].
	^ { machine } , libraries
]

{ #category : 'private' }
SbomMachineScanner >> files [
	"The files of libraries next to the machine, sorted by name"

	| files |
	files := OrderedCollection new.
	self folders
		select: [ :each | each exists ]
		thenDo: [ :folder |
		files addAll: (folder files select: [ :each | (self isLibrary: each basename) and: [ each isSymlink not ] ]) ].
	^ files sorted: [ :one :other | one basename <= other basename ]
]

{ #category : 'private' }
SbomMachineScanner >> folders [
	"Each system puts the libraries in another folder"

	^ {
		  directory.
		  (directory / 'lib').
		  (directory / 'Plugins').
		  (directory / 'Pharo.app' / 'Contents' / 'MacOS' / 'Plugins') }
]

{ #category : 'testing' }
SbomMachineScanner >> isLibrary: aFileName [
	"Whether the file is a library that does not belong to the machine itself"

	| base |
	((aFileName endsWith: '.dylib') or: [
		 (aFileName endsWith: '.dll') or: [ (aFileName endsWith: '.so') or: [ aFileName includesSubstring: '.so.' ] ] ]) ifFalse: [
		^ false ].
	base := SbomKnownLibrary baseNameOf: aFileName.
	^ (base endsWith: 'Plugin') not and: [ (self machineFiles includes: base) not ]
]

{ #category : 'private' }
SbomMachineScanner >> libraries [
	"Some folders hold the same file under several names. I ask it once: the system would load each copy as another library."

	| byHash libraries |
	byHash := OrderedDictionary new.
	self files do: [ :file |
			| hash |
			hash := (SHA256 hashMessage: (file binaryReadStreamDo: [ :stream | stream upToEnd ])) hex.
			(byHash at: hash ifAbsentPut: [ OrderedCollection new ]) add: file ].
	libraries := OrderedDictionary new.
	byHash keysAndValuesDo: [ :hash :files |
			| library key |
			library := self libraryOf: files first hash: hash.
			key := library name -> (library version value ifNil: [ hash ]).
			library := libraries at: key ifAbsentPut: [ library ].
			files do: [ :each | library addFile: each basename hash: hash ] ].
	^ libraries values asArray sorted: [ :one :other | one reference <= other reference ]
]

{ #category : 'private' }
SbomMachineScanner >> libraryOf: aFile hash: aString [

	| known |
	known := (SbomKnownLibrary forFile: aFile basename) ifNil: [
			         ^ SbomLibrary new
				           name: (SbomKnownLibrary baseNameOf: aFile basename);
				           version: (SbomFact unknownBecause: 'Nothing is known of how this library gives its version');
				           yourself ].
	^ SbomLibrary new
		  name: known name;
		  version: (known versionOf: aFile fullName);
		  cpe: known cpe;
		  yourself
]

{ #category : 'accessing' }
SbomMachineScanner >> machineFiles [
	"The files built with the machine whose name does not end with Plugin"

	^ #( 'PharoVMCore' 'DSAPrims' 'LargeIntegers' 'SqueakSSL' 'TestLibrary' )
]

{ #category : 'initialization' }
SbomMachineScanner >> setText: aString directory: aFileReference [

	text := aString.
	directory := aFileReference
]
