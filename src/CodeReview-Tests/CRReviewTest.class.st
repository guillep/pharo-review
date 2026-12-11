"
I test CRReview, CRPart and CRChange on changes given by hand: no repository is read.
"
Class {
	#name : 'CRReviewTest',
	#superclass : 'TestCase',
	#instVars : [
		'review',
		'added',
		'changed',
		'file'
	],
	#category : 'CodeReview-Tests',
	#package : 'CodeReview-Tests'
}

{ #category : 'helpers' }
CRReviewTest >> groupBody [
	"Lines worth moving: a method body of several statements"

	^ '	| repo group |
	repo := self newRepository.
	group := MCRepositoryGroup default.
	(group includes: repo) ifFalse: [ self notifyCreated ].
	group addRepository: repo.
	^ repo'
]

{ #category : 'tests - accessors' }
CRReviewTest >> method: aString [

	^ (CRChange kind: #added from: nil to: aString)
		  packageName: 'P' className: 'A' selector: #x;
		  yourself
]

{ #category : 'helpers' }
CRReviewTest >> method: aSelector kind: aSymbol from: anOldString to: aNewString [

	^ (CRChange kind: aSymbol from: anOldString to: aNewString)
		  packageName: 'P' className: 'A' selector: aSelector;
		  yourself
]

{ #category : 'running' }
CRReviewTest >> setUp [

	super setUp.
	added := (CRChange kind: #added from: nil to: 'foo
	^ 1')
		         packageName: 'P' className: 'A' selector: #foo;
		         yourself.
	changed := (CRChange
		            kind: #changed
		            from: 'bar
	^ 1'
		            to: 'bar
	^ 2')
		           packageName: 'P' className: 'A' selector: #bar;
		           yourself.
	file := (CRChange kind: #changed from: 'a' to: 'b')
		        path: '.project';
		        yourself.
	review := CRReview title: 'pr' changes: {
			          added.
			          changed.
			          file }
]

{ #category : 'tests' }
CRReviewTest >> testAChangeCountsTheLinesAddedAndRemoved [

	self
		assert: added lineCount equals: 2;
		assert: changed lineCount equals: 2;
		assert: review lineCount equals: 6
]

{ #category : 'tests' }
CRReviewTest >> testAChangeInAPartEmptiedAgainIsUnfiled [
	"The tree decides, not the change's parent"

	| part |
	part := review part: 'Code' summary: ''.
	part addAll: review changes.
	part setName: 'Code' summary: ''.

	self assert: review unfiled size equals: review changes size
]

{ #category : 'tests' }
CRReviewTest >> testAChangeIsBrowsableOnlyWhenTheImageHasItsCode [
	| matching other gone |
	matching := (CRChange kind: #changed from: 'old' to: (CRReviewTest >> #setUp) sourceCode)
		            packageName: 'CodeReview-Tests' className: 'CRReviewTest' selector: #setUp;
		            yourself.
	other := (CRChange kind: #changed from: 'old' to: 'setUp ^ 1')
		         packageName: 'CodeReview-Tests' className: 'CRReviewTest' selector: #setUp;
		         yourself.
	gone := (CRChange kind: #removed from: 'foo ^ 1' to: nil)
		        packageName: 'CodeReview-Tests' className: 'CRReviewTest' selector: #aSelectorNobodyDefines;
		        yourself.
	self
		assert: matching isBrowsable;
		deny: other isBrowsable;
		assert: gone isBrowsable
]

{ #category : 'tests' }
CRReviewTest >> testAChangeIsInOnePartOnly [

	| first second |
	first := review part: 'First' summary: ''.
	second := review part: 'Second' summary: ''.
	first add: added.
	second add: added.

	self
		assert: first children isEmpty;
		assert: second children asArray equals: { added };
		assert: added parent equals: second
]

{ #category : 'tests' }
CRReviewTest >> testAChangeShowsTheWhyOfTheAgentBeforeItsCommits [

	added why: 'Answers an immutable array, so no collection is shared (review note 5)'.

	self assert: (added description includesSubstring:
			 (String cr join: #( 'Why:' 'Answers an immutable array, so no collection is shared (review note 5)' ))).
	self deny: (changed description includesSubstring: 'Why:')
]

{ #category : 'tests' }
CRReviewTest >> testAChangedMethodStaysListedNextToWhatWasExtractedFromIt [

	| origin extracted part |
	origin := self
		          method: #build
		          kind: #changed
		          from: 'build
' , self groupBody
		          to: 'build
	^ self make'.
	extracted := self
		             method: #make
		             kind: #added
		             from: nil
		             to: 'make
' , self groupBody.
	extracted movedFrom: origin.
	review := CRReview title: 'pr' changes: {
		          origin.
		          extracted }.
	part := review part: 'Extract make' summary: ''.
	part addAll: {
		origin.
		extracted }.

	self assert: part children asArray equals: {
		origin.
		extracted }
]

{ #category : 'tests' }
CRReviewTest >> testACompleteReviewChecks [

	(review part: 'Code' summary: '') addAll: review changes.

	self shouldnt: [ review checkComplete ] raise: Error
]

{ #category : 'tests' }
CRReviewTest >> testALinkedMoveIsNoLongerACandidate [

	| removed moved |
	removed := self method: #create kind: #removed from: 'create
' , self groupBody to: nil.
	moved := self method: #make kind: #added from: nil to: 'make
' , self groupBody.
	moved movedFrom: removed.

	self assert: (CRReview title: 'pr' changes: { removed. moved }) moveCandidates isEmpty
]

{ #category : 'tests' }
CRReviewTest >> testAMethodExtractedFromAChangedOneIsAMoveCandidate [

	| old extracted moves |
	old := self method: #create kind: #changed from: 'create
' , self groupBody to: 'create
	^ self added: [ self newRepository ]'.
	extracted := self method: #added: kind: #added from: nil to: 'added: aBlock
' , self groupBody.
	moves := (CRReview title: 'pr' changes: { old. extracted }) moveCandidates.

	self assert: moves asArray equals: { extracted -> old }
]

{ #category : 'tests' }
CRReviewTest >> testAMethodMovedFromARemovedOneIsAMoveCandidate [

	| removed moved |
	removed := self method: #create kind: #removed from: 'create
' , self groupBody to: nil.
	moved := self method: #make kind: #added from: nil to: 'make
' , self groupBody.

	self assert: (CRReview title: 'pr' changes: { removed. moved }) moveCandidates asArray equals: { moved -> removed }
]

{ #category : 'tests' }
CRReviewTest >> testAPartKeepsItsSubPartsFirstThenItsChangesInOrder [

	| part sub |
	part := review part: 'All' summary: ''.
	part addAll: {
			file.
			changed.
			added }.
	sub := part part: 'Sub' summary: ''.

	self assert: part children asArray equals: {
			sub.
			changed.
			added.
			file }
]

{ #category : 'tests' }
CRReviewTest >> testAPartMarkedReviewedMarksItsChildren [

	| part sub |
	part := review part: 'Code' summary: ''.
	sub := part part: 'Sub' summary: ''.
	sub add: added.
	part add: changed.
	part reviewed: true.

	self
		assert: sub isReviewed;
		assert: added isReviewed;
		assert: changed isReviewed.
	part reviewed: false.
	self deny: added isReviewed
]

{ #category : 'tests' }
CRReviewTest >> testARemovedMethodIsShownOnlyWithItsMove [

	| removed moved part |
	removed := self
		           method: #create
		           kind: #removed
		           from: 'create
' , self groupBody
		           to: nil.
	moved := self
		         method: #make
		         kind: #added
		         from: nil
		         to: 'make
' , self groupBody.
	moved movedFrom: removed.
	review := CRReview title: 'pr' changes: {
		          removed.
		          moved }.
	part := review part: 'Rename create' summary: ''.
	part addAll: {
		removed.
		moved }.

	self
		assert: part children asArray equals: { moved };
		assert: review unfiled isEmpty
]

{ #category : 'tests' }
CRReviewTest >> testAnEmptyPartIsReported [

	| empty |
	(review part: 'Code' summary: '') addAll: review changes.
	empty := review part: 'Nothing' summary: ''.

	self assert: review emptyParts asArray equals: { empty }.
	self should: [ review checkComplete ] raise: Error
]

{ #category : 'tests' }
CRReviewTest >> testChangesAreOrderedByClassDefinitionFirstThenSelector [

	| definition meta ordered |
	definition := (CRChange kind: #added from: nil to: 'Object subclass: #A')
		              packageName: 'P' className: 'A' selector: nil;
		              yourself.
	meta := (CRChange kind: #added from: nil to: 'new')
		        packageName: 'P' className: 'A class' selector: #new;
		        yourself.
	ordered := (CRReview title: 'pr' changes: {
			            file.
			            meta.
			            added.
			            definition.
			            changed }) changes.

	self assert: ordered asArray equals: {
			definition.
			changed.
			added.
			meta.
			file }
]

{ #category : 'tests' }
CRReviewTest >> testChangesNameWhatTheyChange [

	self
		assert: added title equals: 'A>>foo added';
		assert: file title equals: '.project changed';
		assert: file isFile;
		deny: added isFile
]

{ #category : 'tests - accessors' }
CRReviewTest >> testGettersAndSettersAreAccessors [

	self
		assert: (self method: 'name
	^ name') isAccessor;
		assert: (self method: 'name: aString
	name := aString') isAccessor;
		assert: (self method: 'name: aString
	"Set it"
	name := aString.
	^ self') isAccessor
]

{ #category : 'tests' }
CRReviewTest >> testGroupByLeavesSubPartsWhereTheyAre [

	| part sub |
	part := review part: 'All' summary: ''.
	sub := part part: 'Sub' summary: ''.
	sub add: file.
	part addAll: {
			added.
			changed }.
	part groupBy: [ :each | 'Code' ].

	self
		assert: (part children collect: [ :each | each name ]) asArray equals: #( 'Sub' 'Code' );
		assert: file parent equals: sub
]

{ #category : 'tests' }
CRReviewTest >> testGroupByMovesTheChangesIntoSubParts [

	| part groups |
	part := review part: 'All' summary: ''.
	part addAll: review changes.
	groups := part groupBy: [ :each |
			          each isFile
				          ifTrue: [ 'Files' ]
				          ifFalse: [ each className ] ].

	self
		assert: (groups collect: [ :each | each name ]) asArray equals: #( 'A' 'Files' );
		assert: groups first children asArray equals: {
				changed.
				added };
		assert: part children asArray equals: groups asArray;
		assert: changed place equals: 'All › A › A>>bar changed'
]

{ #category : 'tests' }
CRReviewTest >> testMarkdownCarriesThePullRequestDescription [
	review description: 'Fixes the loader' , String lf , 'and its tests'.
	self assert: (review markdown includesSubstring: ('## Pull request description' , String lf , String lf , 'Fixes the loader' , String lf , 'and its tests'))
]

{ #category : 'tests' }
CRReviewTest >> testMarkdownHasTheNoteOnTheDescription [
	review descriptionNote: 'Shorter, please'.
	self assert: (review markdown includesSubstring: ('## Notes' , String lf , String lf , '### Pull request description' , String lf , String lf , 'Shorter, please'))
]

{ #category : 'tests' }
CRReviewTest >> testMarkdownHasTheNotesThenWhatIsNotReviewed [

	| part markdown |
	part := review part: 'Code' summary: ''.
	part addAll: {
			added.
			changed }.
	(review part: 'Unrelated' summary: '') add: file.
	changed
		reviewed: true;
		note: 'Why 2?'.
	part note: 'Split this'.

	markdown := review markdown.

	self
		assert: (markdown includesSubstring: '1 of 5 items reviewed.');
		assert: (markdown includesSubstring: '### Code (not reviewed)

Split this' withUnixLineEndings);
		assert: (markdown includesSubstring: '### Code › A>>bar changed (reviewed)

Why 2?' withUnixLineEndings);
		assert: (markdown includesSubstring: '- Unrelated › .project changed');
		assert: (markdown includesSubstring: '- Code › A>>foo added')
]

{ #category : 'tests' }
CRReviewTest >> testMarkdownLeavesOutAnEmptyDescription [
	self deny: (review markdown includesSubstring: 'Pull request description')
]

{ #category : 'tests - vocabulary' }
CRReviewTest >> testMarkingAWordMarksItsChangesInTheirParts [

	| part |
	part := review part: 'Code' summary: ''.
	part addAll: {
			added.
			changed }.
	review vocabulary first reviewed: true.
	self
		assert: added isReviewed;
		deny: changed isReviewed;
		deny: part isReviewed
]

{ #category : 'tests' }
CRReviewTest >> testMarkingTheLastChildMarksTheParents [

	| part sub |
	part := review part: 'All' summary: ''.
	sub := part part: 'Code' summary: ''.
	sub addAll: {
			added.
			changed }.
	added reviewed: true.
	self deny: sub isReviewed.
	changed reviewed: true.

	self
		assert: sub isReviewed;
		assert: part isReviewed
]

{ #category : 'tests' }
CRReviewTest >> testNewCodeIsNoMoveCandidate [

	| removed fresh |
	removed := self method: #create kind: #removed from: 'create
' , self groupBody to: nil.
	fresh := self method: #fresh kind: #added from: nil to: 'fresh
	| total |
	total := self items inject: 0 into: [ :sum :each | sum + each size ].
	^ total printString'.

	self assert: (CRReview title: 'pr' changes: { removed. fresh }) moveCandidates isEmpty
]

{ #category : 'tests - vocabulary' }
CRReviewTest >> testNumbersAreNotWords [

	self assert: (CRVocabulary wordsOf: 'test00Version35') asArray equals: #( 'test' 'version' )
]

{ #category : 'tests - vocabulary' }
CRReviewTest >> testOnlyAddedNamesHaveVocabulary [

	self
		assert: added addedWords asArray equals: #( 'foo' );
		assert: changed addedWords isEmpty;
		assert: changed oldWords asArray equals: #( 'bar' );
		assert: file addedWords isEmpty
]

{ #category : 'tests - accessors' }
CRReviewTest >> testOtherMethodsAreNotAccessors [

	self
		deny: (self method: 'name
	^ name ifNil: [ ''none'' ]') isAccessor;
		deny: (self method: 'name
	^ Name') isAccessor;
		deny: (self method: 'me
	^ self') isAccessor;
		deny: (self method: 'name: aString
	name := aString asUppercase') isAccessor;
		deny: file isAccessor
]

{ #category : 'tests' }
CRReviewTest >> testPartsNest [

	| part sub |
	part := review part: 'Resolution' summary: 'Choose versions'.
	sub := part part: 'Objects' summary: 'What a resolution holds'.
	sub add: changed.

	self
		assert: changed place equals: 'Resolution › Objects › A>>bar changed';
		assert: part lineCount equals: 2
]

{ #category : 'tests' }
CRReviewTest >> testRenamingAPartKeepsWhatItHolds [

	| part |
	part := review part: 'Code' summary: ''.
	part addAll: review changes.
	part name: 'Change the code'.

	self assert: part name equals: 'Change the code'.
	self assert: review unfiled isEmpty
]

{ #category : 'tests' }
CRReviewTest >> testReuseKeepsTheWhyOfTheAgent [

	| newAdded newer |
	added why: 'Asked in the review'.
	newAdded := (CRChange kind: #added from: nil to: added newSource)
		            packageName: 'P' className: 'A' selector: #foo;
		            yourself.
	(review part: 'Code' summary: 'The code') addAll: review changes copy.
	newer := CRReview title: 'pr' changes: { newAdded }.
	newer reuse: review.

	self assert: newAdded why equals: 'Asked in the review'
]

{ #category : 'tests' }
CRReviewTest >> testReuseTakesTheTreeNotesMovesAndMarksOfAnOlderReview [

	| old part newer newChanged newAdded newFile newExtra |
	part := review part: 'Code' summary: 'The code'.
	part addAll: {
			added.
			changed }.
	(review part: 'Unrelated' summary: '') add: file.
	added
		reviewed: true;
		note: 'ok'.
	changed reviewed: true.
	added movedFrom: changed.
	old := review.
	newAdded := (CRChange kind: #added from: nil to: added newSource)
		            packageName: 'P' className: 'A' selector: #foo;
		            yourself.
	newChanged := (CRChange
		               kind: #changed
		               from: 'bar
	^ 1'
		               to: 'bar
	^ 3')
		              packageName: 'P' className: 'A' selector: #bar;
		              yourself.
	newExtra := (CRChange kind: #added from: nil to: 'baz')
		            packageName: 'P' className: 'A' selector: #baz;
		            yourself.
	newFile := (CRChange kind: #changed from: 'a' to: 'b')
		           path: '.project';
		           yourself.
	newer := CRReview title: 'pr' changes: {
			         newAdded.
			         newChanged.
			         newExtra.
			         newFile }.

	self assert: (newer reuse: old) isEmpty.
	self
		assert: newAdded place equals: 'Code › A>>foo added';
		assert: newExtra place equals: 'Code › A>>baz added';
		assert: newAdded note equals: 'ok';
		assert: newAdded isReviewed;
		deny: newChanged isReviewed;
		assert: newAdded origins asArray equals: { newChanged };
		assert: (newer root children collect: [ :each | each summary ]) asArray equals: #( 'The code' '' )
]

{ #category : 'tests - vocabulary' }
CRReviewTest >> testSeriesIsSingular [

	self assert: (CRVocabulary wordsOf: 'versionSeries') asArray equals: #( 'version' 'series' )
]

{ #category : 'tests - vocabulary' }
CRReviewTest >> testSplitsIdentifiersIntoNormalizedWords [

	self
		assert: (CRVocabulary wordsOf: 'at:resolvedProjects:') asArray equals: #( 'resolved' 'project' );
		assert: (CRVocabulary wordsOf: 'MetacelloMVSGraph') asArray equals: #( 'metacello' 'mvs' 'graph' );
		assert: (CRVocabulary wordsOf: 'dependencies') asArray equals: #( 'dependency' )
]

{ #category : 'tests' }
CRReviewTest >> testTheHeadingNamesThePullRequest [
	self assert: review heading equals: review title.
	review pullRequestTitle: 'Fix the loader'.
	self
		assert: review heading equals: 'Fix the loader (' , review title , ')';
		assert: (review markdown beginsWith: '# Review: Fix the loader (' , review title , ')')
]

{ #category : 'tests' }
CRReviewTest >> testTheProtocolARepositoryWritesDoesNotMatter [
	| change |
	change := (CRChange kind: #changed from: 'old' to: '"running"' , (CRReviewTest >> #setUp) sourceCode)
		          packageName: 'CodeReview-Tests' className: 'CRReviewTest' selector: #setUp;
		          yourself.
	self assert: change isBrowsable
]

{ #category : 'tests' }
CRReviewTest >> testTheSizeLabelSaysLinesAndItems [

	| part |
	part := review part: 'All' summary: ''.
	part addAll: {
			added.
			changed }.

	self
		assert: added sizeLabel equals: '2 lines';
		assert: part sizeLabel equals: '2 items, 4 lines'
]

{ #category : 'tests - vocabulary' }
CRReviewTest >> testTheVocabularyGroupsChangesByWordNewOnesFirst [

	| fooBar words |
	fooBar := (CRChange kind: #added from: nil to: 'fooBar
	^ 1')
		          packageName: 'P' className: 'Graph' selector: #fooBar;
		          yourself.
	words := (CRReview title: 'pr' changes: {
			          added.
			          changed.
			          fooBar }) vocabulary first children.
	self
		assert: (words collect: [ :each | each title ]) asArray equals: #( 'foo (new)' 'graph (new)' 'bar' );
		assert: words first children asSet equals: {
				added.
				fooBar } asSet;
		assert: words last children asArray equals: { fooBar }
]

{ #category : 'tests - vocabulary' }
CRReviewTest >> testTheVocabularyOfTestsIsApart [

	| test vocabulary |
	test := (CRChange kind: #added from: nil to: 'testZork
	^ 1')
		        packageName: 'P' className: 'CRReviewTest' selector: #testZork;
		        yourself.
	vocabulary := (CRReview title: 'pr' changes: {
			               added.
			               test }) vocabulary.
	self
		assert: (vocabulary collect: [ :each | each title ]) asArray equals: #( 'Code' 'Tests' );
		assert: (vocabulary first children collect: [ :each | each word ]) asArray equals: #( 'foo' );
		assert: ((vocabulary last children collect: [ :each | each word ]) includes: 'zork')
]

{ #category : 'tests' }
CRReviewTest >> testUnfiledAreTheChangesInNoPart [

	(review part: 'Code' summary: '') addAll: (review changesSuchThat: [ :each | each isMethod ]).

	self assert: review unfiled asArray equals: { file }
]

{ #category : 'tests' }
CRReviewTest >> testUnmarkingAChildUnmarksTheParents [

	| part sub |
	part := review part: 'All' summary: ''.
	sub := part part: 'Code' summary: ''.
	sub addAll: {
			added.
			changed }.
	added reviewed: true.
	changed reviewed: true.
	changed reviewed: false.

	self
		deny: sub isReviewed;
		deny: part isReviewed;
		assert: added isReviewed
]
