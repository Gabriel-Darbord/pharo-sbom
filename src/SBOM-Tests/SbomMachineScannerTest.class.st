"
I test which files next to the virtual machine are libraries, on the folders of each system, and that a library that does not give its version is reported without one.
"
Class {
	#name : 'SbomMachineScannerTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Machine',
	#package : 'SBOM-Tests',
	#tag : 'Machine'
}

{ #category : 'accessing' }
SbomMachineScannerTest >> defaultTimeLimit [
	"Pharo computes the hash of each native library, which takes long on a slow computer"

	^ 3 minutes
]

{ #category : 'running' }
SbomMachineScannerTest >> scanFiles: aCollection [
	"The components of a machine whose folder has these files"

	| folder |
	folder := (FileSystem memory root / 'machine') ensureCreateDirectory.
	aCollection do: [ :each |
			| file |
			file := folder resolveString: each key.
			file parent ensureCreateDirectory.
			file writeStreamDo: [ :stream | stream nextPutAll: each value ] ].
	^ (SbomMachineScanner version: 'v12.0.6-beta+0.bebdbaca8 - Commit: bebdbaca8 - Date: 2025-01-01' directory: folder) components
]

{ #category : 'tests' }
SbomMachineScannerTest >> testLibrariesOfEachSystem [

	{
		('Plugins/libodd.dylib' -> 'Plugins/libFilePlugin.dylib').
		('lib/libodd.so.1.2' -> 'lib/libPharoVMCore.so').
		('odd.dll' -> 'PharoVMCore.dll') } do: [ :files |
			| components |
			components := self scanFiles: {
					              (files key -> 'odd').
					              (files value -> 'machine') }.
			self assert: (components collect: [ :each | each kind ]) equals: #( 'virtual-machine' 'library' ).
			self assert: components last name equals: 'odd'.
			self assert: components last version isUnknown.
			self assert: components first needs asArray equals: { components last } ]
]

{ #category : 'tests' }
SbomMachineScannerTest >> testMachine [

	| machine |
	machine := (self scanFiles: #(  )) first.
	self assert: machine version value equals: 'v12.0.6-beta+0.bebdbaca8'.
	self assert: machine shortCommit equals: 'bebdbaca8'
]

{ #category : 'tests' }
SbomMachineScannerTest >> testOneFileUnderTwoNames [

	| components |
	components := self scanFiles: {
			              ('Plugins/libodd.dylib' -> 'odd').
			              ('Plugins/libodd.1.dylib' -> 'odd') }.
	self assert: components size equals: 2.
	self assert: components last files values first asArray equals: #( 'libodd.1.dylib' 'libodd.dylib' )
]

{ #category : 'tests' }
SbomMachineScannerTest >> testThisMachine [

	| image components |
	image := SbomImage new.
	components := (SbomMachineScanner version: image machineVersion directory: image machineDirectory) components.
	self assert: components first version isKnown.
	self assert: (components allButFirst allSatisfy: [ :each | each isLibrary ])
]
