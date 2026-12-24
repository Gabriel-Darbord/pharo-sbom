"
I am a small git repository in a temporary folder, with commits that a test makes.

```smalltalk
planted := SbomPlantedRepository new.
first := planted commit: { 'src/Tool/package.st' -> 'Package { #name : ''Tool'' }' }.
planted tag: 'v1.0.0'.
planted delete
```
"
Class {
	#name : 'SbomPlantedRepository',
	#superclass : 'Object',
	#instVars : [
		'folder',
		'repository',
		'last'
	],
	#category : 'SBOM-Tests-Support',
	#package : 'SBOM-Tests',
	#tag : 'Support'
}

{ #category : 'accessing' }
SbomPlantedRepository >> baseline: aName body: aString [
	"The files of a baseline in the folder src, to commit"

	| name |
	name := 'BaselineOf' , aName.
	^ {
		  (self packageFile: name).
		  (self
			   classFile: name
			   superclass: 'BaselineOf'
			   package: name
			   method: 'baseline: spec [ <baseline> ' , aString , ' ]') }
]

{ #category : 'private' }
SbomPlantedRepository >> classFile: aClassName superclass: aSuperclassName package: aName method: aString [

	^ 'src/' , aName , '/' , aClassName , '.class.st' -> (String streamContents: [ :stream |
			   stream
				   << 'Class { #name : ''';
				   << aClassName;
				   << ''', #superclass : ''';
				   << aSuperclassName;
				   << ''', #category : ''';
				   << aName;
				   << ''', #package : ''';
				   << aName;
				   << ''' }';
				   lf;
				   lf;
				   << '{ #category : ''accessing'' }';
				   lf;
				   << aClassName;
				   << ' >> ';
				   << aString;
				   lf ])
]

{ #category : 'accessing' }
SbomPlantedRepository >> cloneOf: anAddress [
	"Pretend that this repository was cloned from there"

	| file contents |
	file := folder / '.git' / 'config'.
	contents := file contents.
	file ensureDelete.
	file writeStreamDo: [ :stream |
			stream
				<< contents;
				<< '[remote "origin"]
	url = ';
				<< anAddress;
				lf ]
]

{ #category : 'accessing' }
SbomPlantedRepository >> commit: pairs [
	"Commit these files, each a path and its contents, and answer the name of the commit"

	^ self commit: pairs at: DateAndTime now
]

{ #category : 'accessing' }
SbomPlantedRepository >> commit: pairs at: aDateAndTime [

	| index signature commit |
	self write: pairs.
	index := repository index.
	index
		addAll;
		writeToDisk.
	signature := repository signatureWithName: 'Somebody' email: 'somebody@example.org' dateTime: aDateAndTime.
	commit := LGitCommitBuilder of: repository.
	commit
		tree: (LGitTree of: repository fromId: index writeTreeAndReturnOid);
		parents: (last ifNil: [ #(  ) ] ifNotNil: [ { (repository revparse: last hexString) } ]);
		author: signature;
		committer: signature;
		message: 'A commit';
		updateReference: 'HEAD';
		writeCommit.
	last := commit commitId.
	^ last hexString
]

{ #category : 'removing' }
SbomPlantedRepository >> delete [

	folder ensureDeleteAll
]

{ #category : 'accessing' }
SbomPlantedRepository >> folder [

	^ folder
]

{ #category : 'accessing' }
SbomPlantedRepository >> history [

	^ SbomHistory at: folder
]

{ #category : 'initialization' }
SbomPlantedRepository >> initialize [

	super initialize.
	folder := (FileLocator temp asFileReference / ('sbom-test-' , UUID new asString)) ensureCreateDirectory.
	repository := LGitRepository on: folder.
	repository init
]

{ #category : 'accessing' }
SbomPlantedRepository >> package: aName method: aString [
	"The files of a package in the folder src, with one class that has one method"

	^ {
		  (self packageFile: aName).
		  (self
			   classFile: (aName copyWithout: $-)
			   superclass: 'Object'
			   package: aName
			   method: 'answer [ ' , aString , ' ]') }
]

{ #category : 'private' }
SbomPlantedRepository >> packageFile: aName [

	^ 'src/' , aName , '/package.st' -> ('Package { #name : ''' , aName , ''' }')
]

{ #category : 'accessing' }
SbomPlantedRepository >> tag: aString [

	repository createTag: aString targetId: last force: true
]

{ #category : 'accessing' }
SbomPlantedRepository >> write: pairs [
	"Write these files, each a path and its contents, without a commit"

	pairs do: [ :each |
			| file |
			file := folder resolveString: each key.
			file parent ensureCreateDirectory.
			file ensureDelete.
			file writeStreamDo: [ :stream | stream nextPutAll: each value ] ]
]
