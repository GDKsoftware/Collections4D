# IMultiMap\<K, V\>

`IMultiMap<K, V>` stores several values for one key. The values of a key stay in the order in which you add them, and the same value can occur more than once. The keys have no fixed order. A key disappears when you remove its last value. A map made with `NewObjectMultiMap` also owns its values: it frees a value when you remove it.

## File reference

| File | Contents |
|---|---|
| [Collections4D.Interfaces.pas](../src/Collections4D.Interfaces.pas) | The interface `IMultiMap<K, V>` |
| [Collections4D.Factory.pas](../src/Collections4D.Factory.pas) | `TCollections`, which creates the map |
| [Collections4D.MultiMap.pas](../src/Collections4D.MultiMap.pas) | `TInterfacedMultiMap<K, V>`, the class behind the interface |
| [Collections4D.Collection.Base.pas](../src/Collections4D.Collection.Base.pas) | `TBaseCollection<T>`, the base class of all collections |
| [Collections4D.Query.pas](../src/Collections4D.Query.pas) | `TQuery<T>`, which `Query` returns |

## Example

```delphi
program MultiMapExample;

{$APPTYPE CONSOLE}

uses
  Collections4D.Interfaces,
  Collections4D.Factory;

begin
  const Phones = TCollections.NewMultiMap<string, string>;
  Phones.Add('Alice', '555-0101');
  Phones.Add('Alice', '555-0102');
  Phones.Add('Bob', '555-0103');

  for var Phone in Phones['Alice'] do
  begin
    Writeln(Phone);
  end;
end.
```

This writes `555-0101` and `555-0102`.

## Properties

| Name | Purpose | Example |
|---|---|---|
| `Count` | The number of pairs, so all values of all keys together. | `Writeln(Phones.Count);` |
| `IsEmpty` | True when the map has no pairs. | `if Phones.IsEmpty then Exit;` |
| `Items[Key]` | Returns a copy of the values of a key. The array is empty when the key is missing. You can leave out the word `Items`. | `const Numbers = Phones['Alice'];` |

## Methods

| Name | Purpose | Example |
|---|---|---|
| `Add` | Adds a value to a key. | `Phones.Add('Bob', '555-0104');` |
| `Remove` | Removes the first equal value of a key. Returns False when there is none. | `const IsRemoved = Phones.Remove('Alice', '555-0101');` |
| `RemoveKey` | Removes a key with all its values. Returns False when the key is missing. | `const IsRemoved = Phones.RemoveKey('Alice');` |
| `Extract` | Removes the first equal value of a key and returns it. The map does not free it. Raises `EKeyNotFound` when there is none. | `const Number = Phones.Extract('Alice', '555-0101');` |
| `ExtractKey` | Removes a key and returns its values. The map does not free them. The array is empty when the key is missing. | `const Numbers = Phones.ExtractKey('Alice');` |
| `ExtractAll` | Removes all pairs in one step and returns them. The map does not free the values. | `const Pairs = Phones.ExtractAll;` |
| `ContainsKey` | True when the key has at least one value. | `const HasBob = Phones.ContainsKey('Bob');` |
| `Contains` | True when this pair of key and value exists. `TPair` is in `System.Generics.Collections`. | `const HasPair = Phones.Contains(TPair<string, string>.Create('Bob', '555-0103'));` |
| `Keys` | Returns a copy of all keys. | `const Names = Phones.Keys;` |
| `Clear` | Removes all keys and values. | `Phones.Clear;` |
| `Query` | Starts a query on a copy of the pairs. | `const FirstPair = Phones.Query.First;` |
| `ToArray` | Returns a copy of the pairs as an array. | `const Pairs = Phones.ToArray;` |
| `for..in` | Goes through a copy of the pairs, so you can change the map inside the loop. | `for var Pair in Phones do Writeln(Pair.Value);` |
