# ISet\<T\>

`ISet<T>` holds every value only once. Adding a value that is already there changes nothing. The values have no fixed order and no position. You can combine a set with another collection, for example to keep only the values that are in both. Several threads can use the same set at the same time.

## File reference

| File | Contents |
|---|---|
| [Collections4D.Interfaces.pas](../src/Collections4D.Interfaces.pas) | The interface `ISet<T>` |
| [Collections4D.Factory.pas](../src/Collections4D.Factory.pas) | `TCollections`, which creates the set |
| [Collections4D.UniqueSet.pas](../src/Collections4D.UniqueSet.pas) | `TInterfacedSet<T>`, the class behind the interface |
| [Collections4D.Collection.Base.pas](../src/Collections4D.Collection.Base.pas) | `TBaseCollection<T>`, the base class of all collections |
| [Collections4D.ReadOnly.pas](../src/Collections4D.ReadOnly.pas) | The views that `AsReadOnly` returns |
| [Collections4D.Query.pas](../src/Collections4D.Query.pas) | `TQuery<T>`, which `Query` returns |

## Example

```delphi
program SetExample;

{$APPTYPE CONSOLE}

uses
  Collections4D.Interfaces,
  Collections4D.Factory;

begin
  const Colors = TCollections.NewSet<string>;
  Colors.Add('red');
  Colors.Add('blue');

  const IsNew = Colors.Add('red');
  Writeln(IsNew);
  Writeln(Colors.Count);
end.
```

This writes `FALSE` and `2`.

In the examples below, `Others` is another set or list of strings.

## Properties

| Name | Purpose | Example |
|---|---|---|
| `Count` | The number of values. | `Writeln(Colors.Count);` |
| `IsEmpty` | True when the set has no values. | `if Colors.IsEmpty then Exit;` |

## Methods

| Name | Purpose | Example |
|---|---|---|
| `Add` | Adds a value. Returns False when it was already there. | `const IsNew = Colors.Add('green');` |
| `Remove` | Removes a value. Returns False when it is missing. | `const IsRemoved = Colors.Remove('red');` |
| `RemoveAll` | Removes all values for which your function returns True, and returns how many. | `Colors.RemoveAll(function(Color: string): Boolean begin Result := Color.StartsWith('dark'); end);` |
| `ExtractAll` | Removes all values in one step and returns them. | `const Taken = Colors.ExtractAll;` |
| `Clear` | Removes all values. | `Colors.Clear;` |
| `Contains` | True when the value is in the set. | `const HasRed = Colors.Contains('red');` |
| `UnionWith` | Adds all values of the other collection. | `Colors.UnionWith(Others);` |
| `IntersectWith` | Keeps only the values that are also in the other collection. | `Colors.IntersectWith(Others);` |
| `ExceptWith` | Removes the values that are in the other collection. | `Colors.ExceptWith(Others);` |
| `IsSubsetOf` | True when the other collection contains all values of this set. | `const IsPart = Colors.IsSubsetOf(Others);` |
| `SetEquals` | True when both have the same values. Order and duplicates do not count. | `const IsSame = Colors.SetEquals(Others);` |
| `Query` | Starts a query on a copy of the values, for example to sort them. | `const Sorted = Colors.Query.Ordered.ToArray;` |
| `ToArray` | Returns a copy of the values as an array. | `const Copied = Colors.ToArray;` |
| `AsReadOnly` | Returns a view that follows the set but cannot change it. | `const View = Colors.AsReadOnly;` |
| `for..in` | Goes through a copy of the values, so you can change the set inside the loop. | `for var Color in Colors do Writeln(Color);` |

To show the items in a WebStencils template, use a [`TCollectionView<T>`](TCollectionView.md).
