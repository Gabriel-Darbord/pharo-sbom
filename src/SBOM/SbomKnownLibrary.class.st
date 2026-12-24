"
I describe a native library that can say its own version: the names of its files, the C function to call, and the vendor and product that the CPE dictionary of NIST gives it.

```smalltalk
SbomKnownLibrary all collect: [ :each | each name ]
(SbomKnownLibrary forFile: 'libpng16.16.dylib') name  ""'libpng'""
```

To add a library, add it to `graphics` or `others` on my class side.
"
Class {
	#name : 'SbomKnownLibrary',
	#superclass : 'Object',
	#instVars : [
		'name',
		'fileNames',
		'product',
		'versionBlock'
	],
	#category : 'SBOM-Machine',
	#package : 'SBOM',
	#tag : 'Machine'
}

{ #category : 'accessing' }
SbomKnownLibrary class >> all [

	^ self graphics , self others
]

{ #category : 'accessing' }
SbomKnownLibrary class >> baseNameOf: aFileName [
	"The name without what each system adds to it: `libpixman-1.0.dylib`, `libpixman-1.so.0` and `pixman-1.dll` are all `pixman`"

	| base dash |
	base := (aFileName copyUpTo: $.) withoutPrefix: 'lib'.
	base := base withoutSuffix: '-x64'.
	dash := base lastIndexOf: $-.
	^ (dash > 1 and: [ (base allButFirst: dash) isAllDigits ])
		  ifTrue: [ base first: dash - 1 ]
		  ifFalse: [ base ]
]

{ #category : 'private' }
SbomKnownLibrary class >> digitsOf: aNumber base: aBase [
	"Three numbers packed in one, such as 21600 for 2.16.0 in base 100"

	^ {
		  (aNumber // (aBase * aBase)).
		  (aNumber // aBase \\ aBase).
		  (aNumber \\ aBase) }
]

{ #category : 'accessing' }
SbomKnownLibrary class >> forFile: aFileName [
	"The library that has a file of that name, or nil"

	^ self all detect: [ :each | each hasFile: (self baseNameOf: aFileName) ] ifNone: [ nil ]
]

{ #category : 'private' }
SbomKnownLibrary class >> graphics [

	^ {
		  (self
			   name: 'cairo'
			   files: #( 'cairo' )
			   product: 'cairographics:cairo'
			   version: [ :library | library string: 'cairo_version_string' ]).
		  (self
			   name: 'fontconfig'
			   files: #( 'fontconfig' )
			   product: 'fontconfig_project:fontconfig'
			   version: [ :library | self digitsOf: (library number: 'FcGetVersion') base: 100 ]).
		  (self
			   name: 'freetype'
			   files: #( 'freetype' )
			   product: 'freetype:freetype'
			   version: [ :library | library freeTypeVersion ]).
		  (self
			   name: 'harfbuzz'
			   files: #( 'harfbuzz' 'harfbuzz-cairo' )
			   product: 'harfbuzz_project:harfbuzz'
			   version: [ :library | library string: 'hb_version_string' ]).
		  (self
			   name: 'libpng'
			   files: #( 'png' 'png16' )
			   product: 'libpng:libpng'
			   version: [ :library | self digitsOf: (library number: 'png_access_version_number') base: 100 ]).
		  (self
			   name: 'pixman'
			   files: #( 'pixman' )
			   product: 'pixman:pixman'
			   version: [ :library | library string: 'pixman_version_string' ]).
		  (self
			   name: 'sdl2'
			   files: #( 'SDL2' )
			   product: 'libsdl:simple_directmedia_layer'
			   version: [ :library | library bytes: 3 from: 'SDL_GetVersion' ]).
		  (self
			   name: 'sdl3'
			   files: #( 'SDL3' )
			   product: 'libsdl:simple_directmedia_layer'
			   version: [ :library | self digitsOf: (library number: 'SDL_GetVersion') base: 1000 ]) }
]

{ #category : 'instance creation' }
SbomKnownLibrary class >> name: aString files: aCollection product: aProduct version: aBlock [

	^ self new
		  setName: aString
		  files: aCollection
		  product: aProduct
		  version: aBlock
]

{ #category : 'private' }
SbomKnownLibrary class >> others [

	^ {
		  (self
			   name: 'bzip2'
			   files: #( 'bz2' )
			   product: 'bzip:bzip2'
			   version: [ :library | library string: 'BZ2_bzlibVersion' ]).
		  (self
			   name: 'expat'
			   files: #( 'expat' )
			   product: 'libexpat_project:libexpat'
			   version: [ :library | library string: 'XML_ExpatVersion' ]).
		  (self
			   name: 'libarchive'
			   files: #( 'archive' )
			   product: 'libarchive:libarchive'
			   version: [ :library | self digitsOf: (library number: 'archive_version_number') base: 1000 ]).
		  (self
			   name: 'libgit2'
			   files: #( 'git2' )
			   product: 'libgit2:libgit2'
			   version: [ :library | library threeIntegersFrom: 'git_libgit2_version' ]).
		  (self
			   name: 'libssh2'
			   files: #( 'ssh2' )
			   product: 'libssh2:libssh2'
			   version: [ :library | library string: 'libssh2_version' with: 0 ]).
		  (self
			   name: 'openssl'
			   files: #( 'crypto' 'ssl' )
			   product: 'openssl:openssl'
			   version: [ :library | library string: 'OpenSSL_version' with: 0 ]).
		  (self
			   name: 'zlib'
			   files: #( 'z' 'zlib1' 'zlib' )
			   product: 'zlib:zlib'
			   version: [ :library | library string: 'zlibVersion' ]) }
]

{ #category : 'accessing' }
SbomKnownLibrary >> cpe [
	"The CPE 2.3, with {1} for the version"

	^ 'cpe:2.3:a:{2}:{1}:*:*:*:*:*:*:*' copyReplaceAll: '{2}' with: product
]

{ #category : 'private' }
SbomKnownLibrary >> format: aStringOrNumbers [
	"Some libraries put a date or their name around the version"

	aStringOrNumbers isString ifFalse: [ ^ $. join: (aStringOrNumbers collect: [ :each | each asString ]) ].
	^ (aStringOrNumbers substrings: ' ,_')
		  detect: [ :each | each first isDigit ]
		  ifNone: [ self error: 'The library answers no version' ]
]

{ #category : 'testing' }
SbomKnownLibrary >> hasFile: aBaseName [

	^ fileNames anySatisfy: [ :each | each sameAs: aBaseName ]
]

{ #category : 'accessing' }
SbomKnownLibrary >> name [

	^ name
]

{ #category : 'initialization' }
SbomKnownLibrary >> setName: aString files: aCollection product: aProduct version: aBlock [

	name := aString.
	fileNames := aCollection.
	product := aProduct.
	versionBlock := aBlock
]

{ #category : 'accessing' }
SbomKnownLibrary >> versionOf: aPath [
	"What the library at aPath says of its version, as a fact. A library that does not load, or lacks the function, leaves it unknown."

	^ [ SbomFact read: (self format: (versionBlock value: (SbomLibraryCaller on: aPath))) from: 'The library says its version' ]
		  on: Error
		  do: [ SbomFact unknownBecause: 'The library did not answer the call that gives its version' ]
]
