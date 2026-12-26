# TQuery\<T\>

`TQuery<T>` helps you to filter, sort and search items without writing loops. Every collection has a `Query` function that returns one. A query works on a copy of the items, so it never changes the collection. Every step gives you a new query, so you can put steps after each other. With `TQuery`, without a type, you can also start from an array or a range of numbers.

## File reference

| File | Contents |
|---|---|
| [Collections4D.Query.pas](../src/Collections4D.Query.pas) | `TQuery<T>`, the query itself |
| [Collections4D.Query.Factory.pas](../src/Collections4D.Query.Factory.pas) | `TQuery`, which starts a query, converts items or makes a collection |
| [Collections4D.Enumerator.pas](../src/Collections4D.Enumerator.pas) | `TSnapshotEnumerator<T>`, for `for..in` |
| [Collections4D.Exceptions.pas](../src/Collections4D.Exceptions.pas) | The exceptions |

## Example

```delphi
program FilterExample;

{$APPTYPE CONSOLE}

uses
  Collections4D.Query.Factory;

begin
  const Numbers = TQuery.From<Integer>([5, 2, 8, 2, 9]);

  const LargeNumbers = Numbers.Where(
    function(Number: Integer): Boolean
    begin
      Result := (Number > 4);
    end);

  for var Number in LargeNumbers.Ordered do
  begin
    Writeln(Number);
  end;
end.
```

This writes `5`, `8` and `9`.

In the examples below, `Numbers` is this query and `Others` is another query of numbers. `IsEven` is a function that you write yourself: `function IsEven(Number: Integer): Boolean`. You can also use an anonymous function, as above.

## Properties

| Name | Purpose | Example |
|---|---|---|
| `Count` | The number of items. | `Writeln(Numbers.Count);` |
| `IsEmpty` | True when the query has no items. | `if Numbers.IsEmpty then Exit;` |

## Filter and sort

| Name | Purpose | Example |
|---|---|---|
| `Where` | Keeps only the items for which your function returns True. | `const EvenNumbers = Numbers.Where(IsEven);` |
| `Ordered` | Sorts the items, in the default order, with a comparer or with your own function. Equal items keep their order. | `const Sorted = Numbers.Ordered;` |
| `Take` | Keeps only the first items. | `const FirstTwo = Numbers.Take(2);` |
| `Skip` | Leaves out the first items. | `const Rest = Numbers.Skip(2);` |
| `TakeLast` | Keeps only the last items. | `const LastTwo = Numbers.TakeLast(2);` |
| `SkipLast` | Leaves out the last items. | `const Start = Numbers.SkipLast(2);` |

## Combine

| Name | Purpose | Example |
|---|---|---|
| `Concat` | Puts the items of another query after these items. | `const Everything = Numbers.Concat(Others);` |
| `Union` | All items of both queries, each value once. | `const Different = Numbers.Union(Others);` |
| `Intersect` | Only the values that are in both queries, each value once. | `const Shared = Numbers.Intersect(Others);` |
| `DefaultIfEmpty` | Returns one item, your default value, when the query is empty. | `const NeverEmpty = Numbers.DefaultIfEmpty(0);` |

## Get one item

| Name | Purpose | Example |
|---|---|---|
| `First` | The first item. Raises `EEmptyCollection` when the query is empty. | `const Number = Numbers.First;` |
| `FirstOrDefault` | The first item, or your default value when there is none. | `const Number = Numbers.FirstOrDefault(0);` |
| `TryGetFirst` | Gives you the first item. Returns False when there is none. | `var Number: Integer; if Numbers.TryGetFirst(Number) then Writeln(Number);` |
| `Last` | The last item. Raises `EEmptyCollection` when the query is empty. | `const Number = Numbers.Last;` |
| `LastOrDefault` | The last item, or your default value when there is none. | `const Number = Numbers.LastOrDefault(0);` |
| `TryGetLast` | Gives you the last item. Returns False when there is none. | `var Number: Integer; if Numbers.TryGetLast(Number) then Writeln(Number);` |
| `Single` | The only item. Raises `EEmptyCollection` when the query is empty. | `const Number = Numbers.Take(1).Single;` |
| `SingleOrDefault` | The only item, or your default value when there is none. | `const Number = Numbers.Take(1).SingleOrDefault(0);` |
| `TryGetSingle` | Gives you the only item. Returns False when there is none. | `var Number: Integer; if Numbers.Take(1).TryGetSingle(Number) then Writeln(Number);` |
| `ElementAt` | The item at a position. The first position is 0. Raises `EIndexOutOfRange` when the position does not exist. | `const Number = Numbers.ElementAt(2);` |
| `ElementAtOrDefault` | The item at a position, or your default value. | `const Number = Numbers.ElementAtOrDefault(10, 0);` |
| `TryGetElementAt` | Gives you the item at a position. Returns False when the position does not exist. | `var Number: Integer; if Numbers.TryGetElementAt(2, Number) then Writeln(Number);` |

The functions for the first, last and single item can also search. You then give your own function first, for example `Numbers.First(IsEven)` or `Numbers.FirstOrDefault(IsEven, 0)`. `First`, `Last` and `Single` raise `ENoMatch` when no item matches.

`Single`, `SingleOrDefault` and `TryGetSingle` raise `EMultipleMatches` when there is more than one item, or more than one match.

## Check

| Name | Purpose | Example |
|---|---|---|
| `Any` | True when the query has items, or when at least one item matches your function. | `const HasEven = Numbers.Any(IsEven);` |
| `All` | True when all items match your function. Also True for an empty query. | `const AllEven = Numbers.All(IsEven);` |
| `Contains` | True when the value is in the query. | `const HasEight = Numbers.Contains(8);` |

## Use the items

| Name | Purpose | Example |
|---|---|---|
| `Aggregate` | Combines all items into one value. Raises `EEmptyCollection` when the query is empty. | `const Total = Numbers.Aggregate(function(Sum: Integer; Number: Integer): Integer begin Result := Sum + Number; end);` |
| `ForEach` | Calls your procedure for every item. | `Numbers.ForEach(procedure(Number: Integer) begin Writeln(Number); end);` |
| `ToArray` | Returns the items as an array. | `const Copied = Numbers.ToArray;` |
| `for..in` | Goes through the items. | `for var Number in Numbers do Writeln(Number);` |

## Start a query with TQuery

`TQuery` is in the unit `Collections4D.Query.Factory`.

| Name | Purpose | Example |
|---|---|---|
| `From` | Starts a query on a copy of an array. | `const Words = TQuery.From<string>(['pear', 'fig']);` |
| `Range` | A row of numbers: the first number and how many you want. | `const OneToFive = TQuery.Range(1, 5);` |
| `Repeated` | The same value several times. | `const Zeros = TQuery.Repeated<Integer>(0, 3);` |
| `Zip` | Makes pairs from two queries. It stops at the end of the shortest one. | `const Pairs = TQuery.Zip<Integer, Integer>(Numbers, Others);` |
| `Select` | Makes a new query with the result of your function for each item. The items may get another type. | `const Texts = TQuery.Select<Integer, string>(Numbers, function(Number: Integer): string begin Result := IntToStr(Number); end);` |
| `ToList` | Makes a list from a query. | `const List = TQuery.ToList<Integer>(Numbers);` |
| `ToSet` | Makes a set from a query, so every value occurs once. You can add your own comparer. | `const UniqueNumbers = TQuery.ToSet<Integer>(Numbers);` |
| `ToMultiMap` | Groups the items. Your function returns the key of each item. | `const ByParity = TQuery.ToMultiMap<Boolean, Integer>(Numbers, function(Number: Integer): Boolean begin Result := Odd(Number); end);` |
| `ToDictionary` | Makes a dictionary from a query. Your function returns the key of each item. Raises `EDuplicateKey` when a key occurs twice. | `const ByText = TQuery.ToDictionary<string, Integer>(Others, function(Number: Integer): string begin Result := IntToStr(Number); end);` |

A query of objects does not own them, and neither do the collections that you make from it. When the collection frees an object, the query still refers to it.
