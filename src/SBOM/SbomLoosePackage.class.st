"
I am a package of the image that no project explains: someone made it by hand, filed it in, or loaded it from a place the image did not keep. I have a name and the hash of my code. I have no origin.
"
Class {
	#name : 'SbomLoosePackage',
	#superclass : 'SbomComponent',
	#instVars : [
		'package'
	],
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}

{ #category : 'visiting' }
SbomLoosePackage >> acceptVisitor: aVisitor [

	^ aVisitor visitLoosePackage: self
]

{ #category : 'accessing' }
SbomLoosePackage >> gaps [

	^ super gaps
		  at: 'origin' put: provenance;
		  yourself
]

{ #category : 'accessing' }
SbomLoosePackage >> kind [

	^ 'package'
]

{ #category : 'accessing' }
SbomLoosePackage >> package [

	^ package
]

{ #category : 'accessing' }
SbomLoosePackage >> package: aPackage [

	package := aPackage.
	name := aPackage name
]

{ #category : 'accessing' }
SbomLoosePackage >> packages [

	^ { package }
]
