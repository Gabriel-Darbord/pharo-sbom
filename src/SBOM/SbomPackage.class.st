"
I am a package of an image, with what Monticello and Iceberg kept about how it was loaded:

- `commit`, the commit Iceberg loaded it from, or nil;
- `loadedAt`, the time Monticello loaded it, when that is all the image kept;
- `origins`, the repositories it came from;
- `isChanged`, when someone changed the code after it was loaded.

A package made by hand has neither a commit, nor a load time, nor an origin.
"
Class {
	#name : 'SbomPackage',
	#superclass : 'Object',
	#instVars : [
		'name',
		'isChanged',
		'commit',
		'loadedAt',
		'origins'
	],
	#category : 'SBOM-Image',
	#package : 'SBOM',
	#tag : 'Image'
}

{ #category : 'instance creation' }
SbomPackage class >> fromWorkingCopy: aWorkingCopy [
	"The package of a working copy of Monticello"

	| package |
	package := self named: aWorkingCopy packageName asString.
	package isChanged: aWorkingCopy modified.
	package origins: (self originsIn: aWorkingCopy repositoryGroup).
	aWorkingCopy ancestry ancestors ifNotEmpty: [ :ancestors | self read: ancestors first into: package ].
	^ package
]

{ #category : 'instance creation' }
SbomPackage class >> named: aString [

	^ self new name: aString
]

{ #category : 'private' }
SbomPackage class >> originOf: aRepository [

	^ [ SbomOrigin fromAddress: aRepository description ]
		  on: Error
		  do: [ SbomOrigin other ]
]

{ #category : 'private' }
SbomPackage class >> originsIn: aRepositoryGroup [
	"The cache of Monticello is in every group and says nothing"

	^ (aRepositoryGroup repositories
		   reject: [ :each | each isKindOf: MCCacheRepository ]
		   thenCollect: [ :each | self originOf: each ]) asArray
]

{ #category : 'private' }
SbomPackage class >> read: anAncestor into: aPackage [
	"Iceberg keeps the commit. Monticello makes up a version for the formats that have none, and dates it with the moment of the load."

	(anAncestor isKindOf: IceMCVersionInfo) ifTrue: [
			aPackage commit: anAncestor commit id asString.
			(self remotesOf: anAncestor commit repository) ifNotEmpty: [ :remotes | aPackage origins: remotes ].
			^ self ].
	(anAncestor isKindOf: MCLazyVersionInfo) ifTrue: [ aPackage loadedAt: (DateAndTime date: anAncestor date time: anAncestor time) ]
]

{ #category : 'private' }
SbomPackage class >> remotesOf: anIcebergRepository [
	"The remote named `origin` comes first. A repository registered without its files has none, and Iceberg fails when asked."

	^ [
		  (anIcebergRepository remotes asArray sorted: [ :one :other |
			   one name = 'origin' or: [ other name ~= 'origin' and: [ one name <= other name ] ] ]) collect: [ :each |
			  SbomOrigin fromAddress: each url ] ]
		  on: Error
		  do: [ #(  ) ]
]

{ #category : 'accessing' }
SbomPackage >> code [

	^ SbomCode ofLoadedPackage: name
]

{ #category : 'accessing' }
SbomPackage >> commit [

	^ commit
]

{ #category : 'accessing' }
SbomPackage >> commit: aString [

	commit := aString
]

{ #category : 'initialization' }
SbomPackage >> initialize [

	super initialize.
	isChanged := false.
	origins := #(  )
]

{ #category : 'testing' }
SbomPackage >> isChanged [

	^ isChanged
]

{ #category : 'accessing' }
SbomPackage >> isChanged: aBoolean [

	isChanged := aBoolean
]

{ #category : 'testing' }
SbomPackage >> isLoaded [
	"Whether the image kept a trace of a load. Without one, someone made the package here or filed it in."

	^ commit isNotNil or: [ loadedAt isNotNil or: [ origins isNotEmpty ] ]
]

{ #category : 'accessing' }
SbomPackage >> loadedAt [

	^ loadedAt
]

{ #category : 'accessing' }
SbomPackage >> loadedAt: aDateAndTime [

	loadedAt := aDateAndTime
]

{ #category : 'accessing' }
SbomPackage >> name [

	^ name
]

{ #category : 'accessing' }
SbomPackage >> name: aString [

	name := aString
]

{ #category : 'accessing' }
SbomPackage >> origins [

	^ origins
]

{ #category : 'accessing' }
SbomPackage >> origins: aCollection [

	origins := aCollection
]

{ #category : 'printing' }
SbomPackage >> printOn: aStream [

	super printOn: aStream.
	aStream
		nextPut: $(;
		nextPutAll: name asString;
		nextPut: $)
]
