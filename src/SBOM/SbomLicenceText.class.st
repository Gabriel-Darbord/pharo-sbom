"
I am the text of a licence file, and I find its SPDX name when it is a text I know.

```smalltalk
(SbomLicenceText on: 'LICENSE' asFileReference contents) licence value. """"'MIT'""""
```

A text is known when all its words are those of the licence, in the same order. Letter case, line breaks, punctuation and the numbers of a list do not count. Around the text I accept a title, the lines of the copyright, and the note of Apache on how to apply the licence. With anything else the answer is unknown, because the other words can change what the licence allows.

The files of GPL, LGPL and AGPL are unknown too, with a reason: the same file is used for `GPL-3.0-only` and for `GPL-3.0-or-later`.

`fingerprints` holds a SHA-256 for each known text. They were made from the texts of the SPDX project, at version v3.27.0 of https://github.com/spdx/license-list-data, with `fingerprintOf:named:`.
"
Class {
	#name : 'SbomLicenceText',
	#superclass : 'Object',
	#instVars : [
		'lines',
		'words',
		'lineOfWord'
	],
	#category : 'SBOM-Details',
	#package : 'SBOM',
	#tag : 'Details'
}

{ #category : 'accessing' }
SbomLicenceText class >> fingerprintOf: aString named: anId [
	"The line of `fingerprints` for a text of SPDX, without its title and its copyright. The licence of Apache ends before its note on how to apply it."

	| words last |
	words := (self on: aString) wordsOfBody.
	last := words size.
	1 to: words size - 4 do: [ :index |
	(words copyFrom: index to: index + 4) = #( 'end' 'of' 'terms' 'and' 'conditions' ) ifTrue: [ last := index + 4 ] ].
	words := words first: last.
	^ {
		  anId.
		  (' ' join: (words first: 6)).
		  words size.
		  (self hashOf: words) }
]

{ #category : 'accessing' }
SbomLicenceText class >> fingerprints [
	"For each known text: its SPDX name, its first words, how many words it has, and their SHA-256"

	^ #(
		#( '0BSD' 'permission to use copy modify and' 98
			'25a274d52b3014d9bd64e0f3362fd279ac1655f163d5c518f6b9f6c43354802c' )
		#( 'Apache-2.0' 'version 2 0 january 2004 http' 1420
			'a5e5c92eea4adf5ed8b2ae4233e3498d3b0eb529645122e23a9d4585113cdd90' )
		#( 'BSD-2-Clause' 'redistribution and use in source and' 184
			'986c3c3199a93b916c8f2e0aeed57819bcbdcb2cd9d99902dcc9d74b53f93a74' )
		#( 'BSD-3-Clause' 'redistribution and use in source and' 211
			'1ab4b0d317c894ec237bc4ed27ffc5f484b51931291343f6eb5f81e19f7c936d' )
		#( 'BSL-1.0' 'boost software license version 1 0' 214
			'5fcf89bde8c0c2deb999f4cc626e1aebf90e80fdc5cd334dae008152ef4a1ded' )
		#( 'CC-BY-4.0' 'creative commons attribution 4 0 international' 2538
			'd6a16d0e830459c775243d7b463593f9d02c353dadefd8254994caf063c78fc1' )
		#( 'CC0-1.0' 'creative commons legal code cc0 1' 1078
			'51c4bf27767d074bdefc84db7420b4c55e27827dac6d8de3ef0d37b2042fb6fa' )
		#( 'CECILL-2.1' 'cecill free software license agreement version' 3489
			'48085c40035bec66effe27d13499091079b05f131627390c48dbb2d8cad376a2' )
		#( 'CECILL-B' 'cecill b free software license agreement' 3376
			'6fa4cf883f886a3fa56a6a2aa977a849839be846879b47996be2fa8f15bf4bac' )
		#( 'CECILL-C' 'cecill c free software license agreement' 3457
			'523578a58c6655f34a7d22b6a93c004e53bff94325467764aa34b72789515efd' )
		#( 'EPL-1.0' 'eclipse public license v 1 0' 1699
			'83a718d46db3042dad63931aa7a0db3c4cc4dac97eed7f1113de5cff8d83b8de' )
		#( 'EPL-2.0' 'eclipse public license v 2 0' 2138
			'c1f3aad814be479c9c917e8eabd6cbf0a520487aa5ba2058c7b4906267e6ac46' )
		#( 'ISC' 'permission to use copy modify and' 110
			'7bed11ada181e6a63598e2da423080dd990b5647feaf0f67008662a131aec2c7' )
		#( 'MIT-0' 'permission is hereby granted free of' 138
			'a181c333030f65ebcf2eabeca3493225b6b03fce6907bdd3e59e7a8a37180fbd' )
		#( 'MIT' 'permission is hereby granted free of' 163
			'0cf21bdfd1964a97a8615e128534845826afbc887edc95aa5c925cbf64386b5c' )
		#( 'MPL-2.0' 'definitions 1 contributor means each individual' 2383
			'584d756a27d2f6a7bcf2c90286f6c67ba2facadd6fbc0785ed9ca5f214f12444' )
		#( 'Unlicense' 'this is free and unencumbered software' 200
			'7a4d92cdb11d254973a073803be1148a5402f1b2ca67808cdb3ef78b596102cd' )
		#( 'WTFPL' 'do what the fuck you want' 74
			'441413785253c40a4407b89fcff52688d6d8ce06b92021f8f9dc3e3c70a5b8f0' )
		#( 'Zlib' 'this software is provided as is' 130
			'9ddc78a5797b5008d488969fd959f4281a97821e07ddc5d19ca9c163fdbeeb73' ) )
]

{ #category : 'private' }
SbomLicenceText class >> hashOf: aCollection [

	^ (SHA256 hashMessage: (' ' join: aCollection) utf8Encoded) hex
]

{ #category : 'instance creation' }
SbomLicenceText class >> on: aString [

	^ self new setText: aString
]

{ #category : 'private' }
SbomLicenceText class >> titleWords [
	"What a line above the text can say without changing it"

	^ #( 'the' 'mit' 'mit0' 'expat' 'x11' 'apache' 'bsd' 'isc' 'mozilla' 'eclipse' 'boost' 'zlib' 'zero' 'unlicense' 'public'
	     'software' 'license' 'licence' 'version' 'clause' 'simplified' 'new' 'revised' 'modified' 'no' 'attribution' '0' '1' '2' '3' )
		  asSet
]

{ #category : 'private' }
SbomLicenceText >> firstLineOfBody [
	"The first line that is neither a title nor a part of a copyright, which goes on until the next empty line. One past the end when there is none."

	| isCopyright |
	isCopyright := false.
	lines doWithIndex: [ :line :index |
			line isAllSeparators ifTrue: [ isCopyright := false ].
			isCopyright := isCopyright or: [ self isCopyright: line ].
			(isCopyright or: [ self isTitle: line ]) ifFalse: [ ^ index ] ].
	^ lines size + 1
]

{ #category : 'private' }
SbomLicenceText >> indexOf: aCollection from: start [
	"Where these words follow each other, or 0"

	start to: words size - aCollection size + 1 do: [ :index |
			((words at: index) = aCollection first and: [
				 (words copyFrom: index to: index + aCollection size - 1) asArray = aCollection asArray ]) ifTrue: [ ^ index ] ].
	^ 0
]

{ #category : 'private' }
SbomLicenceText >> indexOfText: aFingerprint [
	"Where the known text is among my words, or 0"

	| start firstWords |
	firstWords := aFingerprint second substrings: ' '.
	start := self indexOf: firstWords from: 1.
	(start = 0 or: [ start + aFingerprint third - 1 > words size ]) ifTrue: [ ^ 0 ].
	^ (self class hashOf: (words copyFrom: start to: start + aFingerprint third - 1)) = aFingerprint fourth
		  ifTrue: [ start ]
		  ifFalse: [ 0 ]
]

{ #category : 'testing' }
SbomLicenceText >> isCopyright: aLine [

	| line |
	line := aLine asLowercase trimLeft: [ :each | each isSeparator or: [ '#*/>' includes: each ] ].
	^ {
		  'copyright'.
		  '(c)'.
		  (String with: (Character value: 169)).
		  'portions copyright'.
		  'all rights reserved' } anySatisfy: [ :each | line beginsWith: each ]
]

{ #category : 'testing' }
SbomLicenceText >> isNoteFrom: aWordIndex [

	^ aWordIndex > words size or: [
		  (self indexOf: #( 'appendix' 'how' 'to' 'apply' 'the' 'apache' 'license' ) from: aWordIndex) = aWordIndex ]
]

{ #category : 'testing' }
SbomLicenceText >> isTitle: aLine [

	^ (self wordsOf: aLine) allSatisfy: [ :each | self class titleWords includes: each ]
]

{ #category : 'private' }
SbomLicenceText >> judge: anId from: start size: aNumber [
	"The text must be all there is between the copyright and the end"

	^ ((lineOfWord at: start) <= self firstLineOfBody and: [ self isNoteFrom: start + aNumber ])
		  ifTrue: [ SbomFact read: anId from: 'The licence file holds the known text of ' , anId ]
		  ifFalse: [ SbomFact unknownBecause: 'The licence file holds the text of ' , anId , ' and something else' ]
]

{ #category : 'accessing' }
SbomLicenceText >> licence [
	"The SPDX name as a fact"

	self class fingerprints do: [ :each |
			| start |
			start := self indexOfText: each.
			start > 0 ifTrue: [ ^ self judge: each first from: start size: each third ] ].
	^ self unknownText
]

{ #category : 'initialization' }
SbomLicenceText >> setText: aString [
	"Keep every word with the number of its line"

	lines := aString lines.
	words := OrderedCollection new.
	lineOfWord := OrderedCollection new.
	lines doWithIndex: [ :line :index |
			(self wordsOf: line) do: [ :each |
					words add: each.
					lineOfWord add: index ] ].
	self unifyNames
]

{ #category : 'private' }
SbomLicenceText >> unifyNames [
	"BSD names the owner in one of its clauses, and calls him the owner or the holder of the copyright. SPDX says that this changes nothing."

	| start end |
	words doWithIndex: [ :each :index |
		(each = 'owner' and: [ index > 1 and: [ (words at: index - 1) = 'copyright' ] ]) ifTrue: [ words at: index put: 'holder' ] ].
	start := self indexOf: #( 'neither' 'the' 'name' 'of' ) from: 1.
	start = 0 ifTrue: [ ^ self ].
	end := self indexOf: #( 'nor' 'the' 'names' 'of' ) from: start.
	(end = 0 or: [ end - start > 30 ]) ifTrue: [ ^ self ].
	end - 1 to: start + 4 by: -1 do: [ :index |
			words removeAt: index.
			lineOfWord removeAt: index ]
]

{ #category : 'private' }
SbomLicenceText >> unknownText [

	| start |
	start := ' ' join: (words first: (20 min: words size)).
	#( 'gnu general public license' 'GPL' 'gnu lesser general public license' 'LGPL' 'gnu affero general public license'
	   'AGPL' ) pairsDo: [ :title :name |
			(start includesSubstring: title , ' version') ifTrue: [
					^ SbomFact unknownBecause:
						  'The licence file holds the text of ' , name , ', which does not say whether a later version is allowed too' ] ].
	^ SbomFact unknownBecause: 'The licence file does not hold a text that this library knows'
]

{ #category : 'private' }
SbomLicenceText >> wordsOf: aLine [
	"In lowercase, without the number or the letter of a list"

	| line |
	line := aLine trimBoth asLowercase.
	(line size > 2 and: [ line first isAlphaNumeric and: [ '.)' includes: line second ] ]) ifTrue: [ line := line allButFirst: 2 ].
	line := (line copyReplaceAll: 'https:' with: 'http:') copyReplaceAll: 'licence' with: 'license'.
	^ (line splitOn: [ :each | each isAlphaNumeric not ]) reject: [ :each | each isEmpty ]
]

{ #category : 'accessing' }
SbomLicenceText >> wordsOfBody [
	"My words after the title and the copyright"

	| first |
	first := self firstLineOfBody.
	^ (1 to: words size) select: [ :index | (lineOfWord at: index) >= first ] thenCollect: [ :index | words at: index ]
]
