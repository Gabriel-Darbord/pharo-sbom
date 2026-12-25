"
I am a folder of this computer inside a clone of git: the root of the clone, and the path from there to the folder.

```smalltalk
clone := SbomClone around: '/path/to/clone/src' asFileReference.
clone directory.  ""'src'""
clone origin.
clone commitAt: DateAndTime now
```

I read the files of git and write none.
"
Class {
	#name : 'SbomClone',
	#superclass : 'Object',
	#instVars : [
		'root',
		'directory',
		'gitFolder'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'instance creation' }
SbomClone class >> around: aFileReference [
	"The clone that holds the folder, or nil when no folder above it is one"

	| folder |
	folder := aFileReference asAbsolute.
	folder exists ifFalse: [ ^ nil ].
	[ (folder / '.git') exists ] whileFalse: [
			folder isRoot ifTrue: [ ^ nil ].
			folder := folder parent ].
	^ self new setRoot: folder directory: aFileReference asAbsolute
]

{ #category : 'accessing' }
SbomClone >> commitAt: aDateAndTime [
	"The commit the clone was at then, from the log git keeps on this computer, or nil. A line of the log is `<before> <after> <person> <seconds> <zone>`, a tab and a message."

	| log commit seconds |
	log := gitFolder / 'logs' / 'HEAD'.
	log exists ifFalse: [ ^ nil ].
	seconds := aDateAndTime asUnixTime.
	log contents linesDo: [ :line |
			| words |
			words := (line copyUpTo: Character tab) substrings: ' '.
			(words size > 3 and: [ (words at: words size - 1) asInteger <= seconds ]) ifTrue: [ commit := words second ] ].
	^ commit
]

{ #category : 'private' }
SbomClone >> configuration [

	| common file |
	common := gitFolder / 'commondir'.
	file := (common exists
		         ifTrue: [ (gitFolder resolveString: common contents trimBoth) canonicalize ]
		         ifFalse: [ gitFolder ]) / 'config'.
	^ file exists
		  ifTrue: [ file contents ]
		  ifFalse: [ '' ]
]

{ #category : 'accessing' }
SbomClone >> directory [
	"The path from the root to my folder, empty for the root"

	^ directory
]

{ #category : 'private' }
SbomClone >> findGitFolder [
	"In a second working folder of a clone, `.git` is a file that names the real one"

	| entry |
	entry := root / '.git'.
	entry isDirectory ifTrue: [ ^ entry ].
	^ root resolveString: (entry contents trimBoth withoutPrefix: 'gitdir: ')
]

{ #category : 'accessing' }
SbomClone >> history [

	^ SbomHistory at: root
]

{ #category : 'accessing' }
SbomClone >> origin [
	"The repository that the clone names `origin`, or nil"

	| isOrigin |
	isOrigin := false.
	self configuration linesDo: [ :line |
			| text |
			text := line trimBoth.
			(text beginsWith: '[') ifTrue: [ isOrigin := text = '[remote "origin"]' ].
			(isOrigin and: [ (text copyUpTo: $=) trimBoth = 'url' ]) ifTrue: [
					| origin |
					origin := SbomOrigin fromAddress: (text copyAfter: $=) trimBoth.
					^ origin isGit ifTrue: [ origin directory: directory ] ] ].
	^ nil
]

{ #category : 'accessing' }
SbomClone >> root [

	^ root
]

{ #category : 'initialization' }
SbomClone >> setRoot: aFolder directory: aFileReference [

	root := aFolder.
	directory := (aFileReference relativeTo: root) pathString.
	directory = '.' ifTrue: [ directory := '' ].
	directory := directory copyReplaceAll: '\' with: '/'.
	gitFolder := self findGitFolder
]
