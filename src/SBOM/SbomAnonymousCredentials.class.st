"
I am what the library gives to git when a server asks who it is: nothing. Without me, Iceberg would give the password or the key that the image keeps, and a private repository would look public.
"
Class {
	#name : 'SbomAnonymousCredentials',
	#superclass : 'IceNonInteractiveCredentialsProvider',
	#category : 'SBOM-Commits',
	#package : 'SBOM',
	#tag : 'Commits'
}

{ #category : 'providing' }
SbomAnonymousCredentials >> providePlaintextCredentials [

	^ self refuse
]

{ #category : 'providing' }
SbomAnonymousCredentials >> providePlaintextCredentialsTo: credentials [

	^ self refuse
]

{ #category : 'providing' }
SbomAnonymousCredentials >> provideSshAgentCredentialsTo: credentials [

	^ self refuse
]

{ #category : 'providing' }
SbomAnonymousCredentials >> provideSshCredentialsTo: credentials [

	^ self refuse
]

{ #category : 'providing' }
SbomAnonymousCredentials >> refuse [

	^ LGitNoCredentialsProvided signal: 'The library reads public repositories only'
]
