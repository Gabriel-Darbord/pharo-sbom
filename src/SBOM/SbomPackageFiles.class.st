"
I read the code of packages from their files, in the Tonel or the FileTree format.

```smalltalk
(SbomPackageFiles in: '/path/to/clone/src' asFileReference) codeOf: 'Mustache-Core'
```

The folder can be on disk or in memory. A package that is not in the folder has no code: I answer nil.
"
Class {
	#name : 'SbomPackageFiles',
	#superclass : 'Object',
	#instVars : [
		'folder'
	],
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'instance creation' }
SbomPackageFiles class >> in: aFileReference [

	^ self new setFolder: aFileReference
]

{ #category : 'accessing' }
SbomPackageFiles >> codeOf: aPackageName [
	"The code of the package, or nil when the folder does not hold it"

	^ (self definitionsOf: aPackageName) ifNotNil: [ :definitions | SbomCode ofDefinitions: definitions ]
]

{ #category : 'accessing' }
SbomPackageFiles >> definitionsOf: aPackageName [

	^ (self readerFor: aPackageName) ifNotNil: [ :reader |
			  reader loadDefinitions.
			  reader definitions ]
]

{ #category : 'private' }
SbomPackageFiles >> fileTreeReaderClass [
	"Pharo 14 gave the class another name"

	^ self class environment at: #MCFileTreeReader ifAbsent: [ self class environment at: #MCFileTreeStCypressReader ]
]

{ #category : 'private' }
SbomPackageFiles >> inheritedMethodsOf: aClassDefinition in: definitions below: aCollection [

	| parent |
	parent := aClassDefinition superclassName asString.
	(parent = 'BaselineOf' or: [ (parent beginsWith: 'BaselineOf') not ]) ifTrue: [ ^ Dictionary new ].
	^ (self methodsOfClass: parent in: definitions below: aCollection) ifNil: [
		  (self methodsOfClass: parent in: (self definitionsOf: parent) below: aCollection) ifNil: [ Dictionary new ] ]
]

{ #category : 'testing' }
SbomPackageFiles >> isPackage: aFolder [

	^ (aFolder basename endsWith: '.package') or: [ (aFolder / 'package.st') exists ]
]

{ #category : 'accessing' }
SbomPackageFiles >> methodsOfBaseline: aBaselineName [
	"The source of the methods of the baseline by selector, or nil. A baseline can inherit from another one in the same folder."

	^ self methodsOfClass: 'BaselineOf' , aBaselineName in: (self definitionsOf: 'BaselineOf' , aBaselineName) below: #(  )
]

{ #category : 'private' }
SbomPackageFiles >> methodsOfClass: aClassName in: definitionsOrNil below: aCollection [
	"aCollection holds the names of the subclasses I come from, because files can say that two classes inherit from each other"

	| definition methods |
	(definitionsOrNil isNil or: [ aCollection includes: aClassName ]) ifTrue: [ ^ nil ].
	definition := definitionsOrNil detect: [ :each | each isClassDefinition and: [ each className = aClassName ] ] ifNone: [ ^ nil ].
	methods := self inheritedMethodsOf: definition in: definitionsOrNil below: aCollection , { aClassName }.
	definitionsOrNil
		select: [ :each | each isMethodDefinition and: [ each className = aClassName and: [ each classIsMeta not ] ] ]
		thenDo: [ :each | methods at: each selector put: each source ].
	^ methods
]

{ #category : 'accessing' }
SbomPackageFiles >> packageNames [

	^ folder directories select: [ :each | self isPackage: each ] thenCollect: [ :each | each basename withoutSuffix: '.package' ]
]

{ #category : 'private' }
SbomPackageFiles >> readerFor: aPackageName [

	(folder / aPackageName) isDirectory ifTrue: [ ^ TonelReader on: folder fileName: aPackageName ].
	^ (folder / (aPackageName , '.package')) isDirectory ifTrue: [
		  self fileTreeReaderClass on: folder fileName: aPackageName , '.package' ]
]

{ #category : 'initialization' }
SbomPackageFiles >> setFolder: aFileReference [

	folder := aFileReference
]
