"
I test what a folder of a clone tells: its root, its repository and the commit it was at.
"
Class {
	#name : 'SbomCloneTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Commits',
	#package : 'SBOM-Tests',
	#tag : 'Commits'
}

{ #category : 'running' }
SbomCloneTest >> makeCloneIn: aFolder url: aString [

	| git |
	git := (aFolder / '.git') ensureCreateDirectory.
	git / 'config' writeStreamDo: [ :stream |
			stream nextPutAll: '[core]
	bare = false
[remote "fork"]
	url = git@github.com:somebody/tool.git
[remote "origin"]
	url = ' , aString , '
	fetch = +refs/heads/*:refs/remotes/origin/*
' ].
	^ git
]

{ #category : 'tests' }
SbomCloneTest >> testCommitAt [
	"The log of git says where the clone was at each moment"

	| root git clone ids |
	root := FileSystem memory root / 'tool'.
	git := self makeCloneIn: root url: 'https://github.com/owner/tool.git'.
	ids := #( $a $b ) collect: [ :each | String new: 40 withAll: each ].
	(git / 'logs') ensureCreateDirectory.
	git / 'logs' / 'HEAD' writeStreamDo: [ :stream |
			stream
				<< (String new: 40 withAll: $0);
				space;
				<< ids first;
				<< ' Some Body <somebody@example.org> 1000 +0200';
				tab;
				<< 'clone: from somewhere';
				lf;
				<< ids first;
				space;
				<< ids second;
				<< ' Some Body <somebody@example.org> 2000 +0200';
				tab;
				<< 'checkout: moving from 1 to 2';
				lf ].
	clone := SbomClone around: root.
	self assert: (clone commitAt: (DateAndTime fromUnixTime: 500)) isNil.
	self assert: (clone commitAt: (DateAndTime fromUnixTime: 1500)) equals: ids first.
	self assert: (clone commitAt: (DateAndTime fromUnixTime: 2500)) equals: ids second
]

{ #category : 'tests' }
SbomCloneTest >> testFolderOutsideAClone [

	self assert: (SbomClone around: (FileSystem memory root / 'work') ensureCreateDirectory) isNil.
	self assert: (SbomClone around: FileSystem memory root / 'nowhere') isNil
]

{ #category : 'tests' }
SbomCloneTest >> testOrigin [

	| root clone |
	root := FileSystem memory root / 'work' / 'tool'.
	self makeCloneIn: root url: 'https://user:secret@github.com/owner/tool.git'.
	(root / 'src') ensureCreateDirectory.
	clone := SbomClone around: root / 'src'.
	self assert: clone directory equals: 'src'.
	self assert: clone origin key equals: 'github.com/owner/tool'.
	self assert: clone origin directory equals: 'src'.
	self assert: clone root equals: root
]

{ #category : 'tests' }
SbomCloneTest >> testSecondWorkingFolder [
	"In a worktree, .git is a file, and the configuration is in the first clone"

	| root second git |
	root := FileSystem memory root / 'work' / 'tool'.
	second := (root parent / 'second') ensureCreateDirectory.
	git := self makeCloneIn: root url: 'https://github.com/owner/tool.git'.
	(git / 'worktrees' / 'second') ensureCreateDirectory.
	git / 'worktrees' / 'second' / 'commondir' writeStreamDo: [ :stream | stream nextPutAll: '../..' ].
	second / '.git' writeStreamDo: [ :stream | stream nextPutAll: 'gitdir: /work/tool/.git/worktrees/second' ].
	self assert: (SbomClone around: second) origin key equals: 'github.com/owner/tool'
]
