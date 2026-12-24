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
