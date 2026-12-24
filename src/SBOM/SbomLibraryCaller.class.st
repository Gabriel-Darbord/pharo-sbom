"
I call the C functions of one library file that answer its version. I name the file by its full path, so that no other copy of the library on the computer answers in its place.

```smalltalk
(SbomLibraryCaller on: '/path/to/libz.dylib') string: 'zlibVersion'
```
"
Class {
	#name : 'SbomLibraryCaller',
	#superclass : 'Object',
	#instVars : [
		'path'
	],
	#category : 'SBOM-Machine',
	#package : 'SBOM',
	#tag : 'Machine'
}

{ #category : 'instance creation' }
SbomLibraryCaller class >> on: aPath [

	^ self new setPath: aPath
]

{ #category : 'private' }
SbomLibraryCaller >> allocate: aNumber during: aBlock [

	| address |
	address := ExternalAddress allocate: aNumber.
	^ [ aBlock value: address ] ensure: [ address free ]
]

{ #category : 'calling' }
SbomLibraryCaller >> bytes: aNumber from: aFunction [
	"What a C function writes into the structure of aNumber bytes it is given"

	^ self allocate: aNumber during: [ :address |
			  self
				  call: aFunction
				  with: { address }
				  types: { TFBasicType pointer }
				  returns: TFBasicType void.
			  (1 to: aNumber) collect: [ :index | address integerAt: index size: 1 signed: false ] ]
]

{ #category : 'private' }
SbomLibraryCaller >> call: aFunction with: arguments types: types returns: aType [

	^ TFSameThreadRunner uniqueInstance
		  invokeFunction: (TFExternalFunction
				   name: aFunction
				   moduleName: path
				   definition: (TFFunctionDefinition parameterTypes: types asArray returnType: aType))
		  withArguments: arguments
]

{ #category : 'calling' }
SbomLibraryCaller >> freeTypeVersion [
	"FreeType answers its version only to a program that opened it"

	^ self allocate: 8 during: [ :holder |
			  | library |
			  self
				  call: 'FT_Init_FreeType'
				  with: { holder }
				  types: { TFBasicType pointer }
				  returns: TFBasicType sint32.
			  library := holder pointerAt: 1.
			  [ self threeIntegersFrom: 'FT_Library_Version' with: { library } ] ensure: [
					  self
						  call: 'FT_Done_FreeType'
						  with: { library }
						  types: { TFBasicType pointer }
						  returns: TFBasicType sint32 ] ]
]

{ #category : 'calling' }
SbomLibraryCaller >> number: aFunction [
	"What a C function without arguments answers, as an integer"

	^ self
		  call: aFunction
		  with: #(  )
		  types: #(  )
		  returns: TFBasicType sint32
]

{ #category : 'initialization' }
SbomLibraryCaller >> setPath: aPath [

	path := aPath
]

{ #category : 'calling' }
SbomLibraryCaller >> string: aFunction [
	"What a C function without arguments answers, as a string"

	^ (self
		   call: aFunction
		   with: #(  )
		   types: #(  )
		   returns: TFBasicType pointer) utf8StringFromCString
]

{ #category : 'calling' }
SbomLibraryCaller >> string: aFunction with: anInteger [

	^ (self
		   call: aFunction
		   with: { anInteger }
		   types: { TFBasicType sint32 }
		   returns: TFBasicType pointer) utf8StringFromCString
]

{ #category : 'calling' }
SbomLibraryCaller >> threeIntegersFrom: aFunction [
	"What a C function writes into its three pointers to integers"

	^ self threeIntegersFrom: aFunction with: #(  )
]

{ #category : 'calling' }
SbomLibraryCaller >> threeIntegersFrom: aFunction with: aCollection [
	"The same for a function whose first arguments are the pointers in aCollection"

	^ self allocate: 12 during: [ :address |
			  | arguments |
			  arguments := aCollection asArray , {
				               address.
				               (address + 4).
				               (address + 8) }.
			  self
				  call: aFunction
				  with: arguments
				  types: (arguments collect: [ :each | TFBasicType pointer ])
				  returns: TFBasicType void.
			  #( 1 5 9 ) collect: [ :index | address integerAt: index size: 4 signed: true ] ]
]
