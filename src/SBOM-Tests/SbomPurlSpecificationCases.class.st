"
I hold test cases of the package URL specification, as the JSON of its files. They come from https://github.com/package-url/purl-spec at the commit 7c32581565c36dcd5b84b01caf5593160a8225ea, under the MIT licence, copyright (c) the purl authors:

- #specificationJson: tests/spec/specification-test.json
- #githubJson: tests/types/github-test.json
- #genericJson: tests/types/generic-test.json

The class side of me answers each file as a list of dictionaries.

Example:

	SbomPurlSpecificationCases github first at: 'description'
"
Class {
	#name : 'SbomPurlSpecificationCases',
	#superclass : 'Object',
	#category : 'SBOM-Tests-Resources',
	#package : 'SBOM-Tests',
	#tag : 'Resources'
}

{ #category : 'accessing' }
SbomPurlSpecificationCases class >> casesIn: aString [

	^ (STONJSON fromString: aString) at: 'tests'
]

{ #category : 'accessing' }
SbomPurlSpecificationCases class >> generic [

	^ self casesIn: self genericJson
]

{ #category : 'data' }
SbomPurlSpecificationCases class >> genericJson [
	"tests/types/generic-test.json of the specification, unchanged"

	^ '{
  "$schema": "https://packageurl.org/purl-schemas/purl-test.schema-0.2.json",
  "tests": [
    {
      "test_case_id": "generic-001",
      "description": "Parse test for PURL type: generic",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:generic/openssl@1.1.10g",
      "expected_output": {
        "type": "generic",
        "namespace": null,
        "name": "openssl",
        "version": "1.1.10g",
        "qualifiers": null,
        "subpath": null
      },
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "generic-002",
      "description": "Roundtrip test for PURL type: generic",
      "test_group": "required",
      "test_type": "validate",
      "input": "pkg:generic/openssl@1.1.10g",
      "expected_output": "pkg:generic/openssl@1.1.10g",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "generic-003",
      "description": "Build test  for PURL type: generic",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": "generic",
        "namespace": null,
        "name": "openssl",
        "version": "1.1.10g",
        "qualifiers": null,
        "subpath": null
      },
      "expected_output": "pkg:generic/openssl@1.1.10g",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "generic-004",
      "description": "Parse test for PURL type: generic",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:generic/openssl@1.1.10g?download_url=https://openssl.org/source/openssl-1.1.0g.tar.gz&checksum=sha256:de4d501267da",
      "expected_output": {
        "type": "generic",
        "namespace": null,
        "name": "openssl",
        "version": "1.1.10g",
        "qualifiers": {
          "checksum": "sha256:de4d501267da",
          "download_url": "https://openssl.org/source/openssl-1.1.0g.tar.gz"
        },
        "subpath": null
      },
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "generic-005",
      "description": "Roundtrip test for PURL type: generic",
      "test_group": "required",
      "test_type": "validate",
      "input": "pkg:generic/openssl@1.1.10g?download_url=https://openssl.org/source/openssl-1.1.0g.tar.gz&checksum=sha256:de4d501267da",
      "expected_output": "pkg:generic/openssl@1.1.10g?checksum=sha256:de4d501267da&download_url=https:%2F%2Fopenssl.org%2Fsource%2Fopenssl-1.1.0g.tar.gz",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "generic-006",
      "description": "Build test  for PURL type: generic",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": "generic",
        "namespace": null,
        "name": "openssl",
        "version": "1.1.10g",
        "qualifiers": {
          "checksum": "sha256:de4d501267da",
          "download_url": "https://openssl.org/source/openssl-1.1.0g.tar.gz"
        },
        "subpath": null
      },
      "expected_output": "pkg:generic/openssl@1.1.10g?checksum=sha256:de4d501267da&download_url=https:%2F%2Fopenssl.org%2Fsource%2Fopenssl-1.1.0g.tar.gz",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "generic-007",
      "description": "Parse test for PURL type: generic",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:generic/bitwarderl?vcs_url=git%2Bhttps://git.fsfe.org/dxtr/bitwarderl%40cc55108da32",
      "expected_output": {
        "type": "generic",
        "namespace": null,
        "name": "bitwarderl",
        "version": null,
        "qualifiers": {
          "vcs_url": "git+https://git.fsfe.org/dxtr/bitwarderl@cc55108da32"
        },
        "subpath": null
      },
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "generic-008",
      "description": "Roundtrip test for PURL type: generic",
      "test_group": "required",
      "test_type": "validate",
      "input": "pkg:generic/bitwarderl?vcs_url=git%2Bhttps://git.fsfe.org/dxtr/bitwarderl%40cc55108da32",
      "expected_output": "pkg:generic/bitwarderl?vcs_url=git%2Bhttps:%2F%2Fgit.fsfe.org%2Fdxtr%2Fbitwarderl%40cc55108da32",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "generic-009",
      "description": "Build test  for PURL type: generic",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": "generic",
        "namespace": null,
        "name": "bitwarderl",
        "version": null,
        "qualifiers": {
          "vcs_url": "git+https://git.fsfe.org/dxtr/bitwarderl@cc55108da32"
        },
        "subpath": null
      },
      "expected_output": "pkg:generic/bitwarderl?vcs_url=git%2Bhttps:%2F%2Fgit.fsfe.org%2Fdxtr%2Fbitwarderl%40cc55108da32",
      "expected_failure": false,
      "expected_message": null
    }
  ]
}
'
]

{ #category : 'accessing' }
SbomPurlSpecificationCases class >> github [

	^ self casesIn: self githubJson
]

{ #category : 'data' }
SbomPurlSpecificationCases class >> githubJson [
	"tests/types/github-test.json of the specification, unchanged"

	^ '{
  "$schema": "https://packageurl.org/purl-schemas/purl-test.schema-0.2.json",
  "tests": [
    {
      "test_case_id": "github-001",
      "description": "github namespace and name should be lowercased. Roundtrip an input purl to canonical.",
      "test_group": "recommended",
      "test_type": "validate",
      "input": "pkg:github/Package-url/purl-Spec@244fd47e07d1004f0aed9c",
      "expected_output": "pkg:github/package-url/purl-spec@244fd47e07d1004f0aed9c",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "github-002",
      "description": "github namespace and name should be lowercased",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:github/Package-url/purl-Spec@244fd47e07d1004f0aed9c",
      "expected_output": {
        "type": "github",
        "namespace": "package-url",
        "name": "purl-spec",
        "version": "244fd47e07d1004f0aed9c",
        "qualifiers": null,
        "subpath": null
      },
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "github-003",
      "description": "github namespace and name should be lowercased. Roundtrip a canonical input to canonical output.",
      "test_group": "required",
      "test_type": "validate",
      "input": "pkg:github/package-url/purl-spec@244fd47e07d1004f0aed9c",
      "expected_output": "pkg:github/package-url/purl-spec@244fd47e07d1004f0aed9c",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "github-004",
      "description": "github namespace and name should be lowercased",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": "github",
        "namespace": "package-url",
        "name": "purl-spec",
        "version": "244fd47e07d1004f0aed9c",
        "qualifiers": null,
        "subpath": null
      },
      "expected_output": "pkg:github/package-url/purl-spec@244fd47e07d1004f0aed9c",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "github-005",
      "description": "Parse test for PURL type: github",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:github/package-url/purl-spec@244fd47e07d1004",
      "expected_output": {
        "type": "github",
        "namespace": "package-url",
        "name": "purl-spec",
        "version": "244fd47e07d1004",
        "qualifiers": null,
        "subpath": null
      },
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "github-006",
      "description": "Roundtrip test for PURL type: github",
      "test_group": "required",
      "test_type": "validate",
      "input": "pkg:github/package-url/purl-spec@244fd47e07d1004",
      "expected_output": "pkg:github/package-url/purl-spec@244fd47e07d1004",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "github-007",
      "description": "Build test  for PURL type: github",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": "github",
        "namespace": "package-url",
        "name": "purl-spec",
        "version": "244fd47e07d1004",
        "qualifiers": null,
        "subpath": null
      },
      "expected_output": "pkg:github/package-url/purl-spec@244fd47e07d1004",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "github-008",
      "description": "Parse test for PURL type: github",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:github/package-url/purl-spec@244fd47e07d1004#everybody/loves/dogs",
      "expected_output": {
        "type": "github",
        "namespace": "package-url",
        "name": "purl-spec",
        "version": "244fd47e07d1004",
        "qualifiers": null,
        "subpath": "everybody/loves/dogs"
      },
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "github-009",
      "description": "Roundtrip test for PURL type: github",
      "test_group": "required",
      "test_type": "validate",
      "input": "pkg:github/package-url/purl-spec@244fd47e07d1004#everybody/loves/dogs",
      "expected_output": "pkg:github/package-url/purl-spec@244fd47e07d1004#everybody/loves/dogs",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "github-010",
      "description": "Build test  for PURL type: github",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": "github",
        "namespace": "package-url",
        "name": "purl-spec",
        "version": "244fd47e07d1004",
        "qualifiers": null,
        "subpath": "everybody/loves/dogs"
      },
      "expected_output": "pkg:github/package-url/purl-spec@244fd47e07d1004#everybody/loves/dogs",
      "expected_failure": false,
      "expected_message": null
    }
  ]
}
'
]

{ #category : 'accessing' }
SbomPurlSpecificationCases class >> specification [

	^ self casesIn: self specificationJson
]

{ #category : 'data' }
SbomPurlSpecificationCases class >> specificationJson [
	"tests/spec/specification-test.json of the specification, unchanged"

	^ '{
  "$schema": "https://packageurl.org/purl-schemas/purl-test.schema-0.2.json",
  "tests": [
    {
      "test_case_id": "specification-001",
      "description": "a scheme is always required",
      "test_group": "required",
      "test_type": "parse",
      "input": "EnterpriseLibrary.Common@6.0.1304",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid purl input"
    },
    {
      "test_case_id": "specification-002",
      "description": "a scheme is always required",
      "test_group": "required",
      "test_type": "parse",
      "input": "EnterpriseLibrary.Common@6.0.1304",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid canonical purl input"
    },
    {
      "test_case_id": "specification-003",
      "description": "a type is always required",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:EnterpriseLibrary.Common@6.0.1304",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid purl input"
    },
    {
      "test_case_id": "specification-004",
      "description": "a type is always required",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:EnterpriseLibrary.Common@6.0.1304",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid canonical purl input"
    },
    {
      "test_case_id": "specification-005",
      "description": "a type is always required",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": null,
        "namespace": null,
        "name": "EnterpriseLibrary.Common",
        "version": "6.0.1304",
        "qualifiers": null,
        "subpath": null
      },
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to build a PURL from invalid input components"
    },
    {
      "test_case_id": "specification-006",
      "description": "check for invalid character in type",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:n&g?inx/nginx@0.8.9",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid purl input"
    },
    {
      "test_case_id": "specification-007",
      "description": "check for null type",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": null,
        "namespace": null,
        "name": "nginx",
        "version": "0.8.9",
        "qualifiers": null,
        "subpath": null
      },
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to build a PURL from null type"
    },
    {
      "test_case_id": "specification-008",
      "description": "check for type that starts with number",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:3nginx/nginx@0.8.9",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid purl type (cannot start with number)"
    },
    {
      "test_case_id": "specification-009",
      "description": "check for type that starts with number",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": null,
        "namespace": null,
        "name": "nginx",
        "version": "0.8.9",
        "qualifiers": null,
        "subpath": null
      },
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to build a PURL from invalid input components"
    },
    {
      "test_case_id": "specification-010",
      "description": "check for colon in type",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:nginx:a/nginx@0.8.9",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid purl input"
    },
    {
      "test_case_id": "specification-011",
      "description": "check for colon in type",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": null,
        "namespace": null,
        "name": "nginx",
        "version": "0.8.9",
        "qualifiers": null,
        "subpath": null
      },
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to build a PURL from invalid input components"
    },
    {
      "test_case_id": "specification-012",
      "description": "checks for invalid qualifier keys",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:npm/myartifact@1.0.0?in%20production=true",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid purl input"
    },
    {
      "test_case_id": "specification-013",
      "description": "checks for invalid qualifier keys",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": "npm",
        "namespace": null,
        "name": "myartifact",
        "version": "1.0.0",
        "qualifiers": {
          "in production": "true"
        },
        "subpath": null
      },
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to build a PURL from invalid input components"
    },
    {
      "test_case_id": "specification-014",
      "description": "a name is required",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg:maven/@1.3.4",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid purl input"
    },
    {
      "test_case_id": "specification-015",
      "description": "a name is required",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": "maven",
        "namespace": null,
        "name": null,
        "version": null,
        "qualifiers": null,
        "subpath": null
      },
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to build a PURL from invalid input components"
    },
    {
      "test_case_id": "specification-016",
      "description": "invalid encoded colon : between scheme and type",
      "test_group": "required",
      "test_type": "parse",
      "input": "pkg%3Amaven/org.apache.commons/io",
      "expected_output": null,
      "expected_failure": true,
      "expected_message": "Should fail to parse a PURL from invalid purl input"
    },
    {
      "test_case_id": "specification-017",
      "description": "Build with multiple checksum",
      "test_group": "required",
      "test_type": "build",
      "input": {
        "type": "generic",
        "namespace": null,
        "name": "openssl",
        "version": "1.1.10g",
        "qualifiers": {
          "checksum": "sha1:ad9503c3e994a4f,sha256:41bf9088b3a1e6c1ef1d"
        },
        "subpath": null
      },
      "expected_output": "pkg:generic/openssl@1.1.10g?checksum=sha1:ad9503c3e994a4f%2Csha256:41bf9088b3a1e6c1ef1d",
      "expected_failure": false,
      "expected_message": null
    },
    {
      "test_case_id": "specification-018",
      "description": "Roundtrip with multiple checksum",
      "test_group": "required",
      "test_type": "validate",
      "input": "pkg:generic/bitwarderl?checksum=sha1:ad9503c3e994a4f%2Csha256:41bf9088b3a1e6c1ef1d",
      "expected_output": "pkg:generic/bitwarderl?checksum=sha1:ad9503c3e994a4f%2Csha256:41bf9088b3a1e6c1ef1d",
      "expected_failure": false,
      "expected_message": null
    }
  ]
}
'
]
