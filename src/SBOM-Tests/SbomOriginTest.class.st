"
I test that SbomOrigin reads the addresses of Metacello and git, and keeps nothing private of them.
"
Class {
	#name : 'SbomOriginTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Model',
	#package : 'SBOM-Tests',
	#tag : 'Model'
}

{ #category : 'running' }
SbomOriginTest >> assert: anAddress reads: anArray [
	"anArray holds the host, path, reference and folder expected"

	| origin |
	origin := SbomOrigin fromAddress: anAddress.
	self
		assert: {
				origin host.
				origin path.
				origin reference.
				origin directory }
		equals: anArray
]

{ #category : 'tests' }
SbomOriginTest >> testFolders [

	#( '/home/ann/tool/src' 'tonel:///home/ann/tool/src' 'gitlocal:///home/ann/tool/src' 'filetree:///home/ann/tool'
	   'C:\Users\ann' ) do: [ :each |
			| origin |
			origin := SbomOrigin fromAddress: each.
			self assert: origin isDisk.
			self assert: origin repositoryUrl isNil.
			self assert: (origin packageUrlAt: nil) isNil ].
	self assert: (SbomOrigin fromAddress: 'tonel:///home/ann') location equals: '/home/ann'
]

{ #category : 'tests' }
SbomOriginTest >> testGitHub [

	self assert: 'github://pharo-spec/Spec:v2.0.7/src' reads: #( 'github.com' 'pharo-spec/Spec' 'v2.0.7' 'src' ).
	self assert: 'github://pharo-vcs/iceberg:v2.5.2' reads: #( 'github.com' 'pharo-vcs/iceberg' 'v2.5.2' '' ).
	self assert: 'github://pharo-spec/Spec' reads: #( 'github.com' 'pharo-spec/Spec' nil '' ).
	self assert: 'github://pharo-spec/Spec/a/b/' reads: #( 'github.com' 'pharo-spec/Spec' nil 'a/b' )
]

{ #category : 'tests' }
SbomOriginTest >> testGitRemotes [

	self assert: 'git@github.com:acme/tool.git' reads: #( 'github.com' 'acme/tool' nil '' ).
	self assert: 'ssh://git@ssh.acme.org:443/team/sub/tool.git' reads: #( 'ssh.acme.org' 'team/sub/tool' nil '' ).
	self assert: 'https://github.com/acme/tool' reads: #( 'github.com' 'acme/tool' nil '' )
]

{ #category : 'tests' }
SbomOriginTest >> testHostedServer [

	self assert: 'gitlab://git.acme.org:2222:team/tool:main/src' reads: #( 'git.acme.org' 'team/tool' 'main' 'src' ).
	self assert: 'gitlab://git.acme.org:team/tool' reads: #( 'git.acme.org' 'team/tool' nil '' )
]

{ #category : 'tests' }
SbomOriginTest >> testOtherAddresses [

	self assert: (SbomOrigin fromAddress: 'http://smalltalkhub.com/mc/Pharo/Tool/main') isWeb.
	self assert: (SbomOrigin fromAddress: 'pharo://') isPharo.
	#( '' 'dictionary://Metacello' 'nothing' 'github://alone' ) do: [ :each |
		self assert: (SbomOrigin fromAddress: each) key equals: 'other' ]
]

{ #category : 'tests' }
SbomOriginTest >> testPackageUrl [

	self
		assert: ((SbomOrigin fromAddress: 'github://pharo-spec/Spec:v2/src') packageUrlAt: 'abc') asString
		equals: 'pkg:github/pharo-spec/spec@abc'.
	self
		assert: ((SbomOrigin fromAddress: 'gitlab://git.acme.org:Team/Tool') packageUrlAt: nil) asString
		equals: 'pkg:git/git.acme.org/Team/Tool'
]

{ #category : 'tests' }
SbomOriginTest >> testPasswordIsForgotten [

	#( 'https://ann:secret@github.com/acme/tool.git' 'github://ann:secret@acme/tool:v1/src' 'http://ann:secret@files.acme.org/repo?token=secret'
	   'https://ann:s@cret@acme.org/tool.git' ) do: [ :each |
			| origin |
			origin := SbomOrigin fromAddress: each.
			1 to: SbomOrigin instSize do: [ :index |
					self deny: ((origin instVarAt: index) asString includesSubstring: 'cret').
					self deny: ((origin instVarAt: index) asString includesSubstring: 'ann') ] ]
]

{ #category : 'tests' }
SbomOriginTest >> testSameRepository [

	self
		assert: (SbomOrigin fromAddress: 'github://Acme/Tool:v1/src') key
		equals: (SbomOrigin fromAddress: 'git@github.com:acme/tool.git') key
]

{ #category : 'tests' }
SbomOriginTest >> testVersionWithASlash [

	self assert: 'github://acme/tool:feature\/one/src/x' reads: #( 'github.com' 'acme/tool' 'feature/one' 'src/x' )
]
