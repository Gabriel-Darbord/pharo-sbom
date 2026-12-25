"
I test `SbomSha256` with the examples of the standard, FIPS 180-4, and against the class of Pharo.
"
Class {
	#name : 'SbomSha256Test',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Machine',
	#package : 'SBOM-Tests',
	#tag : 'Machine'
}

{ #category : 'tests' }
SbomSha256Test >> testExamplesOfTheStandard [

	{
		('' -> 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855').
		('abc' -> 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad').
		('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'
		 -> '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1') } do: [ :each |
		self assert: (SbomSha256 hexOf: each key utf8Encoded) equals: each value ]
]

{ #category : 'tests' }
SbomSha256Test >> testSameAnswerAsPharo [
	"Each length up to more than two blocks, because the last block is where a mistake hides"

	| random |
	random := Random seed: 180.
	0 to: 140 do: [ :size |
			| bytes |
			bytes := (1 to: size) collect: [ :each | (random nextInteger: 256) - 1 ] as: ByteArray.
			self assert: (SbomSha256 hexOf: bytes) equals: (SHA256 hashMessage: bytes) hex ]
]
