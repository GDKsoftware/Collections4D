# IQueue\<T\>

`IQueue<T>` works like a line of people in a shop: the item that you add first also leaves first. You add items at the back and take them from the front. Several threads can use the same queue at the same time, so one thread can add work while another thread does it. A queue made with `NewObjectQueue` owns the objects inside: it frees them when you call `Clear` or when the queue itself goes away. An object that you take out is yours to free.

## File reference

| File | Contents |
|---|---|
| [Collections4D.Interfaces.pas](../src/Collections4D.Interfaces.pas) | The interface `IQueue<T>` |
| [Collections4D.Factory.pas](../src/Collections4D.Factory.pas) | `TCollections`, which creates the queue |
| [Collections4D.Queue.pas](../src/Collections4D.Queue.pas) | `TInterfacedQueue<T>`, the class behind the interface |
| [Collections4D.Collection.Base.pas](../src/Collections4D.Collection.Base.pas) | `TBaseCollection<T>`, the base class of all collections |
| [Collections4D.Query.pas](../src/Collections4D.Query.pas) | `TQuery<T>`, which `Query` returns |
| [Collections4D.Exceptions.pas](../src/Collections4D.Exceptions.pas) | The exceptions |

## Example

```delphi
program QueueExample;

{$APPTYPE CONSOLE}

uses
  Collections4D.Interfaces,
  Collections4D.Factory;

begin
  const Jobs = TCollections.NewQueue<string>;
  Jobs.Enqueue('print');
  Jobs.Enqueue('send');

  var Job: string;
  while Jobs.TryDequeue(Job) do
  begin
    Writeln(Job);
  end;
end.
```

This writes `print` and `send`.

## Properties

| Name | Purpose | Example |
|---|---|---|
| `Count` | The number of items. | `Writeln(Jobs.Count);` |
| `IsEmpty` | True when the queue has no items. | `if Jobs.IsEmpty then Exit;` |

## Methods

| Name | Purpose | Example |
|---|---|---|
| `Enqueue` | Adds an item at the back. | `Jobs.Enqueue('save');` |
| `Dequeue` | Removes the first item and returns it. Raises `EEmptyCollection` when the queue is empty. | `const Job = Jobs.Dequeue;` |
| `TryDequeue` | Removes the first item and gives it to you. Returns False when the queue is empty. | `var Job: string; if Jobs.TryDequeue(Job) then Writeln(Job);` |
| `Peek` | Returns the first item but does not remove it. Raises `EEmptyCollection` when the queue is empty. | `const NextJob = Jobs.Peek;` |
| `TryPeek` | Gives you the first item but does not remove it. Returns False when the queue is empty. | `var Job: string; if Jobs.TryPeek(Job) then Writeln(Job);` |
| `ExtractAll` | Removes all items in one step and returns them, in the order in which they would leave. | `const Taken = Jobs.ExtractAll;` |
| `Clear` | Removes all items. | `Jobs.Clear;` |
| `Contains` | True when the value is in the queue. | `const HasPrint = Jobs.Contains('print');` |
| `Query` | Starts a query on a copy of the items. The first item is the one that leaves first. | `const FirstTwo = Jobs.Query.Take(2).ToArray;` |
| `ToArray` | Returns a copy of the items as an array, in the same order. | `const Copied = Jobs.ToArray;` |
| `for..in` | Goes through a copy of the items, so you can change the queue inside the loop. | `for var Job in Jobs do Writeln(Job);` |

Use `TryDequeue` when several threads take items. Another thread can take the last item between a check of `IsEmpty` and a call to `Dequeue`.

To show the items in a WebStencils template, use a [`TCollectionView<T>`](TCollectionView.md).
