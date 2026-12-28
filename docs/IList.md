# IList\<T\>

`IList<T>` keeps items in the order in which you add them. You can read, replace, insert and remove items by position, and the first position is 0. A list can hold the same value more than once. Several threads can use the same list at the same time. A list made with `NewObjectList` also owns its objects: it frees an object when you remove it.

## File reference

| File | Contents |
|---|---|
| [Collections4D.Interfaces.pas](../src/Collections4D.Interfaces.pas) | The interface `IList<T>` |
| [Collections4D.Factory.pas](../src/Collections4D.Factory.pas) | `TCollections`, which creates the list |
| [Collections4D.List.pas](../src/Collections4D.List.pas) | `TInterfacedList<T>`, the class behind the interface |
| [Collections4D.Collection.Base.pas](../src/Collections4D.Collection.Base.pas) | `TBaseCollection<T>`, the base class of all collections |
| [Collections4D.ReadOnly.pas](../src/Collections4D.ReadOnly.pas) | The views that `AsReadOnly` returns |
| [Collections4D.Query.pas](../src/Collections4D.Query.pas) | `TQuery<T>`, which `Query` returns |
| [Collections4D.Exceptions.pas](../src/Collections4D.Exceptions.pas) | The exceptions |

## Example

```delphi
program ListExample;

{$APPTYPE CONSOLE}

uses
  Collections4D.Interfaces,
  Collections4D.Factory;

begin
  const Names = TCollections.NewList<string>;
  Names.Add('Carol');
  Names.AddRange(['Alice', 'Bob']);
  Names.Sort;

  for var Name in Names do
  begin
    Writeln(Name);
  end;
end.
```

This writes `Alice`, `Bob` and `Carol`.

## Properties

| Name | Purpose | Example |
|---|---|---|
| `Count` | The number of items. | `Writeln(Names.Count);` |
| `IsEmpty` | True when the list has no items. | `if Names.IsEmpty then Exit;` |
| `Items[Index]` | Reads or replaces the item at a position. You can leave out the word `Items`. | `Names[0] := 'Dave';` |

## Methods

| Name | Purpose | Example |
|---|---|---|
| `Add` | Adds an item at the end and returns its position. | `const Position = Names.Add('Dave');` |
| `AddRange` | Adds several items at the end. | `Names.AddRange(['Dave', 'Eve']);` |
| `Insert` | Puts an item at a position; the items after it move up. | `Names.Insert(0, 'Dave');` |
| `Remove` | Removes the first item with this value. Returns False when there is none. | `const IsRemoved = Names.Remove('Bob');` |
| `Delete` | Removes the item at a position. | `Names.Delete(0);` |
| `RemoveAll` | Removes all items for which your function returns True, and returns how many. | `Names.RemoveAll(function(Name: string): Boolean begin Result := Name.IsEmpty; end);` |
| `Extract` | Removes the first item with this value and returns it. The list does not free it. Raises `EKeyNotFound` when there is none. | `const Name = Names.Extract('Bob');` |
| `ExtractAll` | Removes all items in one step and returns them. The list does not free them. | `const Taken = Names.ExtractAll;` |
| `Clear` | Removes all items. | `Names.Clear;` |
| `Contains` | True when the value is in the list. | `const HasBob = Names.Contains('Bob');` |
| `IndexOf` | The position of the first item with this value, or -1 when there is none. | `const Position = Names.IndexOf('Bob');` |
| `Sort` | Sorts the list, in the default order or with your own comparer. Items with the same sort order keep their order. | `Names.Sort(TIStringComparer.Ordinal);` |
| `Query` | Starts a query on a copy of the items, for example to filter them. | `const FirstTwo = Names.Query.Take(2).ToArray;` |
| `ToArray` | Returns a copy of the items as an array. | `const Copied = Names.ToArray;` |
| `AsReadOnly` | Returns a view that follows the list but cannot change it. | `const View = Names.AsReadOnly;` |
| `for..in` | Goes through a copy of the items, so you can change the list inside the loop. | `for var Name in Names do Writeln(Name);` |

A position that does not exist raises `EIndexOutOfRange`.

`Extract` and `ExtractAll` of a list that owns its objects wait until no function of `RemoveAll` in another thread uses them. See [Thread safety and limits](ThreadSafety.md).

`NewObjectList<TPerson>(False)` makes a list of objects that it does not own, so you free them yourself.

To show the items in a WebStencils template, use a [`TCollectionView<T>`](TCollectionView.md).
