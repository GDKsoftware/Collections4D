unit Collections4D.Exceptions;

interface

uses
  System.SysUtils;

type
  ECollection = class(Exception);

  EIndexOutOfRange = class(ECollection);
  EKeyNotFound = class(ECollection);
  EDuplicateKey = class(ECollection);
  EEmptyCollection = class(ECollection);
  ENoMatch = class(ECollection);
  EMultipleMatches = class(ECollection);
  ETooManyItems = class(ECollection);
  EInconsistentOrder = class(ECollection);
  ECollectionChanged = class(ECollection);
  EUpdateConflict = class(ECollection);

resourcestring
  IndexOutOfRangeMessage = 'Index %d is out of range, the number of items is %d';
  EmptyCollectionMessage = 'The collection is empty';
  ItemNotFoundMessage = 'The item is not in the collection';
  KeyNotFoundMessage = 'The key is not in the dictionary';
  DuplicateKeyMessage = 'The key is already in the dictionary';
  NoMatchMessage = 'No item matches the condition';
  MultipleMatchesMessage = 'More than one item matches';
  TooManyItemsMessage = 'A collection or query cannot have more than %d items';
  InconsistentOrderMessage = 'The comparer does not give the same order each time';
  ChangedWhileSortingMessage = 'The comparer changed the number of items while the list was sorted';
  UpdateConflictMessage = 'The value was changed during each of the %d attempts to update it';
  NegativeAmountMessage = 'The amount must not be negative: %d';
  RangeTooLargeMessage = 'A range of %d numbers from %d exceeds the largest integer';
  ViewWithoutCollectionMessage = 'A view needs a collection';

implementation

end.
