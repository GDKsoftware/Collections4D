# Container

The container creates objects for you and gives them the other objects that they need. You first tell a builder which class belongs to which interface. `Build` checks this and makes the container. After that you ask the container for an interface, and it fills in the parameters of the constructor. You also choose how long an object lives: new every time, one for the whole container, or one for each scope.

## Example

```delphi
program ContainerExample;

{$APPTYPE CONSOLE}

uses
  Collections4D.Container;

type
  IWriter = interface
    ['{2B7D91E4-58C3-4A06-9F1D-6E30B4A8C752}']
    procedure Write(const Text: string);
  end;

  IGreeter = interface
    ['{94E6A0F3-1C7B-4D52-8A39-D5F2071B6EC8}']
    procedure Greet(const Name: string);
  end;

  TConsoleWriter = class(TInterfacedObject, IWriter)
  public
    procedure Write(const Text: string);
  end;

  TGreeter = class(TInterfacedObject, IGreeter)
  private
    FWriter: IWriter;

  public
    constructor Create(const Writer: IWriter);

    procedure Greet(const Name: string);
  end;

{ TConsoleWriter }

procedure TConsoleWriter.Write(const Text: string);
begin
  Writeln(Text);
end;

{ TGreeter }

constructor TGreeter.Create(const Writer: IWriter);
begin
  inherited Create;
  FWriter := Writer;
end;

procedure TGreeter.Greet(const Name: string);
begin
  FWriter.Write('Hello ' + Name);
end;

begin
  var Builder := TContainerBuilder.New;
  Builder.Link<IWriter, TConsoleWriter>.AsSingleton;
  Builder.Link<IGreeter, TGreeter>;

  const Container = Builder.Build;
  const Greeter = Container.Resolve<IGreeter>;
  Greeter.Greet('Alice');
end.
```

This writes `Hello Alice`. The container created the `TConsoleWriter` and gave it to the constructor of `TGreeter`.

## TContainerBuilder

| Name | Purpose | Example |
|---|---|---|
| `New` | Creates a builder. Always start with this. | `var NewBuilder := TContainerBuilder.New;` |
| `Link<I, C>` | Links an interface to a class. The container creates the object. | `Builder.Link<IGreeter, TGreeter>;` |
| `Link<I>(Factory)` | Links an interface to your own function, which creates the object. The function can have a `TResolver` parameter to get other services. | `Builder.Link<IWriter>(function: IWriter begin Result := TConsoleWriter.Create; end);` |
| `Link(Name)` | Every form of `Link` can also have a name. This way you can link one interface more than once. | `Builder.Link<IGreeter, TGreeter>('formal');` |
| `Build` | Checks all links and makes the container. Raises `EContainerBuild` with a list of all problems. | `const NewContainer = Builder.Build;` |
| `Registry` | Property: the links without generics, for tools that want to inspect them. | `const Links = Builder.Registry.GetRegistrations;` |

## Lifetime

`Link` returns a `TServiceLink`. With it you choose how long an object lives. Without a choice you get a new object every time.

| Name | Purpose | Example |
|---|---|---|
| `AsSingleton` | One object for the whole container. | `Builder.Link<IWriter, TConsoleWriter>.AsSingleton;` |
| `AsScoped` | One object for each scope, for example for each web request. | `Builder.Link<IWriter, TConsoleWriter>.AsScoped;` |
| `AsTransient` | A new object every time. This is the default. | `Builder.Link<IWriter, TConsoleWriter>.AsTransient;` |

## TContainer

| Name | Purpose | Example |
|---|---|---|
| `Resolve` | Returns the object for an interface, with or without a name. Raises `EResolve` when that is not possible. | `const Greeter = Container.Resolve<IGreeter>;` |
| `TryResolve` | Gives you the object. Returns False when the interface is not linked. | `var Greeter: IGreeter; if Container.TryResolve<IGreeter>(Greeter) then Greeter.Greet('Bob');` |
| `CreateScope` | Starts a scope. The scope ends when its variable goes away. | `const NewScope = Container.CreateScope;` |
| `Model` | Property: the checked links and constructors, for tools that want to inspect them. | `const Links = Container.Model.GetRegistrations;` |

## TContainerScope

| Name | Purpose | Example |
|---|---|---|
| `Resolve` | Returns the object for an interface. Inside one scope you always get the same `AsScoped` object. | `const Greeter = Scope.Resolve<IGreeter>;` |
| `TryResolve` | Gives you the object. Returns False when the interface is not linked. | `var Greeter: IGreeter; if Scope.TryResolve<IGreeter>(Greeter) then Greeter.Greet('Bob');` |

## TResolver

| Name | Purpose | Example |
|---|---|---|
| `Resolve` | Returns another service inside your own function. | `Builder.Link<IGreeter>(function(Resolver: TResolver): IGreeter begin Result := TGreeter.Create(Resolver.Resolve<IWriter>); end);` |
| `TryResolve` | Gives you another service inside your own function. Returns False when the interface is not linked. | `var Writer: IWriter; if Resolver.TryResolve<IWriter>(Writer) then Result := TGreeter.Create(Writer);` |

Use a `TResolver` only inside the function that receives it, and do not store it.

The [README](../README.md#container-behavior) has an example with a scope for each web request, and all rules of the container.
