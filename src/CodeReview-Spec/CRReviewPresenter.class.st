"
I am the review tool. Left: the tree of the review (parts, then changes), each item with its size in lines, a check when reviewed and a pencil when it has a note. Right: the selected item, its purpose or its diff, its Reviewed mark and its note. Browse opens the changed class or method; Export copies the notes as Markdown, for the chat.

	(CRReviewPresenter on: aReview) open
"
Class {
	#name : 'CRReviewPresenter',
	#superclass : 'SpPresenter',
	#instVars : [
		'review',
		'tree',
		'exportButton',
		'hideAccessorsCheckBox',
		'groupByList',
		'sortList',
		'tabs',
		'item',
		'pullRequest',
		'markAllButton',
		'unmarkAllButton'
	],
	#category : 'CodeReview-Spec',
	#package : 'CodeReview-Spec'
}

{ #category : 'accessing' }
CRReviewPresenter >> changeView [
	^ item changeView
]

{ #category : 'tree' }
CRReviewPresenter >> childrenOf: anItem [
	"What the tree shows under anItem: the words of a list in the chosen order; nothing in the flat list of notes"

	| children |
	self showsNotes ifTrue: [ ^ #(  ) ].
	children := anItem childrenShowing: self filter.
	^ anItem isWordList
		  ifTrue: [ self sortWords: children ]
		  ifFalse: [ children ]
]

{ #category : 'actions' }
CRReviewPresenter >> collapseSelected [
	"Collapse the selected item in the tree (left arrow key)"

	tree selectedItem ifNil: [ ^ self ].
	tree collapsePath: tree selection selectedPath
]

{ #category : 'layout' }
CRReviewPresenter >> defaultLayout [
	^ SpPanedLayout newLeftToRight
		  positionOfSlider: 0.35;
		  add: (SpBoxLayout newTopToBottom
				   add: (SpBoxLayout newLeftToRight
						    add: groupByList;
						    add: sortList;
						    addLast: hideAccessorsCheckBox expand: false;
						    yourself)
				   expand: false;
				   add: tree;
				   yourself);
		  add: (SpBoxLayout newTopToBottom
				   add: (SpBoxLayout newLeftToRight
						    addLast: markAllButton expand: false;
						    addLast: unmarkAllButton expand: false;
						    addLast: exportButton expand: false;
						    yourself)
				   expand: false;
				   add: tabs;
				   yourself);
		  yourself
]

{ #category : 'accessing' }
CRReviewPresenter >> description [
	"The text of the pull request description, in its own tab: the reviewer edits it there"

	^ pullRequest description
]

{ #category : 'actions' }
CRReviewPresenter >> expandSelected [
	"Expand the selected item in the tree (right arrow key)"

	tree selectedItem ifNil: [ ^ self ].
	tree expandPath: tree selection selectedPath
]

{ #category : 'actions' }
CRReviewPresenter >> export [

	Clipboard clipboardText: review markdown.
	self inform: 'The review notes are in the clipboard'
]

{ #category : 'tree' }
CRReviewPresenter >> filter [
	"Which changes the tree shows"

	^ hideAccessorsCheckBox state
		  ifTrue: [ [ :change | change isAccessor not ] ]
		  ifFalse: [ [ :change | true ] ]
]

{ #category : 'tree' }
CRReviewPresenter >> groupByList [

	^ groupByList
]

{ #category : 'tree' }
CRReviewPresenter >> hideAccessorsCheckBox [

	^ hideAccessorsCheckBox
]

{ #category : 'actions' }
CRReviewPresenter >> iconFor: anItem [
	"Moved, added, removed or changed, for a change; none for a part"

	anItem isChange ifFalse: [ ^ nil ].
	^ self iconNamed: (CRChangePresenter iconNameFor: anItem)
]

{ #category : 'initialization' }
CRReviewPresenter >> initializePresenters [

	tree := self newTree
		        children: [ :each | self childrenOf: each ];
		        display: [ :each | self labelFor: each ];
		        displayIcon: [ :each | self iconFor: each ];
		        contextMenu: [ self reviewMenu ];
		        actions: self treeActions;
		        whenSelectionChangedDo: [ :selection |
			        self show: selection selectedItem ];
		        yourself.
	hideAccessorsCheckBox := self newCheckBox
		                         label: 'Hide accessors';
		                         whenChangedDo: [ self updateTree ];
		                         yourself.
	groupByList := self newDropList
		               items: #( 'Parts' 'Vocabulary' 'Notes' );
		               display: [ :each | 'Group by: ' , each ];
		               whenSelectedItemChangedDo: [ self updateTree ];
		               yourself.
	sortList := self newDropList
		            items: #( 'Alphabetical' 'Occurrences' );
		            display: [ :each | 'Sort: ' , each ];
		            whenSelectedItemChangedDo: [ self updateTree ];
		            yourself.
	item := self instantiate: CRItemPresenter on: review.
	item whenReviewedDo: [ tree refresh ].
	item note addShortcutWith: [ :action |
			action
				shortcutKey: KeyboardKey enter asKeyCombination actionModifier;
				action: [ self markReviewedAndSelectNext ] ].
	pullRequest := self instantiate: CRPullRequestPresenter on: review.
	tabs := self newNotebook
		        addPageTitle: 'Item' provider: [ item ];
		        addPageTitle: 'Pull request' provider: [ pullRequest ];
		        selectPageIndex: 2;
		        yourself.
	markAllButton := self newButton
		                 label: 'Mark all as reviewed';
		                 action: [ self markAllReviewed ];
		                 yourself.
	unmarkAllButton := self newButton
		                   label: 'Unmark all';
		                   action: [ self unmarkAllReviewed ];
		                   yourself.
	exportButton := self newButton
		                label: 'Export';
		                action: [ self export ];
		                yourself.
	self updateTree
]

{ #category : 'initialization' }
CRReviewPresenter >> initializeWindow: aWindowPresenter [

	super initializeWindow: aWindowPresenter.
	aWindowPresenter
		title: 'Review: ' , review heading;
		initialExtent: 1300 @ 850
]

{ #category : 'accessing' }
CRReviewPresenter >> item [
	^ item
]

{ #category : 'tree' }
CRReviewPresenter >> labelFor: anItem [

	^ String streamContents: [ :stream |
			  stream
				  nextPutAll: (anItem isReviewed
						   ifTrue: [ '✓ ' ]
						   ifFalse: [ '   ' ]);
				  nextPutAll: anItem title;
				  nextPutAll: '  (';
				  nextPutAll: (anItem sizeLabelShowing: self filter);
				  nextPutAll: ')'.
			  anItem hasNote ifTrue: [ stream nextPutAll: '  ✎' ] ]
]

{ #category : 'accessing' }
CRReviewPresenter >> markAllButton [
	^ markAllButton
]

{ #category : 'actions' }
CRReviewPresenter >> markAllReviewed [
	"Mark every item reviewed, and show the marks"

	review markAllReviewed.
	tree refresh.
	self show: tree selectedItem
]

{ #category : 'actions' }
CRReviewPresenter >> markReviewedAndSelectNext [
	"Mark the selected change reviewed and pass to the next item in the tree (command+enter in the note), leaving the keyboard focus on the tree to navigate with the arrows. The note is already saved on the change, as it is typed."

	tree selectedItem ifNil: [ ^ self ].
	tree selectedItem isChange ifFalse: [ ^ self ].
	self markSelected: true.
	self selectNextItem.
	tree takeKeyboardFocus
]

{ #category : 'actions' }
CRReviewPresenter >> markSelected: aBoolean [
	"Mark the selected item from the menu, and show the new mark"

	tree selectedItem ifNil: [ ^ self ].
	tree selectedItem reviewed: aBoolean.
	tree refresh.
	self show: tree selectedItem
]

{ #category : 'tree' }
CRReviewPresenter >> nextPath [
	"The path of the item after the selected one in the tree: its first shown child when the selected item is shown expanded, otherwise its next sibling, or an ancestor's next sibling. Nil when the selected item is the last one shown."

	| path siblings |
	path := tree selection selectedPath.
	path ifNil: [ ^ nil ].
	((tree isExpanded: path) and: [
		 (self childrenOf: tree selectedItem) isNotEmpty ]) ifTrue: [
		^ path , #( 1 ) ].
	path size to: 1 by: -1 do: [ :level |
			siblings := self siblingsAtLevel: level alongPath: path.
			(path at: level) < siblings size ifTrue: [
					| next |
					next := path copy.
					next at: level put: (path at: level) + 1.
					^ next copyFrom: 1 to: level ] ].
	^ nil
]

{ #category : 'accessing' }
CRReviewPresenter >> note [
	^ item note
]

{ #category : 'accessing' }
CRReviewPresenter >> pullRequest [
	^ pullRequest
]

{ #category : 'actions' }
CRReviewPresenter >> reviewMenu [

	^ self newMenu
		  addGroup: [ :group |
				  group
					  addItem: [ :item |
							  item
								  name: 'Mark reviewed';
								  action: [ self markSelected: true ] ];
					  addItem: [ :item |
							  item
								  name: 'Mark not reviewed';
								  action: [ self markSelected: false ] ] ];
		  yourself
]

{ #category : 'accessing' }
CRReviewPresenter >> reviewedCheckBox [
	^ item reviewedCheckBox
]

{ #category : 'tree' }
CRReviewPresenter >> roots [
	"The parts of the review, the words of its code and of its tests, or the items with a note"

	| byVocabulary |
	byVocabulary := groupByList selectedItem = 'Vocabulary'.
	sortList enabled: byVocabulary.
	self showsNotes ifTrue: [ ^ review items select: [ :each | each hasNote ] ].
	^ (byVocabulary
		   ifTrue: [ review vocabulary ]
		   ifFalse: [ review root children ]) select: [ :each | each shows: self filter ]
]

{ #category : 'tree' }
CRReviewPresenter >> selectNextItem [
	"Select the item after the selected one in the tree, when there is one"

	self nextPath ifNotNil: [ :path | tree selectPath: path ]
]

{ #category : 'initialization' }
CRReviewPresenter >> setModelBeforeInitialization: aReview [

	review := aReview
]

{ #category : 'showing' }
CRReviewPresenter >> show: anItemOrNil [
	"Show anItemOrNil in the Item tab (the description of the pull request has its own tab), opening that tab when an item is selected so its diff and note are seen at once"

	anItemOrNil ifNotNil: [ tabs selectPageIndex: 1 ].
	item show: anItemOrNil
]

{ #category : 'testing' }
CRReviewPresenter >> showsNotes [
	"Whether the tree lists only the items with a note, flat"

	^ groupByList selectedItem = 'Notes'
]

{ #category : 'tree' }
CRReviewPresenter >> siblingsAtLevel: aLevel alongPath: aPath [
	"The items shown at aLevel on the way to aPath: the roots, or the shown children of each ancestor on the path"

	| siblings |
	siblings := self roots.
	1 to: aLevel - 1 do: [ :index |
		siblings := self childrenOf: (siblings at: (aPath at: index)) ].
	^ siblings
]

{ #category : 'tree' }
CRReviewPresenter >> sortList [

	^ sortList
]

{ #category : 'tree' }
CRReviewPresenter >> sortWords: aCollectionOfWords [
	"New words first, as the review gives them; then alphabetically or by the changes adding them, most first"

	sortList selectedItem = 'Occurrences' ifFalse: [ ^ aCollectionOfWords ].
	^ aCollectionOfWords asSortedCollection: [ :a :b |
			  a isNew = b isNew
				  ifTrue: [ a occurrences > b occurrences or: [ a occurrences = b occurrences and: [ a word <= b word ] ] ]
				  ifFalse: [ a isNew ] ]
]

{ #category : 'accessing' }
CRReviewPresenter >> summary [
	^ item summary
]

{ #category : 'accessing' }
CRReviewPresenter >> tabs [
	^ tabs
]

{ #category : 'actions' }
CRReviewPresenter >> toggleReviewedSelected [
	"Toggle the Reviewed mark of the selected item (spacebar), as the menu and the Reviewed checkbox do"

	tree selectedItem ifNil: [ ^ self ].
	self markSelected: tree selectedItem isReviewed not
]

{ #category : 'accessing - tests' }
CRReviewPresenter >> tree [

	^ tree
]

{ #category : 'actions' }
CRReviewPresenter >> treeActions [
	"The tree shortcuts: expand and collapse with the left and right arrow keys, and toggle the Reviewed mark with the spacebar. They sit on the tree only, so the note and description fields keep their own arrows and space."

	^ SpActionGroup new
		  addShortcutWith: [ :action |
				  action
					  shortcutKey: KeyboardKey right asKeyCombination;
					  action: [ self expandSelected ] ];
		  addShortcutWith: [ :action |
				  action
					  shortcutKey: KeyboardKey left asKeyCombination;
					  action: [ self collapseSelected ] ];
		  addShortcutWith: [ :action |
				  action
					  shortcutKey: KeyboardKey space asKeyCombination;
					  action: [ self toggleReviewedSelected ] ];
		  yourself
]

{ #category : 'accessing' }
CRReviewPresenter >> unmarkAllButton [

	^ unmarkAllButton
]

{ #category : 'actions' }
CRReviewPresenter >> unmarkAllReviewed [
	"Mark every item not reviewed, and show the marks"

	review unmarkAllReviewed.
	tree refresh.
	self show: tree selectedItem
]

{ #category : 'tree' }
CRReviewPresenter >> updateTree [
	"Show the tree again after the filter or the grouping changed"

	tree roots: self roots.
	self show: nil
]
