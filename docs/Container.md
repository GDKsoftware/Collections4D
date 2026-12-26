# Dependency container

Most objects need other objects to do their work; these are their dependencies. A class does not create its dependencies itself, but asks for them as interfaces in its constructor. This makes it easy to use another class later, for example in a test. A dependency container does the rest: you tell it once which class belongs to which interface, and it creates every object with the dependencies that it needs. It also decides how long an object lives: one for the whole program, one for each scope, or a new one every time.

## File reference

| File | Contents |
|---|---|
| [Collections4D.Container.pas](../src/Collections4D.Container.pas) | `TContainerBuilder`, `TServiceLink`, `TContainer`, `TContainerScope` and `TResolver`: what you use in your code |
| [Collections4D.Container.Interfaces.pas](../src/Collections4D.Container.Interfaces.pas) | The interfaces behind these records, and `TLifetime` |
| [Collections4D.Container.Registration.pas](../src/Collections4D.Container.Registration.pas) | The classes that store the links |
| [Collections4D.Container.Validation.pas](../src/Collections4D.Container.Validation.pas) | The checks of `Build`, and the choice of the constructor |
| [Collections4D.Container.Resolution.pas](../src/Collections4D.Container.Resolution.pas) | The classes that create the objects and keep them for a container or scope |
| [Collections4D.Container.Identity.pas](../src/Collections4D.Container.Identity.pas) | How the container recognizes an interface |
| [Collections4D.Container.Exceptions.pas](../src/Collections4D.Container.Exceptions.pas) | The exceptions |

## Example

A web application handles orders. The order handler needs a database connection, and the connection needs the settings. Only the constructors are shown here.

```delphi
type
  TSettings = class(TInterfacedObject, ISettings);

  TConnection = class(TInterfacedObject, IConnection)
    constructor Create(const Settings: ISettings);
  end;

  TOrderHandler = class(TInterfacedObject, IOrderHandler)
    constructor Create(const Connection: IConnection);
  end;
```

At the start of the program you link the interfaces to the classes:

```delphi
var Builder := TContainerBuilder.New;
Builder.Link<ISettings, TSettings>.AsSingleton;    // one for the whole program
Builder.Link<IConnection, TConnection>.AsScoped;   // one for each web request
Builder.Link<IOrderHandler, TOrderHandler>;        // a new one every time

const Container = Builder.Build;
```

For each web request you start a scope and ask for the order handler:

```delphi
const Scope = Container.CreateScope;

const Handler = Scope.Resolve<IOrderHandler>;
Handler.PlaceOrder('apples');
```

- The container creates the settings, then the connection, and then the order handler.
- Everything in this request that needs an `IConnection` gets the same connection. When the scope ends, the container releases it.
- The next request gets a new connection, but the same settings.

The interfaces need a GUID. The container is in the unit `Collections4D.Container`.

## TContainerBuilder

| Name | Purpose | Example |
|---|---|---|
| `New` | Creates a builder. Always start with this. | `var NewBuilder := TContainerBuilder.New;` |
| `Link<I, C>` | Links an interface to a class. The container creates the object. | `Builder.Link<IOrderHandler, TOrderHandler>;` |
| `Link<I>(Factory)` | Links an interface to your own function, which creates the object. The function can have a `TResolver` parameter to get other services. | `Builder.Link<ISettings>(function: ISettings begin Result := TSettings.Create; end);` |
| `Link(Name)` | Every form of `Link` can also have a name. This way you can link one interface more than once. | `Builder.Link<IOrderHandler, TOrderHandler>('express');` |
| `Build` | Checks all links and makes the container. Raises `EContainerBuild` with a list of all problems. | `const NewContainer = Builder.Build;` |
| `Registry` | Property: the links without generics, for tools that want to inspect them. | `const Links = Builder.Registry.GetRegistrations;` |

## Lifetime

`Link` returns a `TServiceLink`. With it you choose how long an object lives. Without a choice you get a new object every time.

| Name | Purpose | Example |
|---|---|---|
| `AsSingleton` | One object for the whole container. | `Builder.Link<ISettings, TSettings>.AsSingleton;` |
| `AsScoped` | One object for each scope, for example for each web request. | `Builder.Link<IConnection, TConnection>.AsScoped;` |
| `AsTransient` | A new object every time. This is the default. | `Builder.Link<IOrderHandler, TOrderHandler>.AsTransient;` |

## TContainer

| Name | Purpose | Example |
|---|---|---|
| `Resolve` | Returns the object for an interface, with or without a name. Raises `EResolve` when that is not possible, for example for an `AsScoped` object, which needs a scope. | `const Settings = Container.Resolve<ISettings>;` |
| `TryResolve` | Gives you the object. Returns False when the interface is not linked. | `var Settings: ISettings; if Container.TryResolve<ISettings>(Settings) then Writeln('Found');` |
| `CreateScope` | Starts a scope. The scope ends when its variable goes away. | `const NewScope = Container.CreateScope;` |
| `Model` | Property: the checked links and constructors, for tools that want to inspect them. | `const Links = Container.Model.GetRegistrations;` |

## TContainerScope

| Name | Purpose | Example |
|---|---|---|
| `Resolve` | Returns the object for an interface. Inside one scope you always get the same `AsScoped` object. | `const Handler = Scope.Resolve<IOrderHandler>;` |
| `TryResolve` | Gives you the object. Returns False when the interface is not linked. | `var Handler: IOrderHandler; if Scope.TryResolve<IOrderHandler>(Handler) then Handler.PlaceOrder('pears');` |

## TResolver

| Name | Purpose | Example |
|---|---|---|
| `Resolve` | Returns another service inside your own function. | `Builder.Link<IConnection>(function(Resolver: TResolver): IConnection begin Result := TConnection.Create(Resolver.Resolve<ISettings>); end);` |
| `TryResolve` | Gives you another service inside your own function. Returns False when the interface is not linked. | `var Settings: ISettings; if Resolver.TryResolve<ISettings>(Settings) then Result := TConnection.Create(Settings);` |

Use a `TResolver` only inside the function that receives it, and do not store it.

The [README](../README.md#container-behavior) has an example with a scope for each web request, and all rules of the container.
