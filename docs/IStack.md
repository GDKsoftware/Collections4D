# IStack\<T\>

`IStack<T>` works like a pile of plates: the item that you add last leaves first. You put items on the top and take them from the top. This is useful for things like undo steps. Several threads can use the same stack at the same time. A stack made with `NewObjectStack` owns the objects inside: it frees them when you call `Clear` or when the stack itself goes away. An object that you take out is yours to free.

## File reference

| File | Contents |
|---|---|
| [Collections4D.Interfaces.pas](../src/Collections4D.Interfaces.pas) | The interface `IStack<T>` |
| [Collections4D.Factory.pas](../src/Collections4D.Factory.pas) | `TCollections`, which creates the stack |
| [Collections4D.Stack.pas](../src/Collections4D.Stack.pas) | `TInterfacedStack<T>`, the class behind the interface |
| [Collections4D.Collection.Base.pas](../src/Collections4D.Collection.Base.pas) | `TBaseCollection<T>`, the base class of all collections |
| [Collections4D.Query.pas](../src/Collections4D.Query.pas) | `TQuery<T>`, which `Query` returns |
| [Collections4D.Exceptions.pas](../src/Collections4D.Exceptions.pas) | The exceptions |

## Example

```delphi
program StackExample;

{$APPTYPE CONSOLE}

uses
  Collections4D.Interfaces,
  Collections4D.Factory;

begin
  const Steps = TCollections.NewStack<string>;
  Steps.Push('type');
  Steps.Push('delete');

  var Step: string;
  while Steps.TryPop(Step) do
  begin
    Writeln('Undo ', Step);
  end;
end.
```

This writes `Undo delete` and `Undo type`.

## Properties

| Name | Purpose | Example |
|---|---|---|
| `Count` | The number of items. | `Writeln(Steps.Count);` |
| `IsEmpty` | True when the stack has no items. | `if Steps.IsEmpty then Exit;` |

## Methods

| Name | Purpose | Example |
|---|---|---|
| `Push` | Puts an item on the top. | `Steps.Push('paste');` |
| `Pop` | Removes the top item and returns it. Raises `EEmptyCollection` when the stack is empty. | `const Step = Steps.Pop;` |
| `TryPop` | Removes the top item and gives it to you. Returns False when the stack is empty. | `var Step: string; if Steps.TryPop(Step) then Writeln(Step);` |
| `Peek` | Returns the top item but does not remove it. Raises `EEmptyCollection` when the stack is empty. | `const LastStep = Steps.Peek;` |
| `TryPeek` | Gives you the top item but does not remove it. Returns False when the stack is empty. | `var Step: string; if Steps.TryPeek(Step) then Writeln(Step);` |
| `ExtractAll` | Removes all items in one step and returns them, in the order in which they would leave. | `const Taken = Steps.ExtractAll;` |
| `Clear` | Removes all items. | `Steps.Clear;` |
| `Contains` | True when the value is in the stack. | `const HasType = Steps.Contains('type');` |
| `Query` | Starts a query on a copy of the items. The first item is the top. | `const LastTwo = Steps.Query.Take(2).ToArray;` |
| `ToArray` | Returns a copy of the items as an array, starting at the top. | `const Copied = Steps.ToArray;` |
| `for..in` | Goes through a copy of the items, so you can change the stack inside the loop. | `for var Step in Steps do Writeln(Step);` |

Use `TryPop` when several threads take items. Another thread can take the last item between a check of `IsEmpty` and a call to `Pop`.

To show the items in a WebStencils template, use a [`TCollectionView<T>`](TCollectionView.md).
