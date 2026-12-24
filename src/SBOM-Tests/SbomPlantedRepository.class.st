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
SbomPlantedRepository >> commit: pairs [
	"Commit these files, each a path and its contents, and answer the name of the commit"

	^ self commit: pairs at: DateAndTime now
]

{ #category : 'accessing' }
SbomPlantedRepository >> commit: pairs at: aDateAndTime [

	| index signature commit |
	pairs do: [ :each |
			| file |
			file := folder resolveString: each key.
			file parent ensureCreateDirectory.
			file ensureDelete.
			file writeStreamDo: [ :stream | stream nextPutAll: each value ] ].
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

{ #category : 'initialization' }
SbomPlantedRepository >> initialize [

	super initialize.
	folder := (FileLocator temp asFileReference / ('sbom-test-' , UUID new asString)) ensureCreateDirectory.
	repository := LGitRepository on: folder.
	repository init
]

{ #category : 'accessing' }
SbomPlantedRepository >> tag: aString [

	repository createTag: aString targetId: last force: true
]
