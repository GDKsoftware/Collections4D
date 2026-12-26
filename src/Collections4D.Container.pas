unit Collections4D.Container;

interface

uses
  System.SysUtils,
  System.TypInfo,
  Collections4D.Container.Interfaces;

type
  // Turns what the interfaces deliver into the requested interface type.
  TServiceReference = class
  public
    class function Cast<I: IInterface>(const Instance: IInterface): I; static;
  end;

  // What a factory receives to get its own dependencies; they belong to the same scope as the service
  // that it creates, and a singleton has none. A resolver keeps its container and scope alive: a factory
  // of a singleton or scoped service that stores the resolver in that service makes a reference cycle,
  // so that neither is ever released.
  TResolver = record
  private
    FResolver: IResolver;

    function RequireResolver: IResolver;

  public
    constructor Create(const Resolver: IResolver);

    function Resolve<I: IInterface>(const Name: string = ''): I;
    // False only when the service is not registered.
    function TryResolve<I: IInterface>(out Service: I; const Name: string = ''): Boolean;
  end;

  // Gives the scoped services one instance each, until the last copy of the scope is gone. Then it
  // releases them in reverse order of creation. A scope keeps its container alive.
  TContainerScope = record
  private
    FScope: IContainerScope;

    function RequireScope: IContainerScope;

  public
    function Resolve<I: IInterface>(const Name: string = ''): I;
    // False only when the service is not registered.
    function TryResolve<I: IInterface>(out Service: I; const Name: string = ''): Boolean;
  end;

  // The services of a container, as they were registered when it was built; copies share them.
  // It releases its singletons in reverse order of creation, after its last copy and scope are gone.
  TContainer = record
  private
    FContainer: IContainer;

    function RequireContainer: IContainer;
    function GetModel: IContainerModel;

  public
    function Resolve<I: IInterface>(const Name: string = ''): I;
    // False only when the service is not registered.
    function TryResolve<I: IInterface>(out Service: I; const Name: string = ''): Boolean;
    function CreateScope: TContainerScope;

    // nil when the container was not obtained through TContainerBuilder.Build.
    property Model: IContainerModel read GetModel;
  end;

  // Sets the lifetime of the service that Link registered; without a call it is transient. The last
  // call wins. A container that was built before the call does not change.
  TServiceLink = record
  private
    FLink: IServiceLink;

    procedure SetLifetime(const Lifetime: TLifetime);
    function RequireLink: IServiceLink;

  public
    procedure AsSingleton;
    procedure AsScoped;
    procedure AsTransient;
  end;

  // Registers the services of a container. Obtain it with New; copies share the same registrations.
  // A class must list the interface itself or inherit it from an ancestor class.
  TContainerBuilder = record
  private
    FRegistry: IContainerBuilder;

    function LinkServiceFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Name: string): TServiceLink;
    function AdaptFactory<I: IInterface>(const Factory: TFunc<TResolver, I>): TServiceFactory; overload;
    function AdaptFactory<I: IInterface>(const Factory: TFunc<I>): TServiceFactory; overload;
    function RequireRegistry(const InterfaceType: PTypeInfo): IContainerBuilder;

  public
    class function New: TContainerBuilder; static;

    function Link<I: IInterface; C: class>(const Name: string = ''): TServiceLink; overload;
    function Link<I: IInterface>(const Factory: TFunc<TResolver, I>; const Name: string = ''): TServiceLink; overload;
    function Link<I: IInterface>(const Factory: TFunc<I>; const Name: string = ''): TServiceLink; overload;

    // Validates the registrations made so far; raises EContainerBuild with one line for every problem.
    function Build: TContainer;

    // The registrations without generics; nil when the builder was not obtained through New.
    property Registry: IContainerBuilder read FRegistry;
  end;

implementation

uses
  Collections4D.Container.Exceptions,
  Collections4D.Container.Registration,
  Collections4D.Container.Validation,
  Collections4D.Container.Resolution;

{ TServiceReference }

class function TServiceReference.Cast<I>(const Instance: IInterface): I;
begin
  const TypeData = GetTypeData(TypeInfo(I));
  Supports(Instance, TypeData.Guid, Result);
end;

{ TResolver }

constructor TResolver.Create(const Resolver: IResolver);
begin
  FResolver := Resolver;
end;

function TResolver.Resolve<I>(const Name: string): I;
begin
  const Instance = RequireResolver.Resolve(TypeInfo(I), Name);
  Result := TServiceReference.Cast<I>(Instance);
end;

function TResolver.TryResolve<I>(out Service: I; const Name: string): Boolean;
begin
  var Instance: IInterface;
  Result := RequireResolver.TryResolve(TypeInfo(I), Name, Instance);
  if Result then
  begin
    Service := TServiceReference.Cast<I>(Instance);
  end;
end;

function TResolver.RequireResolver: IResolver;
begin
  if not Assigned(FResolver) then
  begin
    raise EResolve.Create(ResolverNotAssignedMessage);
  end;

  Result := FResolver;
end;

{ TContainerScope }

function TContainerScope.Resolve<I>(const Name: string): I;
begin
  const Instance = RequireScope.Resolve(TypeInfo(I), Name);
  Result := TServiceReference.Cast<I>(Instance);
end;

function TContainerScope.TryResolve<I>(out Service: I; const Name: string): Boolean;
begin
  var Instance: IInterface;
  Result := RequireScope.TryResolve(TypeInfo(I), Name, Instance);
  if Result then
  begin
    Service := TServiceReference.Cast<I>(Instance);
  end;
end;

function TContainerScope.RequireScope: IContainerScope;
begin
  if not Assigned(FScope) then
  begin
    raise EResolve.Create(ScopeNotCreatedMessage);
  end;

  Result := FScope;
end;

{ TContainer }

function TContainer.Resolve<I>(const Name: string): I;
begin
  const Instance = RequireContainer.Resolve(TypeInfo(I), Name);
  Result := TServiceReference.Cast<I>(Instance);
end;

function TContainer.TryResolve<I>(out Service: I; const Name: string): Boolean;
begin
  var Instance: IInterface;
  Result := RequireContainer.TryResolve(TypeInfo(I), Name, Instance);
  if Result then
  begin
    Service := TServiceReference.Cast<I>(Instance);
  end;
end;

function TContainer.CreateScope: TContainerScope;
begin
  Result.FScope := RequireContainer.CreateScope;
end;

function TContainer.RequireContainer: IContainer;
begin
  if not Assigned(FContainer) then
  begin
    raise EResolve.Create(ContainerNotBuiltMessage);
  end;

  Result := FContainer;
end;

function TContainer.GetModel: IContainerModel;
begin
  Result := nil;
  if Assigned(FContainer) then
  begin
    Result := FContainer.Model;
  end;
end;

{ TServiceLink }

procedure TServiceLink.AsSingleton;
begin
  SetLifetime(TLifetime.Singleton);
end;

procedure TServiceLink.AsScoped;
begin
  SetLifetime(TLifetime.Scoped);
end;

procedure TServiceLink.AsTransient;
begin
  SetLifetime(TLifetime.Transient);
end;

procedure TServiceLink.SetLifetime(const Lifetime: TLifetime);
begin
  RequireLink.SetLifetime(Lifetime);
end;

function TServiceLink.RequireLink: IServiceLink;
begin
  if not Assigned(FLink) then
  begin
    raise ERegistration.Create(LinkNotObtainedMessage);
  end;

  Result := FLink;
end;

{ TContainerBuilder }

class function TContainerBuilder.New: TContainerBuilder;
begin
  Result.FRegistry := TContainerRegistry.Create;
end;

function TContainerBuilder.Link<I, C>(const Name: string): TServiceLink;
begin
  const Target = RequireRegistry(TypeInfo(I));
  Result.FLink := Target.LinkClass(TypeInfo(I), TClass(C), Name);
end;

function TContainerBuilder.Link<I>(const Factory: TFunc<TResolver, I>; const Name: string): TServiceLink;
begin
  // A nil factory stays nil, so that the registry can refuse it.
  var ServiceFactory: TServiceFactory := nil;
  if Assigned(Factory) then
  begin
    ServiceFactory := AdaptFactory<I>(Factory);
  end;

  Result := LinkServiceFactory(TypeInfo(I), ServiceFactory, Name);
end;

function TContainerBuilder.Link<I>(const Factory: TFunc<I>; const Name: string): TServiceLink;
begin
  var ServiceFactory: TServiceFactory := nil;
  if Assigned(Factory) then
  begin
    ServiceFactory := AdaptFactory<I>(Factory);
  end;

  Result := LinkServiceFactory(TypeInfo(I), ServiceFactory, Name);
end;

function TContainerBuilder.Build: TContainer;
begin
  if not Assigned(FRegistry) then
  begin
    raise EContainerBuild.Create(BuildWithoutBuilderMessage);
  end;

  const Registrations = FRegistry.GetRegistrations;
  const Model = TContainerValidation.CreateModel(Registrations);
  Result.FContainer := TContainerResolution.CreateContainer(Model);
end;

function TContainerBuilder.LinkServiceFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Name: string): TServiceLink;
begin
  const Target = RequireRegistry(InterfaceType);
  Result.FLink := Target.LinkFactory(InterfaceType, Factory, Name);
end;

function TContainerBuilder.AdaptFactory<I>(const Factory: TFunc<TResolver, I>): TServiceFactory;
begin
  Result :=
    function(const Resolver: IResolver): IInterface
    begin
      const FactoryResolver = TResolver.Create(Resolver);
      Result := Factory(FactoryResolver);
    end;
end;

function TContainerBuilder.AdaptFactory<I>(const Factory: TFunc<I>): TServiceFactory;
begin
  Result :=
    function(const Resolver: IResolver): IInterface
    begin
      Result := Factory();
    end;
end;

function TContainerBuilder.RequireRegistry(const InterfaceType: PTypeInfo): IContainerBuilder;
begin
  if not Assigned(FRegistry) then
  begin
    const InterfaceName = GetTypeName(InterfaceType);
    raise ERegistration.CreateFmt(BuilderNotCreatedMessage, [InterfaceName]);
  end;

  Result := FRegistry;
end;

end.
