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

	^ (self readerFor: aPackageName) ifNotNil: [ :reader |
			  reader loadDefinitions.
			  SbomCode ofDefinitions: reader definitions ]
]

{ #category : 'private' }
SbomPackageFiles >> fileTreeReaderClass [
	"Pharo 14 gave the class another name"

	^ self class environment at: #MCFileTreeReader ifAbsent: [ self class environment at: #MCFileTreeStCypressReader ]
]

{ #category : 'testing' }
SbomPackageFiles >> isPackage: aFolder [

	^ (aFolder basename endsWith: '.package') or: [ (aFolder / 'package.st') exists ]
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
