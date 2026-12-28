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

## Rules

### Registration

- `Link` takes a class, a factory that receives a `TResolver` or a factory without parameters, each with an optional name.
- `AsSingleton`, `AsScoped` and `AsTransient` set the lifetime. A link without any of them is transient: it gives a new object each time.
- The last lifetime that is set wins. A container that was already built does not change; a later `Build` uses the new lifetime.
- `Link` checks the registration at once and raises `ERegistration` when it refuses it.
- A service is identified by its interface (GUID, unit and type name) and an optional case-sensitive name. The interface needs a GUID.
- A class must list the interface itself or inherit it from an ancestor class. Listing only a descendant of the interface is not enough.
- Instantiations of a generic interface are separate services. A class that implements two instantiations of one generic interface is refused.
- Two different interfaces with the same GUID (a copied GUID) are refused, also when they have the same name in two units. A class that implements both is refused too.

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
- Use the resolver in a factory, not a captured container or scope. A captured one does not know which services are being created. For a singleton or scoped service that needs itself this way, `Resolve` raises `EResolve`; for a transient service the calls never end and the program runs out of stack.

### Lifetime

- Singletons and scoped services are released in reverse order of creation. A scope keeps its container alive.
- A container creates its singletons one at a time, and a scope does the same for its scoped services. A slow constructor makes other threads wait when they need a new one, but not when they need one that exists. Do you want no waiting later? Resolve slow singletons when the program starts.

### Messages

- The messages of `EResolve` and `EContainerBuild` name your interfaces, classes and links. Write them to a log, but do not show them to a user of a server.
- When a name contains line breaks or other control characters, the message of `EResolve` shows a `?` for each of them.
