"
I count the results of the truth check: how often each way to find a commit was right, silent and wrong.

```smalltalk
report := SbomTruthReport in: '/tmp/truth' asFileReference.
report isPassed.
report problems.
report markdown
```

The check passes when:
- no commit in a bill is wrong;
- the bill gives a reason for each commit it does not know;
- the bill lists every project that Metacello loaded;
- the code of the image is the code of the commit that git names.

One way alone can be wrong: this is what I measure.
"
Class {
	#name : 'SbomTruthReport',
	#superclass : 'Object',
	#instVars : [
		'results',
		'lost'
	],
	#category : 'SBOM-Checks',
	#package : 'SBOM-Checks'
}

{ #category : 'instance creation' }
SbomTruthReport class >> in: aFolder [
	"The results of all the cases in the folder"

	| files |
	files := (aFolder directories sorted: [ :one :other | one basename <= other basename ])
		         collect: [ :each | each / 'result.json' ]
		         thenSelect: [ :each | each exists ].
	^ self results: (files flatCollect: [ :each | each readStreamDo: [ :stream | STONJSON fromStream: stream ] ])
]

{ #category : 'instance creation' }
SbomTruthReport class >> results: aCollection [

	^ self new setResults: aCollection
]

{ #category : 'accessing' }
SbomTruthReport >> count: aVerdict of: aWay [

	^ results count: [ :each | (self verdictOf: aWay in: each) = aVerdict ]
]

{ #category : 'testing' }
SbomTruthReport >> isPassed [

	^ self problems isEmpty
]

{ #category : 'printing' }
SbomTruthReport >> markdown [

	^ String streamContents: [ :stream |
			  self writeCountsOn: stream.
			  self writeUnknownOn: stream.
			  self writeProjectsOn: stream ]
]

{ #category : 'private' }
SbomTruthReport >> nameOf: aResult [
	"Without the folder of a clone, which is private"

	| name |
	name := aResult at: 'project'.
	^ (name beginsWith: 'disk:')
		  ifTrue: [ 'a clone on disk' ]
		  ifFalse: [ name withoutPrefix: 'github.com/' ]
]

{ #category : 'accessing' }
SbomTruthReport >> problems [
	"One sentence for each thing that must not be"

	| problems |
	problems := OrderedCollection new.
	results ifEmpty: [ problems add: 'There is no result' ].
	lost do: [ :each | problems add: (self titleOf: each) , ' is not in the bill' ].
	results do: [ :each | problems addAll: (self problemsOf: each) ].
	^ problems
]

{ #category : 'private' }
SbomTruthReport >> problemsOf: aResult [

	| problems verdict |
	problems := OrderedCollection new.
	verdict := self verdictOf: 'bill' in: aResult.
	verdict = #wrong ifTrue: [ problems add: 'has a wrong commit in the bill' ].
	(verdict = #unknown and: [ (self reasonIn: aResult) isEmptyOrNil ]) ifTrue: [ problems add: 'has neither a commit nor a reason' ].
	(aResult at: 'sameCode') = false ifTrue: [ problems add: 'does not have the code of the true commit' ].
	^ problems collect: [ :each | (self titleOf: aResult) , ' ' , each ]
]

{ #category : 'private' }
SbomTruthReport >> reasonIn: aResult [

	^ ((aResult at: 'found') at: 'bill') at: 'why'
]

{ #category : 'accessing' }
SbomTruthReport >> results [

	^ results
]

{ #category : 'initialization' }
SbomTruthReport >> setResults: aCollection [

	lost := aCollection select: [ :each | each at: 'lost' ].
	results := aCollection reject: [ :each | each at: 'lost' ]
]

{ #category : 'private' }
SbomTruthReport >> titleOf: aResult [

	^ (aResult at: 'case') , ', ' , (self nameOf: aResult)
]

{ #category : 'accessing' }
SbomTruthReport >> verdictOf: aWay in: aResult [

	| commit |
	commit := ((aResult at: 'found') at: aWay) at: 'commit'.
	commit ifNil: [ ^ #unknown ].
	^ commit = (aResult at: 'truth')
		  ifTrue: [ #right ]
		  ifFalse: [ #wrong ]
]

{ #category : 'accessing' }
SbomTruthReport >> ways [
	"Each way by its key in the results, with its title"

	^ {
		  ('image' -> 'Kept by Iceberg in the image').
		  ('server' -> 'The server, asked now').
		  ('code' -> 'The code compared with the commits').
		  ('recorder' -> 'Noted during the load').
		  ('download' -> 'The download that Metacello left').
		  ('clone' -> 'The clone on disk').
		  ('bill' -> '**The bill: all but the server alone**') }
]

{ #category : 'printing' }
SbomTruthReport >> writeCountsOn: aStream [

	| cases |
	cases := results collect: [ :each | each at: 'case' ] as: Set.
	aStream
		print: cases size;
		<< ' images, ';
		print: results size;
		<< ' projects.';
		lf;
		lf.
	self
		writeRow: #( 'Way' 'Right' 'Unknown' 'Wrong' ) on: aStream;
		writeRow: #( '---' '---:' '---:' '---:' ) on: aStream.
	self ways do: [ :way |
		self
			writeRow: { way value } , (#( right unknown wrong ) collect: [ :each | (self count: each of: way key) asString ])
			on: aStream ].
	aStream lf
]

{ #category : 'printing' }
SbomTruthReport >> writeProjectsOn: aStream [

	self
		writeRow: #( 'Case' 'Project' 'Asked for' 'Commit' 'Tree' 'Bill' ) on: aStream;
		writeRow: #( '---' '---' '---' '---' '---' '---' ) on: aStream.
	results do: [ :each |
			self
				writeRow: {
						(each at: 'case').
						(self nameOf: each).
						(', ' join: (each at: 'asked')).
						((each at: 'truth') first: 10).
						((each at: 'tree') first: 10).
						(self verdictOf: 'bill' in: each) asString }
				on: aStream ]
]

{ #category : 'printing' }
SbomTruthReport >> writeRow: aCollection on: aStream [

	aStream << '| '.
	aCollection do: [ :each | aStream << each ] separatedBy: [ aStream << ' | ' ].
	aStream
		<< ' |';
		lf
]

{ #category : 'printing' }
SbomTruthReport >> writeUnknownOn: aStream [

	| unknown |
	unknown := results select: [ :each | (self verdictOf: 'bill' in: each) = #unknown ].
	unknown ifEmpty: [ ^ self ].
	self
		writeRow: #( 'Unknown in the bill' 'Project' 'Reason' ) on: aStream;
		writeRow: #( '---' '---' '---' ) on: aStream.
	unknown do: [ :each |
			self
				writeRow: {
						(each at: 'case').
						(self nameOf: each).
						(self reasonIn: each) }
				on: aStream ].
	aStream lf
]
