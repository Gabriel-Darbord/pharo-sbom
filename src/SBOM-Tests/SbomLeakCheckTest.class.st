"
I plant private things in texts, and test that each one is found and that public texts pass.
"
Class {
	#name : 'SbomLeakCheckTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-CycloneDX',
	#package : 'SBOM-Tests',
	#tag : 'CycloneDX'
}

{ #category : 'tests' }
SbomLeakCheckTest >> assertLeakIn: aString [

	self assert: (SbomLeakCheck new leakIn: aString) isNotNil description: aString
]

{ #category : 'tests' }
SbomLeakCheckTest >> denyLeakIn: aString [

	self assert: (SbomLeakCheck new leakIn: aString) equals: nil
]

{ #category : 'tests' }
SbomLeakCheckTest >> testAddressesAreNoFolders [

	self denyLeakIn: 'https://github.com/home/tool'.
	self denyLeakIn: 'pkg:github/users/tool@v1'.
	self denyLeakIn: 'swh:1:rev:0123'
]

{ #category : 'tests' }
SbomLeakCheckTest >> testClean [

	self assert: (SbomLeakCheck new clean: 'The server says so') equals: 'The server says so'.
	self deny: ((SbomLeakCheck new clean: 'read /Users/somebody/tool') includesSubstring: 'somebody')
]

{ #category : 'tests' }
SbomLeakCheckTest >> testFolders [

	self assertLeakIn: '/Users/somebody/tool'.
	self assertLeakIn: 'loaded from /home/somebody'.
	self assertLeakIn: 'C:\Users\somebody\tool'.
	self assertLeakIn: 'file:///srv/tool'.
	self assertLeakIn: 'in ' , (FileLocator imageDirectory asFileReference / 'Pharo.image') pathString
]

{ #category : 'tests' }
SbomLeakCheckTest >> testHiddenProject [
	"Its address and its baselines name it. A project with a longer name is another one."

	| project check |
	project := SbomProject new.
	project
		name: 'Tool';
		provenance: (SbomFact read: (SbomOrigin fromAddress: 'github://owner/Tool') from: 'A test');
		alias: 'private-project-1';
		addPackage: (SbomPackage named: 'BaselineOfTool').
	check := SbomLeakCheck for: (SbomBill new components: { project }).
	self assert: (check leakIn: 'https://github.com/owner/tool') isNotNil.
	self assert: (check leakIn: 'Two repositories offer BaselineOfTool') isNotNil.
	self assert: (check leakIn: 'https://github.com/owner/toolbox') isNil.
	self assert: (check leakIn: 'A tool') isNil
]

{ #category : 'tests' }
SbomLeakCheckTest >> testHiddenProjectWithoutPackages [
	"Nobody could read its baseline, and the name of the baseline is known all the same"

	| project check |
	project := SbomProject new.
	project
		name: 'Tool';
		alias: 'private-project-1';
		addBaselineName: 'Tool'.
	check := SbomLeakCheck for: (SbomBill new components: { project }).
	self assert: (check leakIn: 'BaselineOfTool was not read') isNotNil
]

{ #category : 'tests' }
SbomLeakCheckTest >> testPlantedLeak [
	"The message says where, and does not repeat what it found"

	| document |
	document := SbomDocument fromJson:
		            '{"bomFormat":"CycloneDX","components":[{"name":"a"},{"name":"b","properties":[{"value":"/Users/somebody"}]}]}'.
	[
		SbomLeakCheck new check: document.
		self fail ]
		on: SbomError
		do: [ :error |
				self assert: (error messageText includesSubstring: '/components/2/properties/1/value').
				self deny: (error messageText includesSubstring: 'somebody') ]
]

{ #category : 'tests' }
SbomLeakCheckTest >> testUserInAnAddress [

	self assertLeakIn: 'https://somebody:secret@example.org/owner/tool'.
	self assertLeakIn: 'see ssh://git@example.org/owner/tool'.
	self denyLeakIn: 'https://example.org/owner/tool@v1'
]
