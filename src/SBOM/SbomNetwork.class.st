"
I am the only object of the library that uses the network, and I do it only when somebody allowed it.

```smalltalk
| network |
network := SbomNetwork allowed.
[ (network referencesOf: origin) commitNamed: 'v1.0.0' ] ensure: [ network release ]
```

I ask as somebody unknown, without the names, passwords and keys that Iceberg or git keep. So what I can read, everybody can read: this is how a bill knows that a repository is public.

`referencesOf:` asks for the tags and branches. `historyOf:` downloads the commits into a temporary folder, which `release` deletes. I ask for each repository once.
"
Class {
	#name : 'SbomNetwork',
	#superclass : 'Object',
	#instVars : [
		'isAllowed',
		'references',
		'histories',
		'folder'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'instance creation' }
SbomNetwork class >> allowed [

	^ self new setAllowed: true
]

{ #category : 'instance creation' }
SbomNetwork class >> forbidden [
	"One that asks nobody and knows nothing"

	^ self new setAllowed: false
]

{ #category : 'private' }
SbomNetwork >> askReferencesOf: anOrigin [

	^ (self get: anOrigin repositoryUrl , '.git/info/refs?service=git-upload-pack') ifNotNil: [ :contents |
			  [ SbomReferences fromPackets: contents utf8Decoded ]
				  on: Error
				  do: [ nil ] ]
]

{ #category : 'testing' }
SbomNetwork >> canAsk: anOrigin [

	^ isAllowed and: [ anOrigin isNotNil and: [ anOrigin isGit ] ]
]

{ #category : 'accessing' }
SbomNetwork >> commitOf: anOrigin [
	"The commit that the tag, the branch or the commit of anOrigin names now. Without any, it is the one of the main branch."

	| reference references name |
	anOrigin isGit ifFalse: [ ^ SbomFact unknownBecause: 'The project is not in a git repository on a server' ].
	reference := anOrigin reference.
	(reference isNotNil and: [ SbomCommit isCommitId: reference ]) ifTrue: [
		^ SbomFact read: reference from: 'The address names the commit' ].
	references := (self referencesOf: anOrigin) ifNil: [ ^ SbomFact unknownBecause: self silence ].
	name := reference ifNil: [ references headBranch ].
	name ifNil: [ ^ SbomFact unknownBecause: 'The server does not say which branch is the main one' ].
	^ (references commitNamed: name)
		  ifNil: [ self commitWithDigits: name in: anOrigin ]
		  ifNotNil: [ :commit | SbomFact compute: commit from: 'The server says that ' , name , ' names this commit now' ]
]

{ #category : 'private' }
SbomNetwork >> commitWithDigits: aString in: anOrigin [
	"An address can name a commit by its first digits"

	| found |
	(aString size >= 7 and: [ aString allSatisfy: [ :each | '0123456789abcdef' includes: each ] ]) ifTrue: [
		found := (self historyOf: anOrigin) ifNotNil: [ :history | history commitNamed: aString ] ].
	^ found
		  ifNil: [ SbomFact unknownBecause: 'The server has no single tag or branch of the name that was asked for' ]
		  ifNotNil: [ :commit | SbomFact read: commit id from: 'The address names the commit by its first digits' ]
]

{ #category : 'private' }
SbomNetwork >> downloadHistoryOf: anOrigin [

	^ [ SbomHistory download: anOrigin repositoryUrl , '.git' into: self folder / (histories size + 1) asString ]
		  on: Error
		  do: [ nil ]
]

{ #category : 'private' }
SbomNetwork >> folder [

	^ folder ifNil: [ folder := (FileLocator temp asFileReference / ('sbom-' , UUID new asString)) ensureCreateDirectory ]
]

{ #category : 'accessing' }
SbomNetwork >> get: aUrl [
	"The bytes at a public address, or nil"

	| client |
	isAllowed ifFalse: [ ^ nil ].
	client := ZnClient new.
	^ [
		  [
			  | contents |
			  contents := client
				              timeout: 30;
				              numberOfRetries: 1;
				              url: aUrl;
				              get.
			  client isSuccess ifTrue: [
					  contents isString
						  ifTrue: [ contents utf8Encoded ]
						  ifFalse: [ contents ] ] ]
			  on: Error
			  do: [ nil ] ] ensure: [ client close ]
]

{ #category : 'accessing' }
SbomNetwork >> historyOf: anOrigin [
	"The commits of the repository, or nil when they cannot be downloaded"

	(self referencesOf: anOrigin) ifNil: [ ^ nil ].
	^ histories at: anOrigin key ifAbsentPut: [ self downloadHistoryOf: anOrigin ]
]

{ #category : 'initialization' }
SbomNetwork >> initialize [

	super initialize.
	references := Dictionary new.
	histories := Dictionary new
]

{ #category : 'testing' }
SbomNetwork >> isAllowed [

	^ isAllowed
]

{ #category : 'accessing' }
SbomNetwork >> referencesOf: anOrigin [
	"What the server says of its tags and branches, or nil when it did not answer, or does not show the repository to everybody"

	(self canAsk: anOrigin) ifFalse: [ ^ nil ].
	^ references at: anOrigin key ifAbsentPut: [ self askReferencesOf: anOrigin ]
]

{ #category : 'releasing' }
SbomNetwork >> release [
	"Delete what was downloaded"

	histories do: [ :each | each ifNotNil: [ each release ] ].
	histories := Dictionary new.
	folder ifNotNil: [ folder ensureDeleteAll ].
	folder := nil
]

{ #category : 'initialization' }
SbomNetwork >> setAllowed: aBoolean [

	isAllowed := aBoolean
]

{ #category : 'accessing' }
SbomNetwork >> silence [
	"Why a server told nothing"

	^ isAllowed
		  ifTrue: [ 'The server did not show the repository to somebody it does not know' ]
		  ifFalse: [ 'Nobody allowed the network, so the server was not asked' ]
]
