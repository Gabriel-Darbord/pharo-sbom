Extension { #name : 'SbomBill' }

{ #category : '*SBOM-UI' }
SbomBill >> inspectionComponents: aBuilder [

	<inspectorPresentationOrder: 0 title: 'Components'>
	| commits |
	commits := [ :each | (each commit value ifNil: [ '' ]) asString truncateTo: 7 ].
	^ aBuilder newTable
		  addColumn: ((SpStringTableColumn title: 'Name' evaluated: [ :each | each displayName ])
				   beSortable;
				   yourself);
		  addColumn: ((SpStringTableColumn title: 'Kind' evaluated: [ :each | each kind ])
				   beSortable;
				   yourself);
		  addColumn: (SpStringTableColumn title: 'Version' evaluated: [ :each | (each version value ifNil: [ '' ]) asString ]);
		  addColumn: (SpStringTableColumn title: 'Commit' evaluated: commits);
		  addColumn: ((SpStringTableColumn title: 'Licence' evaluated: [ :each | (each licence value ifNil: [ '' ]) asString ])
				   beSortable;
				   yourself);
		  addColumn: ((SpStringTableColumn title: 'Unknown' evaluated: [ :each | ', ' join: each gaps keys ])
				   beSortable;
				   yourself);
		  beResizable;
		  items: self everything asArray;
		  yourself
]

{ #category : '*SBOM-UI' }
SbomBill >> inspectionFile: aBuilder [

	<inspectorPresentationOrder: 1 title: 'CycloneDX'>
	^ aBuilder newCode
		  withoutSyntaxHighlight;
		  text: self json;
		  beNotEditable;
		  yourself
]
