"
I check in a real image that a bill reports a package changed after its load, and a package made by hand. I load a project, change it and make a package, so run me only in an image that is thrown away. `checks/changes/run.sh` does it:

```smalltalk
SbomChangeCheck new run; problems
```
"
Class {
	#name : 'SbomChangeCheck',
	#superclass : 'Object',
	#instVars : [
		'problems'
	],
	#category : 'SBOM-Checks',
	#package : 'SBOM-Checks'
}

{ #category : 'private' }
SbomChangeCheck >> document [
	"Without the network nothing shows that the project is public, so its name is asked for"

	^ Sbom new showPrivate ofImage documentIn: SbomDocument specVersions last
]

{ #category : 'private' }
SbomChangeCheck >> expect: aCollection in: aSituation [

	| project changed |
	project := self document components
		           detect: [ :each | each name = 'NeoJSON' ]
		           ifNone: [ ^ problems add: 'NeoJSON is not in the bill ' , aSituation ].
	changed := (project propertiesNamed: 'pharo:package:changed') asArray.
	changed = aCollection ifFalse: [ problems add: 'The changed packages ' , aSituation , ' are ' , changed printString ]
]

{ #category : 'private' }
SbomChangeCheck >> expectNoOriginOf: aPackageName [

	| component |
	component := self document components
		             detect: [ :each | each name = aPackageName ]
		             ifNone: [ ^ problems add: aPackageName , ' is not in the bill' ].
	((component propertiesNamed: 'pharo:known:origin') allSatisfy: [ :each | each beginsWith: 'unknown: ' ]) ifFalse: [
		problems add: aPackageName , ' has an origin' ]
]

{ #category : 'initialization' }
SbomChangeCheck >> initialize [

	super initialize.
	problems := OrderedCollection new
]

{ #category : 'private' }
SbomChangeCheck >> makePackageByHand [

	(Object << #SbomMadeByHand)
		package: 'Made-By-Hand';
		install
]

{ #category : 'accessing' }
SbomChangeCheck >> problems [
	"One sentence for each thing that the bill does not say as it is"

	^ problems
]

{ #category : 'running' }
SbomChangeCheck >> run [

	Metacello new
		baseline: 'NeoJSON';
		repository: 'github://svenvc/NeoJSON:v17/repository';
		load.
	self expect: #(  ) in: 'after the load'.
	(self class environment at: #NeoJSONReader) compile: 'answerByHand ^ 42' classified: 'accessing'.
	self expect: #( 'Neo-JSON-Core' ) in: 'after a change'.
	self makePackageByHand.
	self expectNoOriginOf: 'Made-By-Hand'
]
