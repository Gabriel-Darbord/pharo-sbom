"
I decide which projects a bill may name. A repository is public when one of these is true:
- the build of Pharo loads it. `SbomPrivacy class>>#repositoriesOfPharo` lists them;
- it is the repository of this library, which each bill names as its tool;
- its server shows it to somebody it does not know;
- the network is not allowed, and Monticello downloaded it from GitHub, which it does without a name or a password. This says that it was public on the day of the load. When the server can be asked, only its answer counts, because the repository can be private now.

For anything else I do not know, so I am careful: I give the project an alias, such as `private-project-1`. A bill then holds neither its name, nor its address, nor its commit, nor the names of its packages.

```smalltalk
(SbomPrivacy network: SbomNetwork allowed) protect: projects
```
"
Class {
	#name : 'SbomPrivacy',
	#superclass : 'Object',
	#instVars : [
		'network'
	],
	#category : 'SBOM-Details',
	#package : 'SBOM',
	#tag : 'Details'
}

{ #category : 'instance creation' }
SbomPrivacy class >> network: aNetwork [

	^ self new setNetwork: aNetwork
]

{ #category : 'accessing' }
SbomPrivacy class >> repositoriesOfPharo [
	"What the builds of Pharo 13, 14 and 15 load. These are public, and an image can hold them at a commit that no server was asked about."

	^ #( 'pharo-ai/graph-algorithms' 'pharo-contributions/athens-svg' 'pharo-contributions/geometry' 'pharo-graphics/numericscales'
	     'pharo-graphics/rtree' 'pharo-graphics/roassal' 'pharo-graphics/roassallayouts' 'pharo-project/pharo' 'pharo-spec/newtools' 'pharo-spec/newtools-documentbrowser'
	     'pharo-spec/scriptabledebugger' 'pharo-spec/spec' 'pharo-vcs/iceberg' 'pharo-vcs/libgit2-pharo-bindings'
	     'pharo-vcs/tonel' 'pillar-markup/microdown' ) collect: [ :each | 'github.com/' , each ] as: Set
]

{ #category : 'accessing' }
SbomPrivacy >> judge: projects [
	"Say of each project whether everybody can read it. What is known of a repository is true of each of its projects."

	| public |
	projects reject: [ :each | each publicity isKnown ] thenDo: [ :each | each publicity: (self publicityOf: each) ].
	public := Dictionary new.
	projects
		select: [ :each | each publicity isKnown and: [ each origin isNotNil ] ]
		thenDo: [ :each | public at: each origin key put: each publicity ].
	projects
		reject: [ :each | each origin isNil ]
		thenDo: [ :each | public at: each origin key ifPresent: [ :fact | each publicity: fact ] ]
]

{ #category : 'accessing' }
SbomPrivacy >> protect: projects [
	"Give an alias to each project that nothing shows to be public"

	| count |
	self judge: projects.
	count := 0.
	projects
		reject: [ :each | each publicity isKnown ]
		thenDo: [ :each | each alias: 'private-project-' , (count := count + 1) asString ]
]

{ #category : 'accessing' }
SbomPrivacy >> publicityOf: aProject [
	"The server says what is true now. An old download counts only when nobody may ask the server."

	aProject provenance isUnknown ifTrue: [ ^ aProject provenance ].
	(self class repositoriesOfPharo includes: aProject origin key) ifTrue: [
		^ SbomFact read: true from: 'The build of Pharo loads this repository' ].
	aProject origin key = (SbomOrigin fromAddress: Sbom repositoryUrl) key ifTrue: [
		^ SbomFact read: true from: 'This is the library that made the bill' ].
	(network referencesOf: aProject origin) ifNotNil: [ ^ SbomFact read: true from: 'The server shows the repository to everybody' ].
	(network isAllowed not and: [ self wasDownloaded: aProject ]) ifTrue: [
		^ SbomFact compute: true from: 'Monticello downloaded the project from GitHub without a name or a password' ].
	^ SbomFact unknownBecause: 'Nothing shows that the repository is public. ' , network silence
]

{ #category : 'initialization' }
SbomPrivacy >> setNetwork: aNetwork [

	network := aNetwork
]

{ #category : 'testing' }
SbomPrivacy >> wasDownloaded: aProject [
	"Monticello dates the packages it loads, and Iceberg does not. A project of a baseline was not loaded."

	^ aProject origin isGitHub and: [
			  aProject packages isNotEmpty and: [
					  aProject packages allSatisfy: [ :each |
						  each loadedAt isNotNil and: [ each origins anySatisfy: [ :origin | aProject isAt: origin ] ] ] ] ]
]
