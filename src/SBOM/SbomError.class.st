"
I say that a bill of materials could not be made, read or written. My description names what is wrong.

Example:

	[ SbomPackageUrl fromString: 'nonsense' ] on: SbomError do: [ :error | error description ]
"
Class {
	#name : 'SbomError',
	#superclass : 'Error',
	#category : 'SBOM-Model',
	#package : 'SBOM',
	#tag : 'Model'
}
