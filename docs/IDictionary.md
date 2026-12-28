# IDictionary\<K, V\>

`IDictionary<K, V>` stores values that you find again with a key. Every key occurs only once. A dictionary made with `NewDictionary` has no fixed order; one made with `NewSortedDictionary` is sorted by key. Several threads can use the same dictionary at the same time. A dictionary made with `NewObjectDictionary` or `NewSortedObjectDictionary` also owns its values: it frees a value when you remove or replace it.

## File reference

| File | Contents |
|---|---|
| [Collections4D.Interfaces.pas](../src/Collections4D.Interfaces.pas) | The interface `IDictionary<K, V>` |
| [Collections4D.Factory.pas](../src/Collections4D.Factory.pas) | `TCollections`, which creates the dictionary |
| [Collections4D.Dictionary.pas](../src/Collections4D.Dictionary.pas) | `TInterfacedDictionary<K, V>`, the class behind `NewDictionary`, and its base class `TBaseKeyedCollection<K, V>` |
| [Collections4D.SortedDictionary.pas](../src/Collections4D.SortedDictionary.pas) | `TInterfacedSortedDictionary<K, V>`, the class behind `NewSortedDictionary` |
| [Collections4D.Collection.Base.pas](../src/Collections4D.Collection.Base.pas) | `TBaseCollection<T>`, the base class of all collections |
| [Collections4D.ReadOnly.pas](../src/Collections4D.ReadOnly.pas) | The views that `AsReadOnly` returns |
| [Collections4D.Query.pas](../src/Collections4D.Query.pas) | `TQuery<T>`, which `Query` returns |
| [Collections4D.Exceptions.pas](../src/Collections4D.Exceptions.pas) | The exceptions |

## Example

```delphi
program DictionaryExample;

{$APPTYPE CONSOLE}

uses
  Collections4D.Interfaces,
  Collections4D.Factory;

begin
  const Ages = TCollections.NewSortedDictionary<string, Integer>;
  Ages.Add('Bob', 41);
  Ages.Add('Alice', 35);
  Ages['Bob'] := 42;

  for var Pair in Ages do
  begin
    Writeln(Pair.Key, ' is ', Pair.Value);
  end;
end.
```

This writes `Alice is 35` and `Bob is 42`.

## Properties

| Name | Purpose | Example |
|---|---|---|
| `Count` | The number of keys. | `Writeln(Ages.Count);` |
| `IsEmpty` | True when the dictionary has no keys. | `if Ages.IsEmpty then Exit;` |
| `Items[Key]` | Reads the value of a key, or raises `EKeyNotFound`. Writing adds the key or replaces its value. You can leave out the word `Items`. | `Ages['Bob'] := 42;` |

## Methods

| Name | Purpose | Example |
|---|---|---|
| `Add` | Adds a key with its value. Raises `EDuplicateKey` when the key exists. | `Ages.Add('Carol', 28);` |
| `TryAdd` | Adds a key with its value. Returns False when the key exists, and changes nothing. | `const IsAdded = Ages.TryAdd('Carol', 28);` |
| `AddOrSet` | Adds the key, or replaces its value. | `Ages.AddOrSet('Bob', 42);` |
| `GetOrAdd` | Returns the value of a key. When the key is missing, your function makes the value first. | `const Age = Ages.GetOrAdd('Carol', function(Name: string): Integer begin Result := 28; end);` |
| `AddOrUpdate` | Adds the key with a value. When the key exists, your function makes the new value from the old one. Returns the value that was stored. | `Ages.AddOrUpdate('Bob', 1, function(Age: Integer): Integer begin Result := Age + 1; end);` |
| `TryGetValue` | Reads the value of a key. Returns False when the key is missing. | `var Age: Integer; if Ages.TryGetValue('Bob', Age) then Writeln(Age);` |
| `ContainsKey` | True when the key exists. | `const HasBob = Ages.ContainsKey('Bob');` |
| `Contains` | True when this pair of key and value exists. `TPair` is in `System.Generics.Collections`. | `const HasPair = Ages.Contains(TPair<string, Integer>.Create('Bob', 41));` |
| `Keys` | Returns a copy of all keys. | `const Names = Ages.Keys;` |
| `Values` | Returns a copy of all values. | `const AllAges = Ages.Values;` |
| `Remove` | Removes a key and its value. Returns False when the key is missing. | `const IsRemoved = Ages.Remove('Bob');` |
| `RemoveAll` | Removes all pairs for which your function returns True, and returns how many. | `Ages.RemoveAll(function(Pair: TPair<string, Integer>): Boolean begin Result := (Pair.Value < 18); end);` |
| `TryExtract` | Removes a key and gives you its value. The dictionary does not free it. Returns False when the key is missing. | `var Age: Integer; if Ages.TryExtract('Bob', Age) then Writeln(Age);` |
| `ExtractAll` | Removes all pairs in one step and gives them to you. The dictionary does not free the values. | `const Pairs = Ages.ExtractAll;` |
| `Clear` | Removes all keys and values. | `Ages.Clear;` |
| `Query` | Starts a query on a copy of the pairs. | `const FirstPair = Ages.Query.First;` |
| `ToArray` | Returns a copy of the pairs as an array. | `const Pairs = Ages.ToArray;` |
| `AsReadOnly` | Returns a view that follows the dictionary but cannot change it. | `const View = Ages.AsReadOnly;` |
| `for..in` | Goes through a copy of the pairs, so you can change the dictionary inside the loop. | `for var Pair in Ages do Writeln(Pair.Key);` |

When several threads ask `GetOrAdd` for the same missing key, your function can run more than once. All threads get the value that was stored first.

`AddOrUpdate` is safe for counting with several threads. Your function runs again when another thread changed the value in the meantime, so it must not have side effects and must not change the object that it receives. A dictionary that owns its values also takes over the value that you pass: it frees that value when it does not store it. You may also pass the object that is stored already. When another thread removes it in the meantime, `AddOrUpdate` raises `EKeyNotFound`.

Keep the function of `AddOrUpdate` short. When the value keeps changing, `AddOrUpdate` gives up after 1000 attempts and raises `EUpdateConflict`.

`TryExtract` and `ExtractAll` of a dictionary that owns its values wait until no function of `AddOrUpdate` or `RemoveAll` in another thread uses the values. See [Thread safety and limits](ThreadSafety.md).
