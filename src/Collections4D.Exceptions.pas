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

resourcestring
  IndexOutOfRangeMessage = 'Index %d is out of range, the number of items is %d';
  EmptyCollectionMessage = 'The collection is empty';
  ItemNotFoundMessage = 'The item is not in the collection';
  NoMatchMessage = 'No item matches the condition';
  MultipleMatchesMessage = 'More than one item matches';
  NegativeAmountMessage = 'The amount must not be negative: %d';
  RangeTooLargeMessage = 'A range of %d numbers from %d exceeds the largest integer';

implementation

end.
