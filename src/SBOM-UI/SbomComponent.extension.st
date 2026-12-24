Extension { #name : 'SbomComponent' }

{ #category : '*SBOM-UI' }
SbomComponent >> inspectionFacts: aBuilder [

	<inspectorPresentationOrder: 0 title: 'What is known'>
	^ aBuilder newTable
		  addColumn: ((SpStringTableColumn title: 'Fact' evaluated: [ :each | each key ])
				   width: 100;
				   yourself);
		  addColumn: (SpStringTableColumn title: 'Value' evaluated: [ :each | each value value ifNil: [ '' ] ]);
		  addColumn: ((SpStringTableColumn title: 'How' evaluated: [ :each | each value certainty asString ])
				   width: 80;
				   yourself);
		  addColumn: (SpStringTableColumn title: 'Explanation' evaluated: [ :each | each value explanation ]);
		  beResizable;
		  items: self facts associations;
		  yourself
]
