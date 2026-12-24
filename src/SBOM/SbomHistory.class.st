"
I read the commits of a git repository on disk, for the scanner. I never write in it.

```smalltalk
history := SbomHistory at: '/path/to/clone' asFileReference.
history commits first.
history codeOf: 'Mustache-Core' in: 'repository' at: history commits first
```

`commits` are the ones that a branch or a tag reaches, the newest first. Most commits leave most packages as they were, so I keep the code I read by the name git gives to its folder.
"
Class {
	#name : 'SbomHistory',
	#superclass : 'Object',
	#instVars : [
		'repository',
		'commits',
		'codes'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'instance creation' }
SbomHistory class >> at: aFileReference [
	"The history of a clone on disk"

	| repository |
	repository := LGitRepository on: aFileReference asFileReference.
	repository open.
	^ self new setRepository: repository
]

{ #category : 'instance creation' }
SbomHistory class >> download: aUrl into: aFileReference [
	"The history behind an address that everybody can read. Requests to merge are left out: nobody loads their commits by a tag or a branch."

	| repository remote |
	aFileReference ensureCreateDirectory.
	repository := LGitRepository on: aFileReference.
	repository initBare: true.
	remote := LGitRemote of: repository named: 'origin' url: aUrl.
	#( 'heads' 'tags' ) do: [ :each |
		remote fetchWithCredentials: SbomAnonymousCredentials new refSpec: ('+refs/{1}/*:refs/{1}/*' format: { each }) ].
	^ self new setRepository: repository
]

{ #category : 'private' }
SbomHistory >> bytesOf: aBlob [

	^ aBlob rawSize = 0
		  ifTrue: [ #[  ] ]
		  ifFalse: [ aBlob rawBuffer copyFrom: 1 to: aBlob rawSize ]
]

{ #category : 'accessing' }
SbomHistory >> codeOf: aPackageName in: aPath at: aCommit [
	"The code of the package in the folder aPath, or nil when the commit does not hold it"

	^ (self entryOf: aPackageName in: aPath at: aCommit) ifNotNil: [ :entry |
		  codes at: entry objectId hexString ifAbsentPut: [ self readCodeOf: aPackageName from: entry ] ]
]

{ #category : 'private' }
SbomHistory >> commitFrom: aGitCommit [

	^ SbomCommit id: aGitCommit id hexString time: aGitCommit time asDateAndTime tree: aGitCommit tree
]

{ #category : 'accessing' }
SbomHistory >> commitNamed: aString [
	"The commit behind a tag, a branch, `HEAD` or the first digits of a commit, or nil"

	^ (self revision: aString) ifNotNil: [ :found | self commitFrom: found ]
]

{ #category : 'accessing' }
SbomHistory >> commits [
	"Every commit a branch or a tag reaches, the newest first"

	^ commits ifNil: [ commits := self walkFrom: self tips ]
]

{ #category : 'private' }
SbomHistory >> copy: anEntry into: aFolder [

	| target |
	target := aFolder / anEntry filename.
	anEntry isBlob ifTrue: [ ^ target binaryWriteStreamDo: [ :stream | stream nextPutAll: (self bytesOf: anEntry object) ] ].
	target ensureCreateDirectory.
	anEntry entries do: [ :each | self copy: each into: target ]
]

{ #category : 'private' }
SbomHistory >> copyBaselinesIn: aPath of: aCommit into: aRoot [

	| tree target |
	tree := aPath ifEmpty: [ aCommit tree ] ifNotEmpty: [ (self entryAt: aPath of: aCommit) ifNil: [ ^ self ] ].
	target := aPath ifEmpty: [ aRoot ] ifNotEmpty: [ aRoot resolveString: aPath ].
	tree entries
		select: [ :each | (each filename beginsWith: 'BaselineOf') and: [ self isFolder: each ] ]
		thenDo: [ :each | self copy: each into: target ensureCreateDirectory ]
]

{ #category : 'testing' }
SbomHistory >> does: aCommitId leadTo: anotherId [
	"Whether the history of the first commit holds the other one"

	| start |
	aCommitId = anotherId ifTrue: [ ^ true ].
	start := (self revision: aCommitId) ifNil: [ ^ false ].
	^ (self walkFrom: { start }) anySatisfy: [ :each | each id = anotherId ]
]

{ #category : 'private' }
SbomHistory >> entryAt: aPath of: aCommit [

	^ aCommit tree entryByPath: aPath ifAbsent: [ nil ]
]

{ #category : 'private' }
SbomHistory >> entryOf: aPackageName in: aPath at: aCommit [

	| prefix |
	prefix := aPath isEmpty
		          ifTrue: [ '' ]
		          ifFalse: [ aPath , '/' ].
	^ (self entryAt: prefix , aPackageName of: aCommit) ifNil: [ self entryAt: prefix , aPackageName , '.package' of: aCommit ]
]

{ #category : 'accessing' }
SbomHistory >> fileAt: aPath of: aCommit [
	"The bytes of a file in a commit, or nil"

	^ (self entryAt: aPath of: aCommit) ifNotNil: [ :entry | entry isBlob ifTrue: [ self bytesOf: entry object ] ]
]

{ #category : 'accessing' }
SbomHistory >> filesAt: aCommit directory: aPath [
	"The baselines and the licence of a commit, in a folder in memory. Nothing else is copied, because a repository can be large."

	| root |
	root := (FileSystem memory root / 'commit') ensureCreateDirectory.
	aCommit tree entries do: [ :each |
			(each isBlob and: [ each filename = '.project' or: [ SbomProjectFiles isLicenceName: each filename ] ]) ifTrue: [
				self copy: each into: root ] ].
	(self foldersWithBaselinesIn: aPath of: aCommit) do: [ :path | self copyBaselinesIn: path of: aCommit into: root ].
	^ SbomProjectFiles in: root directory: aPath
]

{ #category : 'private' }
SbomHistory >> foldersWithBaselinesIn: aPath of: aCommit [
	"Without a path, the code can be in the root or in any folder of it"

	| folders |
	aPath ifNotEmpty: [ ^ { aPath } ].
	folders := OrderedCollection with: ''.
	aCommit tree entries do: [ :each | (self isFolder: each) ifTrue: [ folders add: each filename ] ].
	^ folders
]

{ #category : 'testing' }
SbomHistory >> isFolder: anEntry [
	"A submodule is neither a file nor a folder: its content is in another repository"

	anEntry isBlob ifTrue: [ ^ false ].
	^ [ anEntry object isKindOf: LGitTree ]
		  on: Error
		  do: [ false ]
]

{ #category : 'accessing' }
SbomHistory >> nameOfFolder: aPath at: aCommit [
	"The name git gives to the content of a folder, or nil. Two commits with the same name have the same files there."

	aPath isEmpty ifTrue: [ ^ aCommit tree id hexString ].
	^ (self entryAt: aPath of: aCommit) ifNotNil: [ :entry | entry objectId hexString ]
]

{ #category : 'accessing' }
SbomHistory >> namesIn: aPath of: aCommit [
	"The names in a folder of a commit. An empty path is its root."

	| tree |
	tree := aPath isEmpty
		        ifTrue: [ aCommit tree ]
		        ifFalse: [ (self entryAt: aPath of: aCommit) ifNil: [ ^ #(  ) ] ].
	^ tree entries collect: [ :each | each filename ]
]

{ #category : 'private' }
SbomHistory >> readCodeOf: aPackageName from: anEntry [
	"The readers of Monticello want files, so they get some in memory"

	| folder |
	folder := FileSystem memory root / 'code'.
	self copy: anEntry into: folder ensureCreateDirectory.
	^ [ (SbomPackageFiles in: folder) codeOf: aPackageName ]
		  on: Error
		  do: [ nil ]
]

{ #category : 'releasing' }
SbomHistory >> release [

	commits := nil.
	codes := Dictionary new.
	repository := nil
]

{ #category : 'private' }
SbomHistory >> revision: aString [
	"The commit of git behind a name, or nil. Each error of git has its own class."

	^ [ repository revparse: aString , '^{commit}' ]
		  on: Error
		  do: [ nil ]
]

{ #category : 'initialization' }
SbomHistory >> setRepository: aGitRepository [

	repository := aGitRepository.
	codes := Dictionary new
]

{ #category : 'accessing' }
SbomHistory >> tagsAt: aCommitId [
	"The names of the tags that point to the commit"

	^ (repository tags asArray collect: [ :each | each asString withoutPrefix: 'refs/tags/' ]) select: [ :each |
		  (self revision: 'refs/tags/' , each) ifNil: [ false ] ifNotNil: [ :found | found id hexString = aCommitId ] ]
]

{ #category : 'private' }
SbomHistory >> tips [
	"The commits of all branches and tags. A tag can name something else than a commit, so git is asked for the commit behind it."

	^ repository branchNames asArray , repository tags asArray , #( 'HEAD' )
		  collect: [ :each | self revision: each ]
		  thenReject: [ :each | each isNil ]
]

{ #category : 'private' }
SbomHistory >> walkFrom: aCollection [

	| walk found |
	found := OrderedCollection new.
	walk := LGitRevwalk of: repository.
	walk
		createNew;
		beSortedByCommitTime.
	aCollection do: [ :each | walk pushCommit: each id ].
	walk do: [ :each | found add: (self commitFrom: each) ].
	^ found asArray
]
