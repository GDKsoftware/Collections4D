# Collections4D

Collections4D is a small library for Delphi with three parts: collections, queries and a dependency container. You use everything through interfaces and records, so you do not have to free the collections yourself. All collections and the container can be shared between threads. The library uses only the units that come with Delphi.

Tested with Delphi 13 on Win32, Win64 and Linux64. Other Delphi versions have not been tested.

## Example

```delphi
program Example;

{$APPTYPE CONSOLE}

uses
  Collections4D.Interfaces,
  Collections4D.Factory;

begin
  const Names = TCollections.NewList<string>;
  Names.AddRange(['Carol', 'Alice', 'Bob']);

  for var Name in Names.Query.Ordered do
  begin
    Writeln(Name);
  end;
end.
```

## Documentation

Every page has a short explanation, links to the source files, an example and a table with all functions.

### Collections

`TCollections` creates every collection.

| Page | What it is for |
|---|---|
| [`IList<T>`](docs/IList.md) | Items in the order in which you add them |
| [`ISortedList<T>`](docs/ISortedList.md) | Items that are always sorted |
| [`IDictionary<K, V>`](docs/IDictionary.md) | One value for each key, also sorted by key |
| [`IMultiMap<K, V>`](docs/IMultiMap.md) | Several values for each key |
| [`ISet<T>`](docs/ISet.md) | Every value only once |
| [`IQueue<T>`](docs/IQueue.md) | First in, first out |
| [`IStack<T>`](docs/IStack.md) | Last in, first out |

### Query and dependency container

| Page | What it is for |
|---|---|
| [`TQuery<T>`](docs/TQuery.md) | Filter, sort and search the items of a collection or an array |
| [Dependency container](docs/Container.md) | Creates objects together with the objects that they need |

### More

| Page | What it is for |
|---|---|
| [Thread safety and limits](docs/ThreadSafety.md) | What you can expect from the collections, and what not |
| [Compiling the units](docs/Compiling.md) | Make the DCU files for Win32, Win64 and Linux64 |

## Installation

Add the repository as a submodule and put its `src` folder on the search path of your project.

```bash
git submodule add https://github.com/GDKsoftware/Collections4D.git libs/Collections4D
```

## License

Collections4D is available under the [MIT License](LICENSE).
