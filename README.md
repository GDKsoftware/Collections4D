# Collections4D

Thread-safe interfaced collections, a query record and a dependency container for Delphi. It uses only the RTL.

- Collections: list, sorted list, dictionary, sorted dictionary, set, multimap, queue and stack. They are used through interfaces and released by reference counting.
- Query: filtering, ordering and element selection on a copy of the items.
- Dependency container: transient, singleton and scoped services with constructor injection, validated when it is built.

Tested with Delphi 13 on Win32, Win64 and Linux64. Other Delphi versions have not been tested.

## Installation

Add the repository as a submodule and put its `src` folder on the search path of your project.

```bash
git submodule add https://github.com/GDKsoftware/Collections4D.git libs/Collections4D
```

| You use | Add to the uses clause |
|---|---|
| Collections | `Collections4D.Interfaces`, `Collections4D.Factory` |
| `TQuery.From`, `Range`, `Repeated`, `Zip`, `ToDictionary` | `Collections4D.Query.Factory` |
| Code that names `TQuery<T>` | `Collections4D.Query` |
| Dependency container | `Collections4D.Container` |
| Exception classes of the collections | `Collections4D.Exceptions` |
| Exception classes of the container | `Collections4D.Container.Exceptions` |

### Compiling the units

`packages\CompileD13.bat` builds the package `packages\D13\Collections4D.dproj` with Delphi 13 and leaves the compiled units, with the package files, in `Bin\<Platform>\<Debug|Release>`.

```bat
packages\CompileD13.bat [Win32|Win64|Linux64|All] [Debug|Release]
```

The default is `Win64 Release`, the arguments can be given in either order and `/?` shows the usage.

- A project can have `Bin\<Platform>\<Config>` on its search path instead of `src`.
- On Linux the `.o` files are needed next to the `.dcu` files.
- Linux64 needs the Linux SDK in Delphi.
- DCU files only work with the Delphi version that made them.

## Collections

`TCollections` creates every collection. The `NewObject...` and `NewSortedObject...` variants own their objects (in dictionaries and multimaps: the values) and free an object when it leaves the collection, except through `Extract` or `TryExtract`. `NewObjectList` and `NewSortedObjectList` can also be told not to own.

```delphi
program CollectionsExample;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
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

  const Ages = TCollections.NewSortedDictionary<string, Integer>;
  Ages.Add('Bob', 41);
  Ages.AddOrSet('Alice', 35);

  var Age: Integer;
  if Ages.TryGetValue('Alice', Age) then
  begin
    Writeln(Format('Alice is %d', [Age]));
  end;

  const Labels = TCollections.NewDictionary<Integer, string>;
  const ItemLabel = Labels.GetOrAdd(7,
    function(Number: Integer): string
    begin
      Result := Format('item %d', [Number]);
    end);
  Writeln(ItemLabel);

  // The list owns the builders and frees them.
  const Builders = TCollections.NewObjectList<TStringBuilder>;
  Builders.Add(TStringBuilder.Create('owned by the list'));
  Writeln(Builders[0].ToString);

  const Jobs = TCollections.NewQueue<string>;
  Jobs.Enqueue('first');
  Jobs.Enqueue('second');

  var Job: string;
  while Jobs.TryDequeue(Job) do
  begin
    Writeln(Job);
  end;
end.
```

`AsReadOnly`, on lists, dictionaries and sets, returns a view that follows the collection and cannot change it.

Every property and method, with an example:

- [`IList<T>`](docs/IList.md)
- [`ISortedList<T>`](docs/ISortedList.md)
- [`IDictionary<K, V>`](docs/IDictionary.md)
- [`IMultiMap<K, V>`](docs/IMultiMap.md)
- [`ISet<T>`](docs/ISet.md)
- [`IQueue<T>`](docs/IQueue.md)
- [`IStack<T>`](docs/IStack.md)

## Query

Every collection has `Query`, which returns a `TQuery<T>` over a copy of the items. Every step runs immediately and returns a new query. `TQuery.ToDictionary` raises `EDuplicateKey` for a duplicate key, and its dictionary does not own the items.

Every property and method, with an example: [`TQuery<T>`](docs/TQuery.md).

```delphi
program QueryExample;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  Collections4D.Interfaces,
  Collections4D.Factory,
  Collections4D.Query,
  Collections4D.Query.Factory;

begin
  const Numbers = TCollections.NewList<Integer>;
  Numbers.AddRange([5, 2, 8, 2, 9]);

  const AllNumbers: TQuery<Integer> = Numbers.Query;
  const EvenNumbers = AllNumbers.Where(
    function(Number: Integer): Boolean
    begin
      Result := not Odd(Number);
    end);
  const SortedEvenNumbers = EvenNumbers.Ordered;

  for var Number in SortedEvenNumbers do
  begin
    Writeln(Number);
  end;

  const OneToFive = TQuery.Range(1, 5);
  const Total = OneToFive.Aggregate(
    function(Sum: Integer; Number: Integer): Integer
    begin
      Result := Sum + Number;
    end);
  Writeln(Format('Total: %d', [Total]));

  const Words = TQuery.From<string>(['pear', 'apple', 'fig']);
  const FirstThree = TQuery.Range(1, 3);

  const NumberedWords = TQuery.Zip<Integer, string>(FirstThree, Words);
  for var Pair in NumberedWords do
  begin
    Writeln(Format('%d %s', [Pair.Key, Pair.Value]));
  end;

  const ByInitial = TQuery.ToDictionary<string, string>(Words,
    function(Word: string): string
    begin
      Result := Word.Substring(0, 1);
    end);
  Writeln(ByInitial['a']);
end.
```

## Dependency container

`Link` registers on a `TContainerBuilder` what delivers an interface: a class or a factory. Call `Build` once and resolve from the `TContainer`.

Every method, with an example: [Dependency container](docs/Container.md).

```delphi
program ContainerExample;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  Collections4D.Container;

type
  IMessageWriter = interface
    ['{8E0C1D53-6A2B-4F79-9D14-3B7A52C8E601}']
    procedure Write(const Text: string);
  end;

  IGreeter = interface
    ['{C4A7F2B9-1E58-4D36-A0C3-97B5D8E2F114}']
    procedure Greet(const Name: string);
  end;

  TConsoleWriter = class(TInterfacedObject, IMessageWriter)
  public
    procedure Write(const Text: string);
  end;

  TGreeter = class(TInterfacedObject, IGreeter)
  private
    FWriter: IMessageWriter;

  public
    constructor Create(const Writer: IMessageWriter);

    procedure Greet(const Name: string);
  end;

  TCustomGreeter = class(TInterfacedObject, IGreeter)
  private
    FWriter: IMessageWriter;
    FGreeting: string;

  public
    constructor Create(const Writer: IMessageWriter; const Greeting: string);

    procedure Greet(const Name: string);
  end;

{ TConsoleWriter }

procedure TConsoleWriter.Write(const Text: string);
begin
  Writeln(Text);
end;

{ TGreeter }

constructor TGreeter.Create(const Writer: IMessageWriter);
begin
  inherited Create;
  FWriter := Writer;
end;

procedure TGreeter.Greet(const Name: string);
begin
  const Text = Format('Hello %s', [Name]);
  FWriter.Write(Text);
end;

{ TCustomGreeter }

constructor TCustomGreeter.Create(const Writer: IMessageWriter; const Greeting: string);
begin
  inherited Create;
  FWriter   := Writer;
  FGreeting := Greeting;
end;

procedure TCustomGreeter.Greet(const Name: string);
begin
  const Text = Format('%s %s', [FGreeting, Name]);
  FWriter.Write(Text);
end;

begin
  var Builder := TContainerBuilder.New;
  Builder.Link<IMessageWriter, TConsoleWriter>.AsSingleton;
  Builder.Link<IGreeter, TGreeter>;

  // A string cannot be injected, so a factory creates this one, under a name.
  Builder.Link<IGreeter>(
    function(Resolver: TResolver): IGreeter
    begin
      const Writer = Resolver.Resolve<IMessageWriter>;
      Result := TCustomGreeter.Create(Writer, 'Good day');
    end,
    'formal');

  // A factory that needs no other services can leave out the resolver.
  Builder.Link<IGreeter>(
    function: IGreeter
    begin
      const Writer: IMessageWriter = TConsoleWriter.Create;
      Result := TCustomGreeter.Create(Writer, 'Hi');
    end,
    'casual').AsSingleton;

  const Container = Builder.Build;

  const Greeter = Container.Resolve<IGreeter>;
  Greeter.Greet('Alice');

  const FormalGreeter = Container.Resolve<IGreeter>('formal');
  FormalGreeter.Greet('Bob');

  const CasualGreeter = Container.Resolve<IGreeter>('casual');
  CasualGreeter.Greet('Carol');
end.
```

## Scope per web request

A scoped service has one instance in each scope. Create a scope for every request. A scope releases its services when its last copy is gone, here at the end of `Handle`. The example calls `Handle` directly; in a web application the request handler calls it.

```delphi
program ScopeExample;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  Collections4D.Container;

type
  IRequestContext = interface
    ['{5F9B3A17-C264-4E0D-8B71-D3A09C6E2F48}']
    function GetNumber: Integer;
  end;

  IAuditLog = interface
    ['{A1D64E2C-7B93-4C58-9F0A-62E8B4C17D35}']
    procedure Add(const Action: string);
  end;

  IOrderHandler = interface
    ['{E73C0B85-4D1F-4A92-B6E4-18F5A2D9C07B}']
    procedure PlaceOrder(const Product: string);
  end;

  TRequestContext = class(TInterfacedObject, IRequestContext)
  private
    class var FLastNumber: Integer;

  private
    FNumber: Integer;

  public
    constructor Create;
    destructor Destroy; override;

    function GetNumber: Integer;
  end;

  TAuditLog = class(TInterfacedObject, IAuditLog)
  private
    FContext: IRequestContext;

  public
    constructor Create(const Context: IRequestContext);

    procedure Add(const Action: string);
  end;

  TOrderHandler = class(TInterfacedObject, IOrderHandler)
  private
    FContext: IRequestContext;
    FAuditLog: IAuditLog;

  public
    constructor Create(const Context: IRequestContext; const AuditLog: IAuditLog);

    procedure PlaceOrder(const Product: string);
  end;

  TWebApplication = class
  public
    class procedure Handle(const Container: TContainer; const Product: string); static;
  end;

{ TRequestContext }

constructor TRequestContext.Create;
begin
  inherited Create;
  FNumber := AtomicIncrement(FLastNumber);
end;

destructor TRequestContext.Destroy;
begin
  Writeln(Format('Request %d released', [FNumber]));
  inherited Destroy;
end;

function TRequestContext.GetNumber: Integer;
begin
  Result := FNumber;
end;

{ TAuditLog }

constructor TAuditLog.Create(const Context: IRequestContext);
begin
  inherited Create;
  FContext := Context;
end;

procedure TAuditLog.Add(const Action: string);
begin
  const Number = FContext.GetNumber;
  Writeln(Format('Audit of request %d: %s', [Number, Action]));
end;

{ TOrderHandler }

constructor TOrderHandler.Create(const Context: IRequestContext; const AuditLog: IAuditLog);
begin
  inherited Create;
  FContext  := Context;
  FAuditLog := AuditLog;
end;

procedure TOrderHandler.PlaceOrder(const Product: string);
begin
  const Number = FContext.GetNumber;
  Writeln(Format('Request %d orders %s', [Number, Product]));
  FAuditLog.Add('order placed');
end;

{ TWebApplication }

class procedure TWebApplication.Handle(const Container: TContainer; const Product: string);
begin
  const Scope = Container.CreateScope;

  const Handler = Scope.Resolve<IOrderHandler>;
  Handler.PlaceOrder(Product);
end;

begin
  var Builder := TContainerBuilder.New;
  Builder.Link<IRequestContext, TRequestContext>.AsScoped;
  Builder.Link<IAuditLog, TAuditLog>;
  Builder.Link<IOrderHandler, TOrderHandler>;

  const Container = Builder.Build;

  TWebApplication.Handle(Container, 'apples');
  TWebApplication.Handle(Container, 'pears');
end.
```

## Container behavior

### Registration

- `Link` takes a class, a factory that receives a `TResolver` or a factory without parameters, each with an optional name.
- `AsSingleton`, `AsScoped` and `AsTransient` set the lifetime. A link without any of them is transient: it gives a new object each time.
- The last lifetime that is set wins. A container that was already built does not change; a later `Build` uses the new lifetime.
- `Link` checks the registration at once and raises `ERegistration` when it refuses it.
- A service is identified by its interface (GUID and type name) and an optional case-sensitive name. The interface needs a GUID.
- A class must list the interface itself or inherit it from an ancestor class. Listing only a descendant of the interface is not enough.
- Instantiations of a generic interface are separate services. A class that implements two instantiations of one generic interface is refused.
- Two different interfaces with the same GUID (a copied GUID) are refused.

### Construction

- The container looks at the public constructors of the class, or of the nearest ancestor that declares one. It chooses the one with the most parameters that are all registered; equal candidates are an error.
- Constructor parameters are interfaces and receive the unnamed registration. For other values or a named service, use a factory.
- A constructor with a parameter without type information cannot be read. It is only reported when it is named `Create` and the class declares no other constructor that can be read; otherwise it is ignored.
- Classes resolved by the container need public constructor RTTI, which Delphi generates by default.
- Resolved classes need reference counting, such as `TInterfacedObject`; an object without it is never freed.

### Validation

- `Build` checks class registrations for missing dependencies, unusable constructors, circular dependencies and scoped services in a singleton. It reports all these problems at once, one per line, in `EContainerBuild`. When two cycles share services, a build may show only one of them.
- `Build` does not look inside factories. Their problems raise `EResolve` when the service is resolved.

### Factories

- A `TResolver` is for use during the factory call. A stored one can report a false circular dependency and can keep the container alive.
- Use the resolver in a factory, not a captured container or scope.

### Lifetime

- Singletons and scoped services are released in reverse order of creation. A scope keeps its container alive.

## Thread safety

Every collection, the container and a scope can be shared between threads. The limits:

- Every `for..in` loop, `Query`, `ToArray`, `Keys` and `Values` copies the items. The collection may change while you use the copy.
- A copy of an owning collection refers to the same objects. An object that leaves the collection is freed, also while a loop or query still refers to it.
- Two calls are not one operation. For check-then-act use the combined methods, such as `TryAdd`, `AddOrSet`, `GetOrAdd`, `TryGetValue`, `TryDequeue`, `TryPop` and the result of `ISet<T>.Add`.
- The collection protects itself, not its elements.
- Comparers run inside the lock of the collection and must not use other shared collections.
- A `GetOrAdd` factory runs outside the lock and can run more than once for one key. The first stored value wins.
- Constructors and factories of singleton and scoped services run under a lock. They must not wait for another thread that resolves.

## Limits

- A dictionary, set or multimap does not keep insertion order.
- Inserting into a sorted dictionary or sorted list takes linear time.
- Do not change the sort order of an item while it is in a sorted list.
- An object may be in only one owning collection, and only once.
- The pairs of a dictionary or multimap, also in a query, compare values with the default comparer. For records with strings that compares memory, so equal contents can count as different. The same applies to `Remove` on a multimap.
- `Union` and `Intersect` on a query of a sorted dictionary take quadratic time.

## License

Collections4D is available under the [MIT License](LICENSE).
