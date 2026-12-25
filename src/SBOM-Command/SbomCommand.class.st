"
I am the command `sbom` of an image without a window:

```bash
pharo --headless Pharo.image sbom --network --output bom.json
```

I write the CycloneDX file to `--output`, or to the standard output without it. What is unknown goes to the standard error, for a person to read. My exit status says to a script how it went:
- 0: everything is known;
- 1: the command failed, and there is no file;
- 2: the file is there, and something in it is unknown.

Pharo 13 needs one more word: `pharo --headless Pharo.image clap sbom --network`.
"
Class {
	#name : 'SbomCommand',
	#superclass : 'ClapApplication',
	#category : 'SBOM-Command',
	#package : 'SBOM-Command'
}

{ #category : 'command line' }
SbomCommand class >> commandSpecification [

	<commandline>
	^ (ClapCommandSpec id: #sbom)
		  description: 'Writes the software bill of materials of this image, or of a project in a folder, in CycloneDX';
		  commandClass: self;
		  addHelp;
		  addFlagWithPositional: #output description: 'The file to write. Without it, the standard output.';
		  addFlagWithPositional: #format description: 'The version of CycloneDX: 1.4, 1.5, 1.6 or 1.7. Without it, 1.7.';
		  addFlag: #network description: 'Ask the servers of the projects for their commits, tags and licences';
		  addFlag: #'show-private' description: 'Name the repositories that nothing shows to be public';
		  addFlagWithPositional: #name description: 'What the file calls the image or the project';
		  addFlagWithPositional: #folder description: 'Describe the project in this folder instead of the image, without loading it';
		  addFlagWithPositional: #baselines description: 'With --folder: the baselines to read, separated by commas. Without it, all.';
		  addFlagWithPositional: #groups description: 'With --folder: the groups to load, separated by commas';
		  addFlagWithPositional: #pharo
		  description: 'With --folder: the version of Pharo, such as 14. Without it, the one of this image.';
		  addFlagWithPositional: #compare description: 'Print what changed since this older CycloneDX file';
		  addFlagWithPositional: #accept description: 'Components, separated by commas, that may have something unknown';
		  addFlag: #licences description: 'Count an unknown licence as something unknown';
		  yourself
]

{ #category : 'private' }
SbomCommand >> bill [

	| sbom |
	sbom := Sbom new.
	(self hasFlag: #network) ifTrue: [ sbom allowNetwork ].
	(self hasFlag: #'show-private') ifTrue: [ sbom showPrivate ].
	self valueOf: #name ifPresent: [ :name | sbom name: name ].
	self valueOf: #pharo ifPresent: [ :version | sbom pharoVersion: (self pharoVersionFrom: version) ].
	sbom
		baselines: (self listOf: #baselines);
		groups: (self listOf: #groups).
	^ (self valueOf: #folder ifPresent: [ :path | sbom ofFolder: (self folderAt: path) ]) ifNil: [ sbom ofImage ]
]

{ #category : 'executing' }
SbomCommand >> execute [

	| status |
	status := [ self run ]
		          on: Error
		          do: [ :error |
				          self report: error messageText asString.
				          1 ].
	self context exit: status
]

{ #category : 'private' }
SbomCommand >> folderAt: aPath [

	| folder |
	folder := FileLocator workingDirectory asFileReference resolveString: aPath.
	folder isDirectory ifFalse: [ SbomError signal: 'There is no folder ' , aPath ].
	^ folder
]

{ #category : 'private' }
SbomCommand >> lineFor: aComponent gaps: aDictionary checkedBy: aLeakCheck [
	"This can end in a public log, like the file"

	^ String streamContents: [ :stream |
			  stream << aComponent displayName.
			  aDictionary keysAndValuesDo: [ :name :fact |
					  stream
						  lf;
						  << '  ';
						  << name;
						  << ': ';
						  << (aLeakCheck clean: fact explanation) ] ]
]

{ #category : 'private' }
SbomCommand >> listOf: aFlag [
	"The parts of the text after the flag, empty without the flag"

	^ (self valueOf: aFlag ifPresent: [ :text | (text substrings: ',') collect: [ :each | each trimBoth ] ]) ifNil: [ #(  ) ]
]

{ #category : 'private' }
SbomCommand >> pharoVersionFrom: aString [
	"The number before the first dot"

	| digits |
	digits := aString copyUpTo: $..
	(digits isNotEmpty and: [ digits isAllDigits ]) ifFalse: [ SbomError signal: 'Not a version of Pharo: ' , aString ].
	^ digits asInteger
]

{ #category : 'private' }
SbomCommand >> report: aString [

	self context stderr
		nextPutAll: aString;
		nextPut: Character lf;
		flush
]

{ #category : 'executing' }
SbomCommand >> run [
	"Answer the exit status"

	| older bill document |
	older := self valueOf: #compare ifPresent: [ :path | SbomDocument fromFile: path asFileReference ].
	bill := self bill.
	document := bill documentIn:
		            ((self valueOf: #format ifPresent: [ :version | version ]) ifNil: [ SbomDocument specVersions last ]).
	self write: document.
	older ifNotNil: [ self report: (older compareWith: document) asString ].
	^ self statusAfterReportOf: bill
]

{ #category : 'private' }
SbomCommand >> statusAfterReportOf: aBill [
	"0 when everything is known, or accepted, and 2 when not"

	| accepted unknown check |
	accepted := (self listOf: #accept) collect: [ :each | each asLowercase ].
	unknown := self unknownIn: aBill.
	check := SbomLeakCheck for: aBill.
	self report: (self summaryOf: aBill unknown: unknown).
	unknown do: [ :each | self report: (self lineFor: each key gaps: each value checkedBy: check) ].
	^ (unknown allSatisfy: [ :each | accepted includes: each key displayName asLowercase ])
		  ifTrue: [ 0 ]
		  ifFalse: [ 2 ]
]

{ #category : 'private' }
SbomCommand >> summaryOf: aBill unknown: aCollection [

	^ '{1} components, {2} with something unknown, {3} without a known licence' format: {
			  aBill everything size.
			  aCollection size.
			  aBill unknownLicences size }
]

{ #category : 'private' }
SbomCommand >> unknownIn: aBill [
	"The components with something unknown, each with the facts by their name"

	| found |
	found := OrderedDictionary new.
	aBill gaps do: [ :each | found at: each key put: each value ].
	(self hasFlag: #licences) ifTrue: [
		aBill unknownLicences do: [ :each | (found at: each ifAbsentPut: [ OrderedDictionary new ]) at: 'licence' put: each licence ] ].
	^ found associations
]

{ #category : 'private' }
SbomCommand >> valueOf: aFlag ifPresent: aBlock [
	"What aBlock answers for the text after the flag, or nil without the flag"

	| value |
	self positional: aFlag ifPresent: [ :text | value := aBlock value: text ].
	^ value
]

{ #category : 'private' }
SbomCommand >> write: aDocument [

	(self valueOf: #output ifPresent: [ :path |
			 aDocument writeTo: (FileLocator workingDirectory asFileReference resolveString: path).
			 path ]) ifNil: [
			self context stdout
				nextPutAll: aDocument json;
				flush ]
]
