"
I compute the SHA-256 of many bytes, in hexadecimal.

```smalltalk
SbomSha256 hexOf: 'abc' utf8Encoded
```

My answer is the one of `SHA256`, the class of Pharo. It makes several objects for each step, and the libraries of a virtual machine have tens of megabytes. I use small integers only, so I am many times faster.

"
Class {
	#name : 'SbomSha256',
	#superclass : 'Object',
	#instVars : [
		'totals',
		'words',
		'constants'
	],
	#category : 'SBOM-Machine',
	#package : 'SBOM',
	#tag : 'Machine'
}

{ #category : 'computing' }
SbomSha256 class >> hexOf: aByteArray [

	^ self new hexOf: aByteArray
]

{ #category : 'computing' }
SbomSha256 >> hexOf: aByteArray [

	| whole last |
	whole := aByteArray size // 64 * 64.
	1 to: whole by: 64 do: [ :start | self processBlockOf: aByteArray at: start ].
	last := self lastBlocksOf: aByteArray from: whole + 1.
	1 to: last size by: 64 do: [ :start | self processBlockOf: last at: start ].
	^ String streamContents: [ :stream |
		  totals do: [ :each | stream nextPutAll: (each printPaddedWith: $0 to: 8 base: 16) asLowercase ] ]
]

{ #category : 'initialization' }
SbomSha256 >> initialize [

	super initialize.
	totals := {
		          SHA256 h0.
		          SHA256 h1.
		          SHA256 h2.
		          SHA256 h3.
		          SHA256 h4.
		          SHA256 h5.
		          SHA256 h6.
		          SHA256 h7 }.
	words := Array new: 64.
	constants := SHA256 roundConstants
]

{ #category : 'private' }
SbomSha256 >> lastBlocksOf: aByteArray from: anInteger [
	"The bytes that fill no block, then a bit set, zeros, and the number of bits in the last eight bytes"

	| rest blocks bits |
	rest := aByteArray size - anInteger + 1.
	blocks := ByteArray new: (rest < 56
			           ifTrue: [ 64 ]
			           ifFalse: [ 128 ]).
	blocks
		replaceFrom: 1
		to: rest
		with: aByteArray
		startingAt: anInteger.
	blocks at: rest + 1 put: 16r80.
	bits := aByteArray size * 8.
	0 to: 7 do: [ :each | blocks at: blocks size - each put: (bits bitShift: each * -8) \\ 256 ].
	^ blocks
]

{ #category : 'private' }
SbomSha256 >> processBlockOf: aByteArray at: anInteger [
	"The names are those of the standard, FIPS 180-4"

	| a b c d e f g h t1 t2 |
	self readWordsOf: aByteArray at: anInteger.
	a := totals at: 1.
	b := totals at: 2.
	c := totals at: 3.
	d := totals at: 4.
	e := totals at: 5.
	f := totals at: 6.
	g := totals at: 7.
	h := totals at: 8.
	1 to: 64 do: [ :index |
			t1 := h + (constants at: index) + (words at: index) + ((e bitAnd: f) bitXor: ((e bitXor: 16rFFFFFFFF) bitAnd: g))
			      +
				      (((e bitShift: -6) + ((e bitAnd: 16r3F) bitShift: 26) bitXor: (e bitShift: -11) + ((e bitAnd: 16r7FF) bitShift: 21))
					       bitXor: (e bitShift: -25) + ((e bitAnd: 16r1FFFFFF) bitShift: 7)).
			t2 := (((a bitAnd: b) bitXor: (a bitAnd: c)) bitXor: (b bitAnd: c))
			      +
				      (((a bitShift: -2) + ((a bitAnd: 16r3) bitShift: 30) bitXor: (a bitShift: -13) + ((a bitAnd: 16r1FFF) bitShift: 19))
					       bitXor: (a bitShift: -22) + ((a bitAnd: 16r3FFFFF) bitShift: 10)).
			h := g.
			g := f.
			f := e.
			e := d + t1 bitAnd: 16rFFFFFFFF.
			d := c.
			c := b.
			b := a.
			a := t1 + t2 bitAnd: 16rFFFFFFFF ].
	totals := {
		          ((totals at: 1) + a).
		          ((totals at: 2) + b).
		          ((totals at: 3) + c).
		          ((totals at: 4) + d).
		          ((totals at: 5) + e).
		          ((totals at: 6) + f).
		          ((totals at: 7) + g).
		          ((totals at: 8) + h) } collect: [ :each | each bitAnd: 16rFFFFFFFF ]
]

{ #category : 'private' }
SbomSha256 >> readWordsOf: aByteArray at: anInteger [
	"The 16 words of the block that starts at anInteger, and the 48 that follow from them. A rotation is a sum of the two parts of a word, so that nothing is larger than a small integer."

	| byte old new |
	byte := anInteger.
	1 to: 16 do: [ :index |
			words
				at: index
				put:
					((aByteArray at: byte) bitShift: 24) + ((aByteArray at: byte + 1) bitShift: 16) + ((aByteArray at: byte + 2) bitShift: 8)
					+ (aByteArray at: byte + 3).
			byte := byte + 4 ].
	17 to: 64 do: [ :index |
			old := words at: index - 15.
			new := words at: index - 2.
			words at: index put: ((words at: index - 16) + (words at: index - 7)
				 +
					 (((old bitShift: -7) + ((old bitAnd: 16r7F) bitShift: 25) bitXor:
						   (old bitShift: -18) + ((old bitAnd: 16r3FFFF) bitShift: 14)) bitXor: (old bitShift: -3))
				 +
					 (((new bitShift: -17) + ((new bitAnd: 16r1FFFF) bitShift: 15) bitXor:
						   (new bitShift: -19) + ((new bitAnd: 16r7FFFF) bitShift: 13)) bitXor: (new bitShift: -10)) bitAnd: 16rFFFFFFFF) ]
]
