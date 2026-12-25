"
I am what a git server says of its tags and branches at this moment: the commit of each, by its full name such as `refs/tags/v1.0.0`.

A tag that has a message is an object of its own, and it points to a commit. For such a tag, `commits` holds the commit, and `tagObjects` keeps the name of the object, because an archive of GitHub is named after the object.

```smalltalk
(SbomReferences fromPackets: contents) commitNamed: 'v1.0.0'
```
"
Class {
	#name : 'SbomReferences',
	#superclass : 'Object',
	#instVars : [
		'commits',
		'tagObjects'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'instance creation' }
SbomReferences class >> fromPackets: aString [
	"The answer of a server to `info/refs`. Each line starts with its size in four hexadecimal digits, and 0000 ends a part."

	| references stream size |
	references := self new.
	stream := aString readStream.
	[ stream atEnd ] whileFalse: [
			size := Integer readFrom: (stream next: 4) base: 16.
			size > 4 ifTrue: [ references readLine: (stream next: size - 4) ] ].
	^ references
]

{ #category : 'accessing' }
SbomReferences >> commitNamed: aString [
	"The commit of the tag or the branch aString, or nil when there is none, or when a tag and a branch of that name disagree"

	| found |
	found := (#( 'refs/tags/' 'refs/heads/' ) collect: [ :prefix | commits at: prefix , aString ifAbsent: [ nil ] ] as: Set)
		         copyWithout: nil.
	^ found size = 1 ifTrue: [ found anyOne ]
]

{ #category : 'accessing' }
SbomReferences >> commitsStartingWith: aString [
	"The commits whose name, or whose tag object, starts with these digits"

	| found |
	found := Set new.
	commits keysAndValuesDo: [ :name :commit |
		((commit beginsWith: aString) or: [ (tagObjects at: name ifAbsent: [ '' ]) beginsWith: aString ]) ifTrue: [ found add: commit ] ].
	^ found
]

{ #category : 'testing' }
SbomReferences >> hasTagNamed: aString [

	^ commits includesKey: 'refs/tags/' , aString
]

{ #category : 'accessing' }
SbomReferences >> headBranch [
	"The branch the server gives to somebody who names none, or nil"

	| head |
	head := commits at: 'HEAD' ifAbsent: [ ^ nil ].
	#( 'refs/heads/master' 'refs/heads/main' ) do: [ :name |
		(commits at: name ifAbsent: [ nil ]) = head ifTrue: [ ^ name withoutPrefix: 'refs/heads/' ] ].
	commits keysAndValuesDo: [ :name :commit |
		(commit = head and: [ name beginsWith: 'refs/heads/' ]) ifTrue: [ ^ name withoutPrefix: 'refs/heads/' ] ].
	^ nil
]

{ #category : 'initialization' }
SbomReferences >> initialize [

	super initialize.
	commits := OrderedDictionary new.
	tagObjects := Dictionary new
]

{ #category : 'reading' }
SbomReferences >> readLine: aString [
	"`<id> <name>`, with what the server can do after a null character on the first line. A name that ends with ^{} gives the commit behind the tag of the line before."

	| line id name |
	line := (aString copyUpTo: Character null) trimRight.
	(line beginsWith: '#') ifTrue: [ ^ self ].
	id := line copyUpTo: Character space.
	name := line copyAfter: Character space.
	(name endsWith: '^{}')
		ifTrue: [
				name := name withoutSuffix: '^{}'.
				tagObjects at: name put: (commits at: name).
				commits at: name put: id ]
		ifFalse: [ commits at: name put: id ]
]

{ #category : 'accessing' }
SbomReferences >> tagsOf: aCommit [
	"The names of the tags that point to the commit"

	| tags |
	tags := OrderedCollection new.
	commits keysAndValuesDo: [ :name :commit |
		(commit = aCommit and: [ name beginsWith: 'refs/tags/' ]) ifTrue: [ tags add: (name withoutPrefix: 'refs/tags/') ] ].
	^ tags
]
