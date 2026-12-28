# Collections4D

<img src="logo.png" align="right" width="128" alt="Collections4D logo"/>

Collections4D is a small library for Delphi with three parts: collections, queries and a dependency container. You use everything through interfaces and records, so you do not have to free the collections yourself. All collections and the container can be shared between threads. The library uses only the units that come with Delphi.

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Delphi 13](https://img.shields.io/badge/Delphi-13-e62329.svg)](https://www.embarcadero.com/products/delphi)
![Platforms: Win32, Win64 and Linux64](https://img.shields.io/badge/Platforms-Win32%20%7C%20Win64%20%7C%20Linux64-1f6feb.svg)

## Why Collections4D

Many Delphi programs need the same few things: a list that frees itself, a dictionary that several threads can use, and a way to connect classes without tying them together. Collections4D gives you these things and nothing more. It is small enough to read, it has no other dependencies, and every function has an example in the documentation.

Collections4D is tested with Delphi 13 on Win32, Win64 and Linux64. Other Delphi versions have not been tested.

## Examples

A list and a query:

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

The dependency container, where the constructor of `TOrderHandler` asks for an `ILogger`:

```delphi
var Builder := TContainerBuilder.New;
Builder.Link<ILogger, TFileLogger>.AsSingleton;
Builder.Link<IOrderHandler, TOrderHandler>;

const Container = Builder.Build;
const Handler = Container.Resolve<IOrderHandler>;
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

### Templates

| Page | What it is for |
|---|---|
| [`TCollectionView<T>`](docs/TCollectionView.md) | Show a collection in a WebStencils template with `@ForEach` |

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

## Building and testing

- `build.ps1` builds and runs the tests on Win32, Win64 and Linux64.
- `packages\CompileD13.bat` makes the DCU files; see [Compiling the units](docs/Compiling.md).

Do you want to help? Read [CONTRIBUTING.md](CONTRIBUTING.md). Please report security problems as described in [SECURITY.md](SECURITY.md).

## License

Collections4D is released under the [MIT License](LICENSE).

Copyright (c) 2026 GDK Software

## Commercial support

Collections4D is MIT licensed, so it is free to use. For companies we offer a support and maintenance contract, including sponsored development of the features you need. Get in touch at [gdksoftware.com/contact-us](https://gdksoftware.com/contact-us), or open an issue.

## About GDK Software

Collections4D is developed by [GDK Software](https://gdksoftware.com), a software company building Delphi developer tools, MCP integrations, and enterprise Delphi applications.
