# ISortedList\<T\>

`ISortedList<T>` keeps its items sorted all the time. You add an item, and the list puts it in the right place. You can read items by position, but you cannot choose the position of a new item. Items with the same sort order stay in the order in which you added them. A list made with `NewSortedObjectList` also owns its objects: it frees an object when you remove it.

## File reference

| File | Contents |
|---|---|
| [Collections4D.Interfaces.pas](../src/Collections4D.Interfaces.pas) | The interface `ISortedList<T>` |
| [Collections4D.Factory.pas](../src/Collections4D.Factory.pas) | `TCollections`, which creates the list |
| [Collections4D.SortedList.pas](../src/Collections4D.SortedList.pas) | `TInterfacedSortedList<T>`, the class behind the interface |
| [Collections4D.List.pas](../src/Collections4D.List.pas) | `TBaseIndexedList<T>`, the base class of both lists |
| [Collections4D.Collection.Base.pas](../src/Collections4D.Collection.Base.pas) | `TBaseCollection<T>`, the base class of all collections |
| [Collections4D.ReadOnly.pas](../src/Collections4D.ReadOnly.pas) | The views that `AsReadOnly` returns |
| [Collections4D.Query.pas](../src/Collections4D.Query.pas) | `TQuery<T>`, which `Query` returns |
| [Collections4D.Exceptions.pas](../src/Collections4D.Exceptions.pas) | The exceptions |

## Example

```delphi
program SortedListExample;

{$APPTYPE CONSOLE}

uses
  Collections4D.Interfaces,
  Collections4D.Factory;

begin
  const Scores = TCollections.NewSortedList<Integer>;
  Scores.Add(30);
  Scores.AddRange([10, 20]);

  for var Score in Scores do
  begin
    Writeln(Score);
  end;
end.
```

This writes `10`, `20` and `30`.

## Properties

| Name | Purpose | Example |
|---|---|---|
| `Count` | The number of items. | `Writeln(Scores.Count);` |
| `IsEmpty` | True when the list has no items. | `if Scores.IsEmpty then Exit;` |
| `Items[Index]` | Reads the item at a position. The first position is 0. You can leave out the word `Items`. | `const Lowest = Scores[0];` |

## Methods

| Name | Purpose | Example |
|---|---|---|
| `Add` | Adds an item in the right place and returns its position. | `const Position = Scores.Add(15);` |
| `AddRange` | Adds several items, each in the right place. | `Scores.AddRange([15, 25]);` |
| `Remove` | Removes the first item with this value. Returns False when there is none. | `const IsRemoved = Scores.Remove(20);` |
| `Delete` | Removes the item at a position. | `Scores.Delete(0);` |
| `RemoveAll` | Removes all items for which your function returns True, and returns how many. | `Scores.RemoveAll(function(Score: Integer): Boolean begin Result := (Score < 10); end);` |
| `Extract` | Removes the first item with this value and returns it. The list does not free it. Raises `EKeyNotFound` when there is none. | `const Score = Scores.Extract(20);` |
| `ExtractAll` | Removes all items in one step and returns them. The list does not free them. | `const Taken = Scores.ExtractAll;` |
| `Clear` | Removes all items. | `Scores.Clear;` |
| `Contains` | True when the value is in the list. | `const HasTwenty = Scores.Contains(20);` |
| `IndexOf` | The position of the first item with this value, or -1 when there is none. | `const Position = Scores.IndexOf(20);` |
| `Query` | Starts a query on a copy of the items, for example to filter them. | `const TopTwo = Scores.Query.TakeLast(2).ToArray;` |
| `ToArray` | Returns a copy of the items as an array. | `const Copied = Scores.ToArray;` |
| `AsReadOnly` | Returns a view that follows the list but cannot change it. | `const View = Scores.AsReadOnly;` |
| `for..in` | Goes through a copy of the items, so you can change the list inside the loop. | `for var Score in Scores do Writeln(Score);` |

A position that does not exist raises `EIndexOutOfRange`.

`NewSortedObjectList<TPerson>(Comparer, False)` makes a list of objects that it does not own, so you free them yourself.

Do not change the sort order of an object while it is in the list, because the list then cannot find it any more.

To show the items in a WebStencils template, use a [`TCollectionView<T>`](TCollectionView.md).
