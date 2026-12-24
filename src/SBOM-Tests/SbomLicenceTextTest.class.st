"
I test that a licence file is recognised only when it holds the whole text of a licence and nothing that changes it.
"
Class {
	#name : 'SbomLicenceTextTest',
	#superclass : 'TestCase',
	#category : 'SBOM-Tests-Details',
	#package : 'SBOM-Tests',
	#tag : 'Details'
}

{ #category : 'texts' }
SbomLicenceTextTest class >> bsd [
	"The text of BSD-3-Clause in version 3.27.0 of the list of SPDX"

	^ 'Copyright (c) <year> <owner>. 

Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:

1. Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.

2. Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution.

3. Neither the name of the copyright holder nor the names of its contributors may be used to endorse or promote products derived from this software without specific prior written permission.

THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.'
]

{ #category : 'texts' }
SbomLicenceTextTest class >> mit [
	"The text of MIT in version 3.27.0 of the list of SPDX"

	^ 'MIT License

Copyright (c) <year> <copyright holders>

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and
associated documentation files (the "Software"), to deal in the Software without restriction, including
without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the
following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial
portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT
LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO
EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER
IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE
USE OR OTHER DEALINGS IN THE SOFTWARE.'
]

{ #category : 'tests' }
SbomLicenceTextTest >> licenceOf: aString [

	^ (SbomLicenceText on: aString) licence
]

{ #category : 'tests' }
SbomLicenceTextTest >> testChangedText [

	self assert: (self licenceOf: (self class mit copyReplaceAll: 'publish, ' with: '')) isUnknown
]

{ #category : 'tests' }
SbomLicenceTextTest >> testKnownText [
	"The year, the name, the lines and the case can change"

	| text |
	text := (self class mit copyReplaceAll: '<year> <copyright holders>' with: '2020-2025, Somebody & Others') asUppercase.
	self assert: (self licenceOf: self class mit) value equals: 'MIT'.
	self assert: (self licenceOf: (text copyReplaceAll: String lf with: String crlf)) value equals: 'MIT'
]

{ #category : 'tests' }
SbomLicenceTextTest >> testNameInsideTheText [
	"The third clause of BSD often holds the name of the owner"

	| text |
	text := self class bsd copyReplaceAll: 'the name of the copyright holder' with: 'the name of Some Company'.
	self deny: text equals: self class bsd.
	self assert: (self licenceOf: text) value equals: 'BSD-3-Clause'
]

{ #category : 'tests' }
SbomLicenceTextTest >> testTextWithSomethingElse [
	"One more condition makes another licence"

	| before after |
	after := self licenceOf: self class mit , String lf , 'Nobody may use it on Mondays.'.
	before := self licenceOf: 'This covers the folder src only.' , String lf , String lf , self class mit.
	self assert: after isUnknown.
	self assert: before isUnknown.
	self assert: (after explanation includesSubstring: 'MIT and something else')
]

{ #category : 'tests' }
SbomLicenceTextTest >> testUnknownText [

	self assert: (self licenceOf: 'All mine.') isUnknown.
	self assert: (self licenceOf: '') isUnknown
]

{ #category : 'tests' }
SbomLicenceTextTest >> testVersionOfTheGpl [
	"The file is the same for GPL-3.0-only and GPL-3.0-or-later"

	| licence |
	licence := self licenceOf: 'GNU GENERAL PUBLIC LICENSE
Version 3, 29 June 2007'.
	self assert: licence isUnknown.
	self assert: (licence explanation includesSubstring: 'later version')
]
