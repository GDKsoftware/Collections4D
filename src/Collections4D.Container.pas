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

  // Registers the services of a container. Obtain it with New; copies share the same registrations.
  // A class must list the interface itself or inherit it from an ancestor class.
  TContainerBuilder = record
  private
    FRegistry: IContainerBuilder;

    procedure AddClass(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Lifetime: TLifetime; const Name: string);
    procedure AddFactory<I: IInterface>(const Factory: TFunc<TResolver, I>; const Lifetime: TLifetime; const Name: string);
    function AdaptFactory<I: IInterface>(const Factory: TFunc<TResolver, I>): TServiceFactory;
    function RequireRegistry(const InterfaceType: PTypeInfo): IContainerBuilder;

  public
    class function New: TContainerBuilder; static;

    procedure AddTransient<I: IInterface; C: class>(const Name: string = ''); overload;
    procedure AddTransient<I: IInterface>(const Factory: TFunc<TResolver, I>; const Name: string = ''); overload;

    procedure AddSingleton<I: IInterface; C: class>(const Name: string = ''); overload;
    procedure AddSingleton<I: IInterface>(const Factory: TFunc<TResolver, I>; const Name: string = ''); overload;

    procedure AddScoped<I: IInterface; C: class>(const Name: string = ''); overload;
    procedure AddScoped<I: IInterface>(const Factory: TFunc<TResolver, I>; const Name: string = ''); overload;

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

{ TContainerBuilder }

class function TContainerBuilder.New: TContainerBuilder;
begin
  Result.FRegistry := TContainerRegistry.Create;
end;

procedure TContainerBuilder.AddTransient<I, C>(const Name: string);
begin
  AddClass(TypeInfo(I), TClass(C), TLifetime.Transient, Name);
end;

procedure TContainerBuilder.AddTransient<I>(const Factory: TFunc<TResolver, I>; const Name: string);
begin
  AddFactory<I>(Factory, TLifetime.Transient, Name);
end;

procedure TContainerBuilder.AddSingleton<I, C>(const Name: string);
begin
  AddClass(TypeInfo(I), TClass(C), TLifetime.Singleton, Name);
end;

procedure TContainerBuilder.AddSingleton<I>(const Factory: TFunc<TResolver, I>; const Name: string);
begin
  AddFactory<I>(Factory, TLifetime.Singleton, Name);
end;

procedure TContainerBuilder.AddScoped<I, C>(const Name: string);
begin
  AddClass(TypeInfo(I), TClass(C), TLifetime.Scoped, Name);
end;

procedure TContainerBuilder.AddScoped<I>(const Factory: TFunc<TResolver, I>; const Name: string);
begin
  AddFactory<I>(Factory, TLifetime.Scoped, Name);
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

procedure TContainerBuilder.AddClass(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Lifetime: TLifetime; const Name: string);
begin
  const Target = RequireRegistry(InterfaceType);
  Target.AddClass(InterfaceType, ImplementationClass, Lifetime, Name);
end;

procedure TContainerBuilder.AddFactory<I>(const Factory: TFunc<TResolver, I>; const Lifetime: TLifetime; const Name: string);
begin
  const Target = RequireRegistry(TypeInfo(I));

  // A nil factory stays nil, so that the registry can refuse it.
  var ServiceFactory: TServiceFactory := nil;
  if Assigned(Factory) then
  begin
    ServiceFactory := AdaptFactory<I>(Factory);
  end;

  Target.AddFactory(TypeInfo(I), ServiceFactory, Lifetime, Name);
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
