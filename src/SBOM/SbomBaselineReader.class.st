"
I read what a baseline declares from the source of its methods. I load nothing and run none of its code, so I can read the baseline of a checkout nobody has checked.

```smalltalk
SbomBaselineReader readClass: BaselineOfSpec2.
SbomBaselineReader
	readSources: (Dictionary with: #baseline: -> 'baseline: spec <baseline> spec package: ''Tool''')
	name: 'Tool'
	pharo: 14
```

I follow literals, variables, blocks, joined strings, conditions on known values, loops over literal arrays, and messages to `self` whose method is in the baseline. For anything else that could change what the baseline declares, I note a doubt.

A baseline can be written to keep its reader busy without end. So I do not enter a method that I am already in, I parse each method once, and I count steps. Each part of the code that I look at is a step, each time I look at it, and a large value takes more steps than a small one. When there are too many, or when one value is too large, I note a doubt and stop there. The limits are `mostSteps` and `largestValue` on my class side.
"
Class {
	#name : 'SbomBaselineReader',
	#superclass : 'OCProgramNodeVisitor',
	#instVars : [
		'sources',
		'attributes',
		'recorder',
		'variables',
		'returned',
		'undecided',
		'pharoVersion',
		'selectors',
		'steps',
		'methods',
		'stop'
	],
	#category : 'SBOM-Checkout',
	#package : 'SBOM',
	#tag : 'Checkout'
}

{ #category : 'accessing' }
SbomBaselineReader class >> largestValue [
	"The characters or elements that one value can have"

	^ 10000
]

{ #category : 'accessing' }
SbomBaselineReader class >> mostSteps [
	"The parts of its code that one baseline can make me look at. A large one takes one or two thousand."

	^ 20000
]

{ #category : 'instance creation' }
SbomBaselineReader class >> readClass: aBaselineClass [
	"The baseline of a class loaded in this image, for its version of Pharo"

	| sources |
	sources := Dictionary new.
	aBaselineClass withAllSuperclasses reverseDo: [ :each |
		(each inheritsFrom: BaselineOf) ifTrue: [ each methods do: [ :method | sources at: method selector put: method sourceCode ] ] ].
	^ self readSources: sources name: (aBaselineClass name asString withoutPrefix: 'BaselineOf') pharo: SystemVersion current major
]

{ #category : 'instance creation' }
SbomBaselineReader class >> readSources: aDictionary name: aString pharo: aNumber [
	"The baseline aString, as that version of Pharo sees it. aDictionary holds the source of its methods by selector."

	^ self new
		  setSources: aDictionary pharo: aNumber;
		  readBaselineNamed: aString
]

{ #category : 'accessing' }
SbomBaselineReader class >> sameRepository [
	"The address of a project that lives in the repository of the baseline that asks for it"

	^ 'same-repository'
]

{ #category : 'testing' }
SbomBaselineReader >> asksVersionOfPharo: aNode [
	"`SystemVersion current major` or `Smalltalk version major`"

	| system |
	(aNode selector = #major and: [ aNode receiver isMessage ]) ifFalse: [ ^ false ].
	system := aNode receiver receiver.
	^ system isVariable and: [
			  #( #( 'SystemVersion' #current ) #( 'Smalltalk' #version ) ) includes: {
					  system name.
					  aNode receiver selector } ]
]

{ #category : 'private' }
SbomBaselineReader >> baselineSelectors [

	^ (sources keys select: [ :each |
		   (each occurrencesOf: $:) = 1 and: [ ((sources at: each) includesSubstring: '<baseline>') or: [ each asSymbol = #baseline: ] ] ])
		  sorted
]

{ #category : 'evaluating' }
SbomBaselineReader >> call: aSelector arguments: anArray [
	"The value of a method of the baseline. A method that calls itself, alone or through others, is not followed twice."

	| outerVariables method value |
	method := self methodNamed: aSelector.
	(method isNil or: [ selectors includes: aSelector ]) ifTrue: [
			recorder doubt: aSelector.
			^ undecided ].
	outerVariables := variables.
	selectors addLast: aSelector.
	variables := Dictionary new.
	method arguments with: anArray do: [ :argument :each | variables at: argument name put: each ].
	value := self valueOf: method body.
	value := returned
		         ifTrue: [ value ]
		         ifFalse: [ self ].
	returned := false.
	variables := outerVariables.
	selectors removeLast.
	^ value
]

{ #category : 'testing' }
SbomBaselineReader >> canCompute: aSelector on: receiver arguments: arguments [
	"Whether the message is one of a few that have no effect, sent to numbers, strings and literal arrays"

	receiver isNumber ifTrue: [
			^ (#( #< #> #'<=' #'>=' #= #'~=' #+ #- between:and: asString printString ) includes: aSelector) and: [
				  arguments allSatisfy: [ :each | each isNumber ] ] ].
	^ (#( #, asString asSymbol asArray #= #'~=' isEmpty isNotEmpty first last ) includes: aSelector) and: [
			  (receiver isString or: [ self isLiteralCollection: receiver ]) and: [
				  arguments allSatisfy: [ :each | each isString or: [ self isLiteralCollection: each ] ] ] ]
]

{ #category : 'evaluating' }
SbomBaselineReader >> choose: aSelector on: aBoolean from: arguments [

	| index |
	aSelector = #not ifTrue: [ ^ aBoolean not ].
	index := aSelector keywords indexOf: (aBoolean
			          ifTrue: [ 'ifTrue:' ]
			          ifFalse: [ 'ifFalse:' ]).
	index > 0 ifTrue: [ ^ self valueOfArgument: (arguments at: index) ].
	(#( ifTrue: ifFalse: ) includes: aSelector) ifTrue: [ ^ nil ].
	(#( and: or: ) includes: aSelector) ifTrue: [
			^ aBoolean = (aSelector = #and:)
				  ifTrue: [ self valueOfArgument: arguments first ]
				  ifFalse: [ aBoolean ] ].
	^ self doubt: aSelector arguments: arguments
]

{ #category : 'evaluating' }
SbomBaselineReader >> chooseEmpty: aSelector on: aString from: arguments [

	| index block |
	index := aSelector keywords indexOf: (aString isEmpty
			          ifTrue: [ 'ifEmpty:' ]
			          ifFalse: [ 'ifNotEmpty:' ]).
	index = 0 ifTrue: [ ^ aString ].
	block := arguments at: index.
	((self isBlock: block) and: [ block arguments isNotEmpty ]) ifTrue: [ variables at: block arguments first name put: aString ].
	^ self valueOfArgument: block
]

{ #category : 'evaluating' }
SbomBaselineReader >> doubt: aSelector arguments: arguments [
	"I cannot follow this message. That matters only when it could reach `spec`."

	(arguments anySatisfy: [ :each | each == recorder or: [ (self isBlock: each) and: [ self reachesSpec: each ] ] ]) ifTrue: [
		recorder doubt: aSelector ].
	^ undecided
]

{ #category : 'evaluating' }
SbomBaselineReader >> giveUp [
	"Somebody can write a baseline that keeps me busy without end. I leave it where I am."

	recorder baseline addDoubt: 'The baseline takes more steps or larger values than any known one, so it was not read to its end'.
	stop value
]

{ #category : 'testing' }
SbomBaselineReader >> isBlock: anObject [

	^ anObject isKindOf: OCBlockNode
]

{ #category : 'testing' }
SbomBaselineReader >> isLiteralCollection: anObject [

	^ anObject isArray and: [ anObject noneSatisfy: [ :each | self isUndecided: each ] ]
]

{ #category : 'testing' }
SbomBaselineReader >> isShortRangeFrom: first to: last [
	"Baselines count versions of Pharo this way. A long range would only take my time."

	^ first isInteger and: [ last isInteger and: [ last - first < 100 ] ]
]

{ #category : 'testing' }
SbomBaselineReader >> isUndecided: anObject [

	^ anObject == undecided
]

{ #category : 'evaluating' }
SbomBaselineReader >> keep: anObject [
	"anObject, unless it is larger than what a baseline needs. A text that is joined to itself doubles each time."

	(self sizeOf: anObject upTo: self class largestValue) < self class largestValue ifFalse: [ self giveUp ].
	self weigh: anObject.
	^ anObject
]

{ #category : 'evaluating' }
SbomBaselineReader >> laterValueOf: aNode [
	"A block that reads aNode with the variables of now"

	| scope |
	scope := variables.
	^ [
		  | outer |
		  outer := variables.
		  variables := scope.
		  self valueOf: aNode.
		  variables := outer ]
]

{ #category : 'evaluating' }
SbomBaselineReader >> loop: aBlock over: aCollection [

	((self isBlock: aBlock) and: [ (self isLiteralCollection: aCollection) and: [ aBlock arguments size = 1 ] ]) ifFalse: [
		^ self doubt: #do: arguments: { aBlock } ].
	^ self keep: (aCollection collect: [ :each |
				   variables at: aBlock arguments first name put: each.
				   self valueOf: aBlock ])
]

{ #category : 'private' }
SbomBaselineReader >> methodNamed: aSelector [
	"The parsed method, or nil when nobody can read it. A baseline can call it many times."

	^ methods at: aSelector ifAbsentPut: [
			  [ OCParser parseMethod: (self sourceOf: aSelector) ]
				  on: Error
				  do: [ nil ] ]
]

{ #category : 'private' }
SbomBaselineReader >> noteCustomAttributes [
	"A baseline can add names to those of Pharo, usually after a look at the system"

	| custom |
	(self sourceOf: #customProjectAttributes) ifNil: [ ^ self ].
	custom := self call: #customProjectAttributes arguments: #(  ).
	(self isLiteralCollection: custom)
		ifTrue: [ attributes := attributes , (custom collect: [ :each | each asString ]) ]
		ifFalse: [ recorder doubt: #customProjectAttributes ]
]

{ #category : 'testing' }
SbomBaselineReader >> reachesSpec: aBlockNode [

	| nodes |
	nodes := aBlockNode allChildren.
	self takeSteps: nodes size.
	^ nodes anySatisfy: [ :each |
		  each isVariable and: [ (variables at: each name ifAbsent: [ nil ]) == recorder or: [ each name = 'self' ] ] ]
]

{ #category : 'reading' }
SbomBaselineReader >> readBaselineNamed: aString [

	| baseline |
	baseline := SbomBaseline new name: aString.
	recorder := SbomBaselineRecorder reader: self baseline: baseline.
	stop := [ ^ baseline ].
	self noteCustomAttributes.
	self baselineSelectors
		ifEmpty: [ baseline addDoubt: 'The baseline has no method marked with <baseline>' ]
		ifNotEmpty: [ :marked | marked do: [ :each | self call: each arguments: { recorder } ] ].
	recorder runConditionalsFor: attributes.
	^ baseline
]

{ #category : 'evaluating' }
SbomBaselineReader >> send: aNode to: receiver [

	| arguments |
	self takeSteps: 1.
	arguments := aNode arguments asArray collect: [ :each | self visit: each ].
	self weigh: receiver.
	arguments do: [ :each | self weigh: each ].
	receiver == recorder ifTrue: [
			recorder receive: aNode selector arguments: arguments.
			^ recorder ].
	receiver == self ifTrue: [ ^ self sendToSelf: aNode selector arguments: arguments ].
	(self isUndecided: receiver) ifTrue: [ ^ self doubt: aNode selector arguments: arguments ].
	(receiver == true or: [ receiver == false ]) ifTrue: [ ^ self choose: aNode selector on: receiver from: arguments ].
	(#( do: collect: ) includes: aNode selector) ifTrue: [ ^ self loop: arguments first over: receiver ].
	^ self simpleValueOf: aNode selector on: receiver arguments: arguments
]

{ #category : 'evaluating' }
SbomBaselineReader >> sendToSelf: aSelector arguments: arguments [

	(self sourceOf: aSelector) ifNotNil: [ ^ self call: aSelector arguments: arguments ].
	aSelector = #packageRepositoryURLForSpec: ifTrue: [ ^ self class sameRepository ].
	aSelector = #pharoVersionsFrom: ifTrue: [ ^ self versionsFrom: arguments first ].
	^ self doubt: aSelector arguments: arguments
]

{ #category : 'initialization' }
SbomBaselineReader >> setSources: aDictionary pharo: aNumber [

	sources := aDictionary.
	pharoVersion := aNumber.
	attributes := #( 'common' 'squeakCommon' 'pharo' ) , {
		              ('pharo{1}.x' format: { aNumber }).
		              ('pharo{1}.0.x' format: { aNumber }) }.
	methods := Dictionary new.
	variables := Dictionary new.
	selectors := OrderedCollection new.
	steps := 0.
	undecided := Object new.
	returned := false
]

{ #category : 'evaluating' }
SbomBaselineReader >> simpleValueOf: aSelector on: receiver arguments: arguments [
	"The value of a message that only builds a string or an array, or compares"

	| value |
	aSelector = #notEmpty ifTrue: [ "Pharo 15 prints a warning when it is sent"
		^ self simpleValueOf: #isNotEmpty on: receiver arguments: arguments ].
	(receiver isString and: [ #( ifEmpty: ifNotEmpty: ifEmpty:ifNotEmpty: ifNotEmpty:ifEmpty: ) includes: aSelector ]) ifTrue: [
		^ self chooseEmpty: aSelector on: receiver from: arguments ].
	(aSelector = #to: and: [ self isShortRangeFrom: receiver to: arguments first ]) ifTrue: [
		^ (receiver to: arguments first) asArray ].
	(self canCompute: aSelector on: receiver arguments: arguments) ifFalse: [ ^ self doubt: aSelector arguments: arguments ].
	value := [ receiver perform: aSelector withArguments: arguments ]
		         on: Error
		         do: [ undecided ].
	^ self keep: value
]

{ #category : 'private' }
SbomBaselineReader >> sizeOf: anObject upTo: aNumber [
	"The characters and elements in anObject, counted no further than aNumber"

	| size |
	anObject isString ifTrue: [ ^ anObject size min: aNumber ].
	anObject isArray ifFalse: [ ^ 1 ].
	size := 1.
	anObject do: [ :each |
			size >= aNumber ifTrue: [ ^ aNumber ].
			size := size + (self sizeOf: each upTo: aNumber - size) ].
	^ size
]

{ #category : 'private' }
SbomBaselineReader >> sourceOf: aSelector [

	^ sources at: aSelector ifAbsent: [ nil ]
]

{ #category : 'evaluating' }
SbomBaselineReader >> takeSteps: aNumber [

	steps := steps + aNumber.
	steps > self class mostSteps ifTrue: [ self giveUp ]
]

{ #category : 'evaluating' }
SbomBaselineReader >> valueOf: aNode [
	"The value of a node, or of the statements of a block"

	^ self visit: ((self isBlock: aNode)
			   ifTrue: [ aNode body ]
			   ifFalse: [ aNode ])
]

{ #category : 'evaluating' }
SbomBaselineReader >> valueOfArgument: anObject [

	^ (self isBlock: anObject)
		  ifTrue: [ self valueOf: anObject ]
		  ifFalse: [ anObject ]
]

{ #category : 'evaluating' }
SbomBaselineReader >> versionsFrom: aNumber [
	"The attributes of all the versions of Pharo from aNumber to mine"

	(self isShortRangeFrom: aNumber to: pharoVersion) ifFalse: [ ^ undecided ].
	^ (aNumber to: pharoVersion) asArray collect: [ :each | 'pharo{1}.x' format: { each } ]
]

{ #category : 'visiting' }
SbomBaselineReader >> visit: aNode [

	self takeSteps: 1.
	^ super visit: aNode
]

{ #category : 'visiting' }
SbomBaselineReader >> visitArrayNode: aNode [

	^ self keep: (aNode statements asArray collect: [ :each | self visit: each ])
]

{ #category : 'visiting' }
SbomBaselineReader >> visitAssignmentNode: aNode [

	^ variables at: aNode variable name put: (self visit: aNode value)
]

{ #category : 'visiting' }
SbomBaselineReader >> visitBlockNode: aNode [
	"A block is its own value, until a message runs it"

	^ aNode
]

{ #category : 'visiting' }
SbomBaselineReader >> visitCascadeNode: aNode [

	| receiver value |
	receiver := self visit: aNode receiver.
	aNode messages do: [ :each | value := self send: each to: receiver ].
	^ value
]

{ #category : 'visiting' }
SbomBaselineReader >> visitLiteralArrayNode: aNode [

	| value |
	value := aNode value.
	self weigh: value.
	^ value
]

{ #category : 'visiting' }
SbomBaselineReader >> visitLiteralValueNode: aNode [

	^ aNode value
]

{ #category : 'visiting' }
SbomBaselineReader >> visitMessageNode: aNode [

	(self asksVersionOfPharo: aNode) ifTrue: [ ^ pharoVersion ].
	^ self send: aNode to: (self visit: aNode receiver)
]

{ #category : 'visiting' }
SbomBaselineReader >> visitNode: aNode [
	"Whatever I do not know has no value here"

	^ undecided
]

{ #category : 'visiting' }
SbomBaselineReader >> visitReturnNode: aNode [

	| value |
	value := self visit: aNode value.
	returned := true.
	^ value
]

{ #category : 'visiting' }
SbomBaselineReader >> visitSelfNode: aNode [

	^ self
]

{ #category : 'visiting' }
SbomBaselineReader >> visitSequenceNode: aNode [

	| value |
	aNode statements do: [ :each |
			value := self visit: each.
			returned ifTrue: [ ^ value ] ].
	^ value
]

{ #category : 'visiting' }
SbomBaselineReader >> visitVariableNode: aNode [

	aNode name = 'self' ifTrue: [ ^ self ].
	aNode name = 'super' ifTrue: [ ^ undecided ].
	^ variables at: aNode name ifAbsent: [ undecided ]
]

{ #category : 'evaluating' }
SbomBaselineReader >> weigh: anObject [
	"To compare or to copy a large value takes time, each time"

	self takeSteps: (self sizeOf: anObject upTo: self class largestValue) // 100
]
