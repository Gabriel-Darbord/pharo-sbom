"
I am one difference of a component between two CycloneDX files: an aspect, such as `version`, with its texts before and after.
"
Class {
	#name : 'SbomChange',
	#superclass : 'Object',
	#instVars : [
		'component',
		'aspect',
		'before',
		'after'
	],
	#category : 'SBOM-CycloneDX',
	#package : 'SBOM',
	#tag : 'CycloneDX'
}

{ #category : 'instance creation' }
SbomChange class >> of: aComponent aspect: aString from: aCollection to: anotherCollection [

	^ self new
		  setComponent: aComponent
		  aspect: aString
		  before: aCollection
		  after: anotherCollection
]

{ #category : 'accessing' }
SbomChange >> after [
	"The texts of the aspect in the newer file"

	^ after
]

{ #category : 'accessing' }
SbomChange >> aspect [

	^ aspect
]

{ #category : 'accessing' }
SbomChange >> before [
	"The texts of the aspect in the older file"

	^ before
]

{ #category : 'accessing' }
SbomChange >> component [
	"The component in the newer file"

	^ component
]

{ #category : 'printing' }
SbomChange >> printOn: aStream [

	super printOn: aStream.
	aStream nextPut: $(.
	self writeOn: aStream.
	aStream nextPut: $)
]

{ #category : 'initialization' }
SbomChange >> setComponent: aComponent aspect: aString before: aCollection after: anotherCollection [

	component := aComponent.
	aspect := aString.
	before := aCollection.
	after := anotherCollection
]

{ #category : 'printing' }
SbomChange >> writeOn: aStream [
	"A single value as `old -> new`, and a list by what it won and lost"

	aStream
		<< component displayName;
		<< ' ';
		<< aspect;
		<< ': '.
	(before size > 1 or: [ after size > 1 ])
		ifTrue: [
				((after difference: before) collect: [ :each | '+' , each ]) asArray
				, ((before difference: after) collect: [ :each | '-' , each ]) asArray
					do: [ :each | aStream << each ]
					separatedBy: [ aStream space ] ]
		ifFalse: [
				aStream
					<< (before ifEmpty: [ 'nothing' ] ifNotEmpty: [ before first ]);
					<< ' -> ';
					<< (after ifEmpty: [ 'nothing' ] ifNotEmpty: [ after first ]) ]
]
