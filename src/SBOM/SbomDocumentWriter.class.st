"
I make the `SbomDocument` of a bill, in a version of CycloneDX from 1.4 to 1.7. An older version says less: it has no place for the commit in the form of Software Heritage, for example.

What CycloneDX has no field for goes in properties whose names start with `pharo:`. Those that start with `pharo:known:` say how a thing is known: `read`, `computed` or `unknown`, a colon and the reason.

A hidden project gets no name, no address, no version, no commit and no package names. `SbomLeakCheck` reads the document at the end, and nothing is made when it finds something private.

```smalltalk
(SbomDocumentWriter write: Sbom new ofImage in: '1.6') json
```
"
Class {
	#name : 'SbomDocumentWriter',
	#superclass : 'Object',
	#instVars : [
		'bill',
		'specVersion',
		'leakCheck',
		'current',
		'properties'
	],
	#category : 'SBOM-CycloneDX',
	#package : 'SBOM',
	#tag : 'CycloneDX'
}

{ #category : 'writing' }
SbomDocumentWriter class >> write: aBill in: aSpecVersion [
	"The document of the bill in that version of CycloneDX"

	^ (self new setBill: aBill specVersion: aSpecVersion) document
]

{ #category : 'private' }
SbomDocumentWriter >> add: aName value: aStringOrNil [
	"A property of the current component"

	aStringOrNil ifNotNil: [
			properties add: (self dictionaryWith: {
						 ('name' -> aName).
						 ('value' -> aStringOrNil) }) ]
]

{ #category : 'private' }
SbomDocumentWriter >> addHowIsKnown: aName as: aFact [

	self add: 'pharo:known:' , aName value: (String streamContents: [ :stream |
				 stream
					 nextPutAll: aFact certainty;
					 nextPutAll: ': ';
					 nextPutAll: (leakCheck clean: aFact explanation) ])
]

{ #category : 'graph' }
SbomDocumentWriter >> compositions [
	"Without this, a component that is listed without dependencies says that it has none"

	| known unknown compositions |
	known := bill everything select: [ :each | each knowsNeeds ].
	unknown := bill everything reject: [ :each | each knowsNeeds ].
	compositions := OrderedCollection new.
	{
		('complete' -> known).
		('unknown' -> unknown) } do: [ :each |
			each value ifNotEmpty: [ :components |
					compositions add: (self dictionaryWith: {
								 ('aggregate' -> each key).
								 ('dependencies' -> (components collect: [ :component | component reference ] as: Array)) }) ] ].
	^ compositions asArray
]

{ #category : 'graph' }
SbomDocumentWriter >> dependencies [

	| found |
	found := bill everything collect: [ :each | self dependenciesOf: each reference on: each needs ] as: OrderedCollection.
	bill subject ifNil: [ found addFirst: (self dependenciesOf: self imageReference on: bill roots) ].
	^ found asArray
]

{ #category : 'graph' }
SbomDocumentWriter >> dependenciesOf: aReference on: aCollection [

	| dependency |
	dependency := self dictionaryWith: { ('ref' -> aReference) }.
	aCollection ifNotEmpty: [ dependency at: 'dependsOn' put: (aCollection collect: [ :each | each reference ] as: Array) sort ].
	^ dependency
]

{ #category : 'visiting' }
SbomDocumentWriter >> describe: aProject [

	aProject origin ifNotNil: [ :origin | origin path ifNotNil: [ self put: origin owner at: 'group' ] ].
	self put: aProject displayName at: 'name'.
	self put: (aProject version value ifNil: [ aProject commit value ]) at: 'version'.
	self putHashOf: aProject.
	self putLicenceOf: aProject.
	self putPackageUrlOf: aProject.
	self putCommitOf: aProject.
	self putChangesOf: aProject.
	self putOriginOf: aProject.
	self addHowIsKnown: 'origin' as: aProject provenance.
	self addHowIsKnown: 'commit' as: aProject commit.
	self addHowIsKnown: 'version' as: aProject version.
	self describeContentsOf: aProject
]

{ #category : 'visiting' }
SbomDocumentWriter >> describeContentsOf: aProject [

	aProject references do: [ :each | self add: 'pharo:requested' value: each ].
	aProject baselineNames do: [ :each |
		(aProject loadsOf: each) ifNotNil: [ :loads | self add: 'pharo:loaded' value: 'BaselineOf' , each , ': ' , (', ' join: loads) ] ].
	aProject systems do: [ :each | self add: 'pharo:system' value: each ].
	aProject packages do: [ :each | self add: 'pharo:package' value: each name ].
	aProject changedPackages do: [ :each | self add: 'pharo:package:changed' value: each name ]
]

{ #category : 'visiting' }
SbomDocumentWriter >> describeHidden: aProject [

	self put: aProject displayName at: 'name'.
	self putHashOf: aProject.
	self putLicenceOf: aProject.
	self add: 'pharo:package:count' value: aProject packages size asString.
	self addHowIsKnown: 'origin' as: aProject publicity
]

{ #category : 'private' }
SbomDocumentWriter >> dictionaryWith: associations [

	^ OrderedDictionary newFrom: associations
]

{ #category : 'writing' }
SbomDocumentWriter >> document [

	| contents document |
	contents := OrderedDictionary new.
	contents
		at: 'bomFormat' put: 'CycloneDX';
		at: 'specVersion' put: specVersion;
		at: 'serialNumber' put: 'urn:uuid:' , bill serialNumber;
		at: 'version' put: 1;
		at: 'metadata' put: self metadata;
		at: 'components' put: (bill components collect: [ :each | each acceptVisitor: self ] as: Array);
		at: 'dependencies' put: self dependencies;
		at: 'compositions' put: self compositions.
	document := SbomDocument on: contents.
	leakCheck check: document.
	^ document
]

{ #category : 'visiting' }
SbomDocumentWriter >> filesOf: aLibrary [
	"A file for each name, because a scanner looks for a file by its name"

	| files |
	files := OrderedCollection new.
	aLibrary files keysAndValuesDo: [ :hash :names |
			names do: [ :name |
					files add: (self dictionaryWith: {
								 ('type' -> 'file').
								 ('bom-ref' -> ('file:' , name)).
								 ('name' -> name).
								 ('hashes' -> (self hashes: hash)) }) ] ].
	^ files asArray
]

{ #category : 'visiting' }
SbomDocumentWriter >> finish: aComponent [
	"The notes and the properties, which every component can have"

	aComponent notes do: [ :each | self add: 'pharo:note' value: (leakCheck clean: each) ].
	self put: properties asArray at: 'properties'.
	^ current
]

{ #category : 'testing' }
SbomDocumentWriter >> has: aSpecVersion [
	"Whether the document can hold what came with that version of CycloneDX"

	^ specVersion >= aSpecVersion
]

{ #category : 'visiting' }
SbomDocumentWriter >> hashes: aStringOrNil [

	^ aStringOrNil ifNotNil: [ :hash |
			  { (self dictionaryWith: {
					   ('alg' -> 'SHA-256').
					   ('content' -> hash) }) } ]
]

{ #category : 'metadata' }
SbomDocumentWriter >> imageReference [

	^ 'image'
]

{ #category : 'metadata' }
SbomDocumentWriter >> metadata [

	| metadata |
	metadata := OrderedDictionary new.
	metadata at: 'timestamp' put: self timestamp.
	(self has: '1.5') ifTrue: [ metadata at: 'lifecycles' put: { (self dictionaryWith: { ('phase' -> self phase) }) } ].
	metadata
		at: 'tools' put: self tools;
		at: 'component' put: self subject.
	^ metadata
]

{ #category : 'metadata' }
SbomDocumentWriter >> phase [
	"An image was built already, and a folder was not"

	^ bill subject ifNil: [ 'post-build' ] ifNotNil: [ 'pre-build' ]
]

{ #category : 'private' }
SbomDocumentWriter >> put: aValue at: aString [
	"CycloneDX has no empty values: a thing is there or it is not"

	aValue isEmptyOrNil ifFalse: [ current at: aString put: aValue ]
]

{ #category : 'visiting' }
SbomDocumentWriter >> putChangesOf: aProject [

	| changed |
	changed := aProject packages select: [ :each | each isChanged ].
	changed ifEmpty: [ ^ self ].
	self
		put:
		(self dictionaryWith: { ('notes' -> ('Changed after the load: ' , (', ' join: (changed collect: [ :each | each name ])))) })
		at: 'pedigree'
]

{ #category : 'visiting' }
SbomDocumentWriter >> putCommitOf: aComponent [
	"Software Heritage names a commit by the same digits as git"

	aComponent commit ifKnown: [ :commit |
			(self has: '1.6') ifTrue: [ self put: { ('swh:1:rev:' , commit) } at: 'swhid' ].
			self add: 'pharo:commit' value: commit ]
]

{ #category : 'visiting' }
SbomDocumentWriter >> putHashOf: aComponent [

	self put: (self hashes: aComponent contentHash value) at: 'hashes'
]

{ #category : 'visiting' }
SbomDocumentWriter >> putLicenceOf: aComponent [

	| licence |
	aComponent licence isUnknown ifTrue: [ ^ self ].
	licence := self dictionaryWith: { ('id' -> aComponent licence value) }.
	(self has: '1.6') ifTrue: [ licence at: 'acknowledgement' put: 'declared' ].
	self put: { (self dictionaryWith: { ('license' -> licence) }) } at: 'licenses'
]

{ #category : 'visiting' }
SbomDocumentWriter >> putOriginOf: aComponent [

	| origin |
	(origin := aComponent origin) ifNil: [ ^ self ].
	origin isDisk ifTrue: [ ^ self ].
	self
		put: { (self dictionaryWith: {
					 ('type' -> (origin isWeb
						   ifTrue: [ 'distribution' ]
						   ifFalse: [ 'vcs' ])).
					 ('url' -> origin repositoryUrl) }) }
		at: 'externalReferences'
]

{ #category : 'visiting' }
SbomDocumentWriter >> putPackageUrlOf: aComponent [

	aComponent packageUrl ifNotNil: [ :url | self put: url asString at: 'purl' ]
]

{ #category : 'initialization' }
SbomDocumentWriter >> setBill: aBill specVersion: aString [

	(SbomDocument specVersions includes: aString) ifFalse: [
		SbomError signal: 'CycloneDX ' , aString asString , ' cannot be written, only ' , (', ' join: SbomDocument specVersions) ].
	bill := aBill.
	specVersion := aString.
	leakCheck := SbomLeakCheck for: aBill
]

{ #category : 'visiting' }
SbomDocumentWriter >> start: aComponent [

	current := self dictionaryWith: {
			           ('type' -> 'library').
			           ('bom-ref' -> aComponent reference) }.
	properties := OrderedCollection new.
	self add: 'pharo:kind' value: aComponent kind
]

{ #category : 'metadata' }
SbomDocumentWriter >> subject [
	"The project of a folder, or the image"

	bill subject ifNotNil: [ :project |
			^ (project acceptVisitor: self)
				  at: 'type' put: 'application';
				  yourself ].
	current := self dictionaryWith: {
			           ('type' -> 'application').
			           ('bom-ref' -> self imageReference).
			           ('name' -> bill name) }.
	bill projects detect: [ :each | each isPharo ] ifFound: [ :pharo | self put: pharo version value at: 'version' ].
	^ current
]

{ #category : 'metadata' }
SbomDocumentWriter >> timestamp [
	"In the time of Greenwich, to the second"

	| utc |
	utc := bill createdAt asUTC.
	^ String streamContents: [ :stream |
			  stream nextPutAll: utc asDate yyyymmdd.
			  stream nextPut: $T.
			  {
				  utc hour.
				  utc minute.
				  utc second } do: [ :each | stream nextPutAll: (each asString padLeftTo: 2 with: $0) ] separatedBy: [ stream nextPut: $: ].
			  stream nextPut: $Z ]
]

{ #category : 'metadata' }
SbomDocumentWriter >> tools [
	"This library. The first versions of CycloneDX had a form of their own for a tool."

	| links |
	links := { (self dictionaryWith: {
			          ('type' -> 'vcs').
			          ('url' -> 'https://github.com/Gabriel-Darbord/pharo-sbom') }) }.
	(self has: '1.5') ifFalse: [
			^ { (self dictionaryWith: {
					   ('vendor' -> 'Gabriel-Darbord').
					   ('name' -> 'pharo-sbom').
					   ('externalReferences' -> links) }) } ].
	^ self dictionaryWith: { ('components' -> { (self dictionaryWith: {
				    ('type' -> 'application').
				    ('group' -> 'Gabriel-Darbord').
				    ('name' -> 'pharo-sbom').
				    ('externalReferences' -> links) }) }) }
]

{ #category : 'visiting' }
SbomDocumentWriter >> visitLibrary: aLibrary [

	self start: aLibrary.
	self put: aLibrary name at: 'name'.
	self put: aLibrary version value at: 'version'.
	self putHashOf: aLibrary.
	self put: aLibrary cpe at: 'cpe'.
	self putPackageUrlOf: aLibrary.
	self put: (self filesOf: aLibrary) at: 'components'.
	self addHowIsKnown: 'version' as: aLibrary version.
	self addHowIsKnown: 'licence' as: aLibrary licence.
	^ self finish: aLibrary
]

{ #category : 'visiting' }
SbomDocumentWriter >> visitLoosePackage: aPackage [

	self start: aPackage.
	self put: aPackage name at: 'name'.
	self putHashOf: aPackage.
	self addHowIsKnown: 'origin' as: aPackage provenance.
	^ self finish: aPackage
]

{ #category : 'visiting' }
SbomDocumentWriter >> visitMachine: aMachine [

	self start: aMachine.
	self put: aMachine origin owner at: 'group'.
	self put: aMachine name at: 'name'.
	self put: aMachine version value at: 'version'.
	self putPackageUrlOf: aMachine.
	self putCommitOf: aMachine.
	self putOriginOf: aMachine.
	self addHowIsKnown: 'origin' as: aMachine provenance.
	self addHowIsKnown: 'commit' as: aMachine commit.
	self addHowIsKnown: 'version' as: aMachine version.
	self addHowIsKnown: 'licence' as: aMachine licence.
	^ self finish: aMachine
]

{ #category : 'visiting' }
SbomDocumentWriter >> visitProject: aProject [

	self start: aProject.
	aProject isHidden
		ifTrue: [ self describeHidden: aProject ]
		ifFalse: [ self describe: aProject ].
	self addHowIsKnown: 'licence' as: aProject licence.
	self addHowIsKnown: 'dependencies' as: aProject dependencies.
	^ aProject isHidden
		  ifTrue: [
				  self put: properties asArray at: 'properties'.
				  current ]
		  ifFalse: [ self finish: aProject ]
]
