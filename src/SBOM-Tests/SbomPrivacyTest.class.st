"
I test which projects a bill may name, and that all others get an alias.
"
Class {
	#name : 'SbomPrivacyTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Details',
	#package : 'SBOM-Tests',
	#tag : 'Details'
}

{ #category : 'running' }
SbomPrivacyTest >> projectAt: anAddress [

	| origin |
	origin := SbomOrigin fromAddress: anAddress.
	^ SbomProject new
		  name: origin name;
		  provenance: (SbomFact read: origin from: 'A test');
		  yourself
]

{ #category : 'tests' }
SbomPrivacyTest >> testDownloadOfARepositoryThatIsPrivateNow [
	"Everybody could read it on the day of the load. The server says what is true now."

	| project package |
	project := self projectAt: 'github://owner/tool:v1/src'.
	package := SbomPackage named: 'Tool'.
	package
		origins: { project origin };
		loadedAt: DateAndTime now.
	project addPackage: package.
	(SbomPrivacy network: SbomFakeNetwork new) protect: { project }.
	self assert: project isHidden
]

{ #category : 'tests' }
SbomPrivacyTest >> testDownloadWithoutAPassword [
	"Monticello dates what it loads, and Iceberg does not"

	| project package |
	project := self projectAt: 'github://owner/tool:v1/src'.
	package := SbomPackage named: 'Tool'.
	package origins: { project origin }.
	project addPackage: package.
	self assert: ((SbomPrivacy network: SbomNetwork forbidden) publicityOf: project) isUnknown.
	package loadedAt: DateAndTime now.
	self assert: ((SbomPrivacy network: SbomNetwork forbidden) publicityOf: project) value
]

{ #category : 'tests' }
SbomPrivacyTest >> testRepositoryOfPharo [

	| project |
	project := self projectAt: 'https://github.com/pharo-spec/Spec.git'.
	(SbomPrivacy network: SbomNetwork forbidden) protect: { project }.
	self deny: project isHidden
]

{ #category : 'tests' }
SbomPrivacyTest >> testRepositoryOfThisLibrary [
	"The document names it as the tool, so to hide the project would refuse every document"

	| project |
	project := self projectAt: 'github://Gabriel-Darbord/pharo-sbom:main/src'.
	(SbomPrivacy network: SbomNetwork forbidden) protect: { project }.
	self deny: project isHidden
]

{ #category : 'tests' }
SbomPrivacyTest >> testRepositoryThatTheServerHides [

	| shown hidden other |
	shown := self projectAt: 'https://gitlab.com/owner/shown.git'.
	hidden := self projectAt: 'https://gitlab.com/owner/hidden.git'.
	other := self projectAt: 'https://gitlab.com/owner/other.git'.
	(SbomPrivacy network: (SbomFakeNetwork new at: 'https://gitlab.com/owner/shown' references: #(  ) history: nil)) protect: {
			shown.
			hidden.
			other }.
	self deny: shown isHidden.
	self assert: shown displayName equals: 'shown'.
	self assert: hidden displayName equals: 'private-project-1'.
	self assert: other displayName equals: 'private-project-2'.
	self assert: hidden packageUrl isNil.
	self assert: (hidden gaps includesKey: 'origin')
]

{ #category : 'tests' }
SbomPrivacyTest >> testTwoProjectsOfOneRepository [
	"What shows one of them to be public shows it for both"

	| one other |
	one := self projectAt: 'https://github.com/owner/tool.git'.
	other := self projectAt: 'https://github.com/owner/tool.git'.
	one publicity: (SbomFact read: true from: 'A test').
	(SbomPrivacy network: SbomNetwork forbidden) protect: {
			one.
			other }.
	self deny: other isHidden
]
