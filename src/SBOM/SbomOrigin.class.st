"
I am the place some code comes from, read from the address Metacello or git uses.

```smalltalk
(SbomOrigin fromAddress: 'github://pharo-spec/Spec:v2.0.7/src') repositoryUrl. ""'https://github.com/pharo-spec/Spec'""
(SbomOrigin fromAddress: 'git@gitlab.com:group/project.git') path. ""'group/project'""
```

My kind is one of:
- `#git`: a repository on a server, with its host, its path, and the tag or branch asked for;
- `#web`: a file repository read through HTTP;
- `#disk`: a folder of a computer. Only `location` holds the path, and it is never written in a bill;
- `#pharo`: the repository of Pharo itself;
- `#other`: an address I cannot read.

I forget the user name and the password of an address when I read it.
"
Class {
	#name : 'SbomOrigin',
	#superclass : 'Object',
	#instVars : [
		'kind',
		'host',
		'path',
		'reference',
		'directory',
		'location'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'private' }
SbomOrigin class >> defaultHosts [

	^ Dictionary newFromPairs: #( 'github' 'github.com' 'gitlab' 'gitlab.com' 'bitbucket' 'bitbucket.org' )
]

{ #category : 'instance creation' }
SbomOrigin class >> disk: aPath [

	^ self new
		  setKind: #disk host: nil path: nil;
		  location: aPath
]

{ #category : 'private' }
SbomOrigin class >> endOfVersionIn: aString from: start [
	"The index of the first slash that is not escaped, or one past the end"

	start to: aString size do: [ :index | ((aString at: index) = $/ and: [ (aString at: index - 1) ~= $\ ]) ifTrue: [ ^ index ] ].
	^ aString size + 1
]

{ #category : 'instance creation' }
SbomOrigin class >> fromAddress: aString [
	"The origin behind an address of Metacello, Monticello or git"

	| address scheme rest |
	address := aString asString trimBoth.
	address = 'pharo://' ifTrue: [ ^ self pharo ].
	scheme := address copyFrom: 1 to: ((address indexOfSubCollection: '://') - 1 max: 0).
	scheme isEmpty ifTrue: [ ^ self fromPlainAddress: address ].
	rest := address allButFirst: scheme size + 3.
	^ (self defaultHosts at: scheme asLowercase ifPresent: [ :host | self fromMetacello: rest host: host ]) ifNil: [
		  self fromUrl: rest scheme: scheme asLowercase ]
]

{ #category : 'private' }
SbomOrigin class >> fromMetacello: aString host: aHost [
	"`[host:[port:]]owner/project[:version][/folder]`, where a slash inside the version is written \/"

	| rest parts host slash colon project version |
	rest := aString.
	slash := rest indexOf: $/ ifAbsent: [ ^ self other ].
	((rest first: slash) includes: $@) ifTrue: [
			rest := rest allButFirst: ((rest first: slash) lastIndexOf: $@).
			slash := rest indexOf: $/ ].
	parts := (rest first: slash - 1) splitOn: $:.
	host := aHost.
	parts size > 1 ifTrue: [
			host := parts first.
			rest := parts last , (rest allButFirst: slash - 1).
			slash := rest indexOf: $/ ].
	colon := rest indexOf: $:.
	slash := rest indexOf: $/ startingAt: slash + 1 ifAbsent: [ rest size + 1 ].
	project := rest first: slash - 1.
	(colon > 0 and: [ colon < slash ]) ifTrue: [
			project := rest first: colon - 1.
			slash := self endOfVersionIn: rest from: colon + 1.
			version := (rest copyFrom: colon + 1 to: slash - 1) copyWithout: $\ ].
	^ (self gitHost: host path: project)
		  reference: version;
		  directory: (rest allButFirst: (slash min: rest size))
]

{ #category : 'private' }
SbomOrigin class >> fromPlainAddress: aString [
	"An address without a scheme: a folder, or what git calls the scp form, user@host:path"

	| colon |
	aString size < 2 ifTrue: [ ^ self other ].
	(aString first = $/ or: [ aString second = $: ]) ifTrue: [ ^ self disk: aString ].
	colon := aString indexOf: $:.
	^ (colon > 0 and: [ (aString first: colon - 1) includes: $@ ])
		  ifTrue: [ self gitHost: ((aString first: colon - 1) splitOn: $@) last path: (aString allButFirst: colon) ]
		  ifFalse: [ self other ]
]

{ #category : 'private' }
SbomOrigin class >> fromUrl: aString scheme: aScheme [
	"An address of git or of a file repository. What stands before @ in its host is a user name, perhaps with a password. A port matters for the web only: a page at another port is another page."

	| slash host path |
	(#( 'file' 'tonel' 'filetree' 'gitlocal' 'gitfiletree' 'directory' ) includes: aScheme) ifTrue: [ ^ self disk: aString ].
	slash := aString indexOf: $/ ifAbsent: [ aString size + 1 ].
	host := ((aString first: slash - 1) splitOn: $@) last.
	(#( 'http' 'https' ) includes: aScheme) ifFalse: [ host := (host splitOn: $:) first ].
	path := ((aString allButFirst: slash - 1) splitOn: [ :each | '?#' includes: each ]) first.
	host ifEmpty: [ ^ self other ].
	((#( 'ssh' 'git' 'git+https' ) includes: aScheme) or: [
		 (path endsWith: '.git') or: [ self defaultHosts includes: host asLowercase ] ]) ifTrue: [ ^ self gitHost: host path: path ].
	^ (#( 'http' 'https' ) includes: aScheme)
		  ifTrue: [ self new setKind: #web host: host asLowercase path: (path trimBoth: [ :each | each = $/ ]) ]
		  ifFalse: [ self other ]
]

{ #category : 'private' }
SbomOrigin class >> gitHost: aHost path: aPath [

	| host path |
	host := aHost asLowercase.
	path := aPath trimBoth: [ :each | each = $/ ].
	^ self new setKind: #git host: (self sshHosts at: host ifAbsent: [ host ]) path: (path withoutSuffix: '.git')
]

{ #category : 'instance creation' }
SbomOrigin class >> other [

	^ self new setKind: #other host: nil path: nil
]

{ #category : 'instance creation' }
SbomOrigin class >> pharo [
	"The repository of Pharo, at no particular commit"

	^ self new setKind: #pharo host: 'github.com' path: 'pharo-project/pharo'
]

{ #category : 'private' }
SbomOrigin class >> sshHosts [
	"The hosts that answer SSH on the port of HTTPS, for networks that block the usual one, and the host each stands for"

	^ Dictionary newFromPairs:
		  #( 'ssh.github.com' 'github.com' 'altssh.gitlab.com' 'gitlab.com' 'altssh.bitbucket.org' 'bitbucket.org' )
]

{ #category : 'accessing' }
SbomOrigin >> directory [
	"The folder of the code inside the repository, empty for its root"

	^ directory ifNil: [ '' ]
]

{ #category : 'accessing' }
SbomOrigin >> directory: aString [

	directory := aString trimBoth: [ :each | each = $/ ]
]

{ #category : 'accessing' }
SbomOrigin >> host [

	^ host
]

{ #category : 'testing' }
SbomOrigin >> isDisk [

	^ kind = #disk
]

{ #category : 'testing' }
SbomOrigin >> isGit [

	^ kind = #git or: [ self isPharo ]
]

{ #category : 'testing' }
SbomOrigin >> isGitHub [

	^ self isGit and: [ host = 'github.com' ]
]

{ #category : 'testing' }
SbomOrigin >> isPharo [

	^ kind = #pharo
]

{ #category : 'testing' }
SbomOrigin >> isUseless [
	"Whether the address names neither a repository nor a folder"

	^ kind = #other
]

{ #category : 'testing' }
SbomOrigin >> isWeb [

	^ kind = #web
]

{ #category : 'comparing' }
SbomOrigin >> key [
	"The same text for two addresses of the same repository, whatever the tag. GitHub does not distinguish letter case."

	^ self isDisk
		  ifTrue: [ 'disk:' , location asString ]
		  ifFalse: [ path ifNil: [ 'other' ] ifNotNil: [ (host , '/' , path) asLowercase ] ]
]

{ #category : 'accessing' }
SbomOrigin >> location [
	"The folder on this computer. It is private: no bill holds it."

	^ location
]

{ #category : 'accessing' }
SbomOrigin >> location: aPath [

	location := aPath
]

{ #category : 'accessing' }
SbomOrigin >> name [
	"The last part of the path: the name people give to the repository"

	^ path ifNotNil: [ (path splitOn: $/) last ]
]

{ #category : 'accessing' }
SbomOrigin >> owner [

	^ (path splitOn: $/) allButLast joinUsing: '/'
]

{ #category : 'converting' }
SbomOrigin >> packageUrlAt: aVersion [
	"My package URL at aVersion, which may be nil. purl has types for GitHub and Bitbucket, and the type `git` for any other server."

	self isGit ifFalse: [ ^ nil ].
	host = 'github.com' ifTrue: [
			^ SbomPackageUrl
				  type: 'github'
				  namespace: self owner
				  name: self name
				  version: aVersion ].
	host = 'bitbucket.org' ifTrue: [
			^ SbomPackageUrl
				  type: 'bitbucket'
				  namespace: self owner
				  name: self name
				  version: aVersion ].
	^ SbomPackageUrl
		  type: 'git'
		  namespace: host , '/' , self owner
		  name: self name
		  version: aVersion
]

{ #category : 'accessing' }
SbomOrigin >> path [
	"The path of the repository on its server, such as `owner/project`"

	^ path
]

{ #category : 'printing' }
SbomOrigin >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: self key;
		nextPut: $)
]

{ #category : 'accessing' }
SbomOrigin >> reference [
	"The tag, branch or commit asked for, or nil when the address names none"

	^ reference
]

{ #category : 'accessing' }
SbomOrigin >> reference: aString [

	reference := aString ifNotNil: [ aString ifEmpty: [ nil ] ]
]

{ #category : 'accessing' }
SbomOrigin >> repositoryUrl [
	"The address a browser and git both open"

	^ path ifNotNil: [ 'https://' , host , '/' , path ]
]

{ #category : 'initialization' }
SbomOrigin >> setKind: aSymbol host: aHost path: aPath [

	kind := aSymbol.
	host := aHost.
	path := aPath
]
