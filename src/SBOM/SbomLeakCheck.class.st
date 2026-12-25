"
I look for private things in a text that can become public: a path of this computer, a user name or a password inside an address, and what names a hidden project. I do not trust the code that makes the text: I search the text itself.

```smalltalk
SbomLeakCheck new leakIn: 'loaded from /Users/somebody/tool' ""a path of this computer""
```
"
Class {
	#name : 'SbomLeakCheck',
	#superclass : 'Object',
	#instVars : [
		'folders',
		'names'
	],
	#category : 'SBOM-CycloneDX',
	#package : 'SBOM',
	#tag : 'CycloneDX'
}

{ #category : 'instance creation' }
SbomLeakCheck class >> for: aBill [
	"One that also knows what names the hidden projects of the bill, and the folders its packages were loaded from"

	^ self new readBill: aBill
]

{ #category : 'initialization' }
SbomLeakCheck >> addFolder: aPath [
	"The root of a disk is in every address"

	aPath size > 3 ifTrue: [ folders add: aPath ]
]

{ #category : 'checking' }
SbomLeakCheck >> check: aDocument [
	"Signal an SbomError when the document holds something private"

	self check: aDocument contents at: ''
]

{ #category : 'checking' }
SbomLeakCheck >> check: anObject at: aPath [
	"Signal an SbomError when a text inside anObject, which has the shape of JSON, holds something private"

	anObject isString ifTrue: [
		^ (self leakIn: anObject) ifNotNil: [ :leak | SbomError signal: 'The document holds ' , leak , ' at ' , aPath ] ].
	anObject isDictionary ifTrue: [ ^ anObject keysAndValuesDo: [ :key :value | self check: value at: aPath , '/' , key ] ].
	anObject isCollection ifTrue: [ anObject doWithIndex: [ :each :index | self check: each at: aPath , '/' , index asString ] ]
]

{ #category : 'accessing' }
SbomLeakCheck >> clean: aString [
	"A text for people, or a sentence in its place when it holds something private"

	^ (self leakIn: aString) ifNil: [ aString ] ifNotNil: [ :leak | 'The reason is left out, because it holds ' , leak ]
]

{ #category : 'private' }
SbomLeakCheck >> has: aPart in: aString [
	"Whether aString holds the whole part. The folder /home/ is not in github.com/home/tool, and owner/tool is not in owner/toolbox."

	| start end |
	start := 0.
	[ (start := aString findString: aPart startingAt: start + 1) > 0 ] whileTrue: [
			end := start + aPart size.
			((aPart first = $: or: [ self isEdge: start - 1 of: aString ]) and: [
				 aPart last isAlphaNumeric not or: [ self isEdge: end of: aString ] ]) ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'private' }
SbomLeakCheck >> hasPassword: aString [
	"`https://user:password@server`: something before an @ in the server of an address"

	| start |
	start := 0.
	[ (start := aString findString: '://' startingAt: start + 1) > 0 ] whileTrue: [
			| server |
			server := (aString allButFirst: start + 2) copyUpTo: $/.
			((server copyUpTo: Character space) includes: $@) ifTrue: [ ^ true ] ].
	^ false
]

{ #category : 'initialization' }
SbomLeakCheck >> initialize [
	"The folders of people on each system, and the ones of this image"

	super initialize.
	folders := Set withAll: #( '/Users/' '/home/' '/root/' ':\Users\' ':/Users/' 'file://' ).
	names := Set new.
	{
		FileLocator home.
		FileLocator imageDirectory.
		FileLocator workingDirectory.
		FileLocator temp } do: [ :each | self addFolder: each asFileReference pathString ]
]

{ #category : 'private' }
SbomLeakCheck >> isEdge: anIndex of: aString [
	"Whether no word goes on at the index"

	| character |
	character := aString at: anIndex ifAbsent: [ ^ true ].
	^ (character isAlphaNumeric or: [ '-_' includes: character ]) not
]

{ #category : 'accessing' }
SbomLeakCheck >> leakIn: aString [
	"The kind of private thing that the text holds, or nil. It is not the thing itself, because this answer can be printed in public too."

	| lowercase |
	(folders anySatisfy: [ :each | self has: each in: aString ]) ifTrue: [ ^ 'a path of this computer' ].
	(self hasPassword: aString) ifTrue: [ ^ 'a user name inside an address' ].
	lowercase := aString asLowercase.
	^ (names anySatisfy: [ :each | self has: each in: lowercase ]) ifTrue: [ 'the name of a hidden project' ]
]

{ #category : 'private' }
SbomLeakCheck >> namesOf: aComponent [
	"The name alone is no secret: it can be a common word. The address and the baselines name the project. A baseline that nobody could read is no package of the project, but its name is known."

	| found |
	found := OrderedCollection new.
	aComponent isLibrary ifTrue: [ ^ found ].
	(aComponent origin isNotNil and: [ aComponent origin path isNotNil ]) ifTrue: [ found add: aComponent origin path asLowercase ].
	found addAll:
		(aComponent packages collect: [ :each | each name asLowercase ] thenSelect: [ :each | each beginsWith: 'baselineof' ]).
	aComponent isProject ifTrue: [
		found addAll: (aComponent baselineNames asArray collect: [ :each | 'baselineof' , each asLowercase ]) ].
	^ found
]

{ #category : 'initialization' }
SbomLeakCheck >> readBill: aBill [

	| hidden shown |
	hidden := aBill projects select: [ :each | each isHidden ].
	shown := aBill everything reject: [ :each | each isHidden ].
	hidden do: [ :each | names addAll: (self namesOf: each) ].
	shown do: [ :each | names removeAllFoundIn: (self namesOf: each) ].
	aBill packages do: [ :package |
		package origins select: [ :each | each isDisk ] thenDo: [ :each | self addFolder: each location asString ] ]
]
