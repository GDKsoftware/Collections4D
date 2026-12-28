unit Collections4D.Container.Resolution;

interface

uses
  Collections4D.Container.Interfaces;

type
  TContainerResolution = class
  public
    // The model must be the result of a successful validation.
    class function CreateContainer(const Model: IContainerModel): IContainer; static;
  end;

implementation

uses
  System.SysUtils,
  System.TypInfo,
  System.Rtti,
  System.SyncObjs,
  System.Generics.Collections,
  Collections4D.Container.Exceptions,
  Collections4D.Container.Identity,
  Collections4D.Container.Validation;

type
  TInstanceFactory = reference to function: IInterface;

  // Creates at most one instance for every registration and keeps it.
  IInstanceHolder = interface
    ['{3679DA26-B513-4F34-999D-F418DC981D26}']
    function GetOrCreate(const Registration: IRegistration; const CreateInstance: TInstanceFactory): IInterface;
  end;

  // What a resolver needs from its container; the instances it holds are the singletons.
  IServiceSource = interface(IInstanceHolder)
    ['{715B82B5-A8BE-4946-9831-AB4D45BED302}']
    function TryFindRegistration(const InterfaceType: PTypeInfo; const Name: string; out Registration: IRegistration): Boolean;
    function GetPlan(const Registration: IRegistration): IConstructionPlan;
  end;

  // The services that are being created, from the requested one to the latest. It never changes.
  IResolvePath = interface
    ['{0334082C-4C4F-489B-85C0-9A2DCCEF59B0}']
    function Contains(const Registration: IRegistration): Boolean;
    function ContainsSingleton: Boolean;
    // The descriptions from FirstService on, or of the whole path when it is nil.
    function Describe(const FirstService: IRegistration): TArray<string>;
  end;

  TResolvePath = class(TInterfacedObject, IResolvePath)
  private
    FPrevious: IResolvePath;
    FRegistration: IRegistration;

  public
    // The empty path.
    constructor Create; overload;
    // Both arguments are nil for the empty path.
    constructor Create(const Previous: IResolvePath; const Registration: IRegistration); overload;

    function Contains(const Registration: IRegistration): Boolean;
    function ContainsSingleton: Boolean;
    function Describe(const FirstService: IRegistration): TArray<string>;
  end;

  // The instances of one container or scope. It releases them from the last completed to the first.
  TInstanceCache = class
  private
    // Held while an instance is created. A thread that holds it can take FLock, never the other way round.
    FCreationLock: TCriticalSection;
    // Guards the instances, so that existing ones stay available while another one is created.
    FLock: TCriticalSection;
    FInstances: TDictionary<IRegistration, IInterface>;
    FInOrderOfCompletion: TList<IInterface>;
    // Used inside the creation lock only, so that everything in it is being created by the current thread.
    FBeingCreated: TList<IRegistration>;

    function TryGetInstance(const Registration: IRegistration; out Instance: IInterface): Boolean;
    function CreateOnce(const Registration: IRegistration; const CreateInstance: TInstanceFactory): IInterface;
    procedure GuardNotBeingCreated(const Registration: IRegistration);
    procedure Keep(const Registration: IRegistration; const Instance: IInterface);
    procedure ReleaseInReverseOrder;

  public
    constructor Create;
    destructor Destroy; override;

    function GetOrCreate(const Registration: IRegistration; const CreateInstance: TInstanceFactory): IInterface;
  end;

  // Resolves on behalf of one place in the graph: a scope, or none, and the path that led there.
  TServiceResolver = class(TInterfacedObject, IResolver)
  private
    FSource: IServiceSource;
    // nil outside a scope and for everything that is created for a singleton.
    FScope: IInstanceHolder;
    FPath: IResolvePath;

    function ResolveRegistration(const Registration: IRegistration): IInterface;
    procedure GuardNoCycle(const Registration: IRegistration);
    procedure GuardScope(const Registration: IRegistration);
    function ResolveShared(const Holder: IInstanceHolder; const Registration: IRegistration; const Scope: IInstanceHolder): IInterface;
    function CreateInstance(const Registration: IRegistration; const Scope: IInstanceHolder): IInterface;
    // Called on the resolver whose path ends with the registration.
    function Construct(const Registration: IRegistration): IInterface;
    function ResolveArguments(const Plan: IConstructionPlan): TArray<TValue>;
    function TakeReference(const Instance: TObject; const Registration: IRegistration): IInterface;
    function Produce(const Registration: IRegistration; const Resolver: IResolver): IInterface;
    function Delivers(const Product: IInterface; const Registration: IRegistration; out Service: IInterface): Boolean;
    function DescribePathTo(const LastService: string): string;

  public
    // Resolves outside a scope.
    constructor Create(const Source: IServiceSource; const Path: IResolvePath); overload;
    // A nil scope means outside a scope.
    constructor Create(const Source: IServiceSource; const Scope: IInstanceHolder; const Path: IResolvePath); overload;

    function Resolve(const InterfaceType: PTypeInfo; const Name: string): IInterface;
    function TryResolve(const InterfaceType: PTypeInfo; const Name: string; out Instance: IInterface): Boolean;
  end;

  TResolvingContainer = class(TInterfacedObject, IContainer, IServiceSource)
  private
    // Holds the plans and the RTTI context that they point into.
    FModel: IContainerModel;
    // Filled by the constructor and never changed, so that it is read without a lock.
    FServices: TDictionary<string, IRegistration>;
    FSingletons: TInstanceCache;

    function CreateResolver: IResolver;

  public
    constructor Create(const Model: IContainerModel);
    destructor Destroy; override;

    function Resolve(const InterfaceType: PTypeInfo; const Name: string): IInterface;
    function TryResolve(const InterfaceType: PTypeInfo; const Name: string; out Instance: IInterface): Boolean;
    function CreateScope: IContainerScope;
    function GetModel: IContainerModel;

    function GetOrCreate(const Registration: IRegistration; const CreateInstance: TInstanceFactory): IInterface;
    function TryFindRegistration(const InterfaceType: PTypeInfo; const Name: string; out Registration: IRegistration): Boolean;
    function GetPlan(const Registration: IRegistration): IConstructionPlan;
  end;

  TResolvingScope = class(TInterfacedObject, IContainerScope, IInstanceHolder)
  private
    FSource: IServiceSource;
    FInstances: TInstanceCache;

    function CreateResolver: IResolver;

  public
    constructor Create(const Source: IServiceSource);
    destructor Destroy; override;

    function Resolve(const InterfaceType: PTypeInfo; const Name: string): IInterface;
    function TryResolve(const InterfaceType: PTypeInfo; const Name: string; out Instance: IInterface): Boolean;

    function GetOrCreate(const Registration: IRegistration; const CreateInstance: TInstanceFactory): IInterface;
  end;

{ TContainerResolution }

class function TContainerResolution.CreateContainer(const Model: IContainerModel): IContainer;
begin
  Result := TResolvingContainer.Create(Model);
end;

{ TResolvePath }

constructor TResolvePath.Create;
begin
  Create(nil, nil);
end;

constructor TResolvePath.Create(const Previous: IResolvePath; const Registration: IRegistration);
begin
  inherited Create;
  FPrevious     := Previous;
  FRegistration := Registration;
end;

function TResolvePath.Contains(const Registration: IRegistration): Boolean;
begin
  Result := (FRegistration = Registration) or (Assigned(FPrevious) and FPrevious.Contains(Registration));
end;

function TResolvePath.ContainsSingleton: Boolean;
begin
  if not Assigned(FRegistration) then
  begin
    Exit(False);
  end;

  Result := (FRegistration.Lifetime = TLifetime.Singleton) or FPrevious.ContainsSingleton;
end;

function TResolvePath.Describe(const FirstService: IRegistration): TArray<string>;
begin
  if not Assigned(FRegistration) then
  begin
    Exit(nil);
  end;

  Result := nil;
  const IsFirst = (FRegistration = FirstService);
  if not IsFirst then
  begin
    Result := FPrevious.Describe(FirstService);
  end;

  const Service = TServiceDescription.Describe(FRegistration);
  Result := Result + [Service];
end;

{ TInstanceCache }

constructor TInstanceCache.Create;
begin
  inherited Create;
  FCreationLock        := TCriticalSection.Create;
  FLock                := TCriticalSection.Create;
  FInstances           := TDictionary<IRegistration, IInterface>.Create;
  FInOrderOfCompletion := TList<IInterface>.Create;
  FBeingCreated        := TList<IRegistration>.Create;
end;

destructor TInstanceCache.Destroy;
begin
  // The list still refers to every instance, so freeing the dictionary destroys none of them.
  FInstances.Free;
  ReleaseInReverseOrder;
  FInOrderOfCompletion.Free;
  FBeingCreated.Free;
  FLock.Free;
  FCreationLock.Free;
  inherited Destroy;
end;

procedure TInstanceCache.ReleaseInReverseOrder;
begin
  if not Assigned(FInOrderOfCompletion) then
  begin
    Exit;
  end;

  // Freeing the list would release from the first to the last.
  while FInOrderOfCompletion.Count > 0 do
  begin
    FInOrderOfCompletion.Delete(Integer(FInOrderOfCompletion.Count) - 1);
  end;
end;

function TInstanceCache.GetOrCreate(const Registration: IRegistration; const CreateInstance: TInstanceFactory): IInterface;
begin
  if TryGetInstance(Registration, Result) then
  begin
    Exit;
  end;

  FCreationLock.Enter;
  try
    // Another thread can have created it while this one waited.
    const IsCreated = TryGetInstance(Registration, Result);
    if not IsCreated then
    begin
      Result := CreateOnce(Registration, CreateInstance);
    end;
  finally
    FCreationLock.Leave;
  end;
end;

function TInstanceCache.TryGetInstance(const Registration: IRegistration; out Instance: IInterface): Boolean;
begin
  FLock.Enter;
  try
    Result := FInstances.TryGetValue(Registration, Instance);
  finally
    FLock.Leave;
  end;
end;

function TInstanceCache.CreateOnce(const Registration: IRegistration; const CreateInstance: TInstanceFactory): IInterface;
begin
  GuardNotBeingCreated(Registration);

  FBeingCreated.Add(Registration);
  try
    Result := CreateInstance();
  finally
    FBeingCreated.Remove(Registration);
  end;

  Keep(Registration, Result);
end;

// A resolver sees a cycle in its path, but a factory that uses a captured container starts a new path.
procedure TInstanceCache.GuardNotBeingCreated(const Registration: IRegistration);
begin
  const ClosesCycle = FBeingCreated.Contains(Registration);
  if ClosesCycle then
  begin
    const Service = TServiceDescription.Describe(Registration);
    raise EResolve.CreateFmt(CircularDependencyMessage, [Service]);
  end;
end;

procedure TInstanceCache.Keep(const Registration: IRegistration; const Instance: IInterface);
begin
  FLock.Enter;
  try
    FInstances.Add(Registration, Instance);
    FInOrderOfCompletion.Add(Instance);
  finally
    FLock.Leave;
  end;
end;

{ TServiceResolver }

constructor TServiceResolver.Create(const Source: IServiceSource; const Path: IResolvePath);
begin
  Create(Source, nil, Path);
end;

constructor TServiceResolver.Create(const Source: IServiceSource; const Scope: IInstanceHolder; const Path: IResolvePath);
begin
  inherited Create;
  FSource := Source;
  FScope  := Scope;
  FPath   := Path;
end;

function TServiceResolver.Resolve(const InterfaceType: PTypeInfo; const Name: string): IInterface;
begin
  const IsRegistered = TryResolve(InterfaceType, Name, Result);
  if not IsRegistered then
  begin
    const Service = TServiceDescription.Describe(InterfaceType, Name);
    const MissingPath = DescribePathTo(Service);
    raise EResolve.CreateFmt(MissingDependencyMessage, [MissingPath]);
  end;
end;

function TServiceResolver.TryResolve(const InterfaceType: PTypeInfo; const Name: string; out Instance: IInterface): Boolean;
begin
  var Registration: IRegistration;
  Result := FSource.TryFindRegistration(InterfaceType, Name, Registration);
  if Result then
  begin
    Instance := ResolveRegistration(Registration);
  end;
end;

function TServiceResolver.ResolveRegistration(const Registration: IRegistration): IInterface;
begin
  // Before any lock is taken and before anything is created.
  GuardNoCycle(Registration);

  case Registration.Lifetime of
    TLifetime.Transient : Result := CreateInstance(Registration, FScope);
    TLifetime.Singleton : Result := ResolveShared(FSource, Registration, nil);
    TLifetime.Scoped    :
    begin
      GuardScope(Registration);
      Result := ResolveShared(FScope, Registration, FScope);
    end;
  else
    raise ENotSupportedException.CreateFmt(UnsupportedLifetimeMessage, [Ord(Registration.Lifetime)]);
  end;
end;

procedure TServiceResolver.GuardNoCycle(const Registration: IRegistration);
begin
  const ClosesCycle = FPath.Contains(Registration);
  if ClosesCycle then
  begin
    const Service = TServiceDescription.Describe(Registration);
    const Services = FPath.Describe(Registration) + [Service];
    const Cycle = TServiceDescription.JoinPath(Services);
    raise EResolve.CreateFmt(CircularDependencyMessage, [Cycle]);
  end;
end;

procedure TServiceResolver.GuardScope(const Registration: IRegistration);
begin
  if Assigned(FScope) then
  begin
    Exit;
  end;

  const Service = TServiceDescription.Describe(Registration);
  const ScopedPath = DescribePathTo(Service);
  const IsNeededBySingleton = FPath.ContainsSingleton;
  if IsNeededBySingleton then
  begin
    raise EResolve.CreateFmt(ScopedInSingletonMessage, [ScopedPath]);
  end;

  raise EResolve.CreateFmt(ScopedOutsideScopeMessage, [ScopedPath]);
end;

function TServiceResolver.ResolveShared(const Holder: IInstanceHolder; const Registration: IRegistration; const Scope: IInstanceHolder): IInterface;
begin
  Result := Holder.GetOrCreate(Registration,
    function: IInterface
    begin
      Result := CreateInstance(Registration, Scope);
    end);
end;

function TServiceResolver.CreateInstance(const Registration: IRegistration; const Scope: IInstanceHolder): IInterface;
begin
  const Path: IResolvePath = TResolvePath.Create(FPath, Registration);
  const Dependent = TServiceResolver.Create(FSource, Scope, Path);
  // Owns Dependent.
  const Resolver: IResolver = Dependent;

  const IsClass = Assigned(Registration.ImplementationClass);
  if IsClass then
  begin
    Result := Dependent.Construct(Registration);
  end
  else
  begin
    Result := Produce(Registration, Resolver);
  end;
end;

function TServiceResolver.Construct(const Registration: IRegistration): IInterface;
begin
  const Plan = FSource.GetPlan(Registration);
  const Arguments = ResolveArguments(Plan);

  // The new object is not referenced yet; TakeReference takes the first reference.
  const Created = Plan.ConstructorMethod.Invoke(Plan.ImplementationClass, Arguments);
  Result := TakeReference(Created.AsObject, Registration);
end;

function TServiceResolver.ResolveArguments(const Plan: IConstructionPlan): TArray<TValue>;
begin
  const Parameters = Plan.ConstructorMethod.GetParameters;
  const Dependencies = Plan.Dependencies;
  const DependencyCount = Length(Dependencies);
  SetLength(Result, DependencyCount);

  for var Index: Integer := 0 to High(Dependencies) do
  begin
    // The reference has the interface of the parameter, which is the one the dependency was resolved by.
    var Dependency: IInterface := ResolveRegistration(Dependencies[Index]);
    TValue.Make(@Dependency, Parameters[Index].ParamType.Handle, Result[Index]);
  end;
end;

function TServiceResolver.TakeReference(const Instance: TObject; const Registration: IRegistration): IInterface;
begin
  const IsProvided = Instance.GetInterface(Registration.Guid, Result);
  if not IsProvided then
  begin
    const ImplementationName = Instance.ClassName;
    Instance.Free;

    const Services = FPath.Describe(nil);
    const FailedPath = TServiceDescription.JoinPath(Services);
    raise EResolve.CreateFmt(ClassResultUnsupportedMessage, [FailedPath, ImplementationName]);
  end;
end;

function TServiceResolver.Produce(const Registration: IRegistration; const Resolver: IResolver): IInterface;
begin
  const Factory = Registration.Factory;
  const Product = Factory(Resolver);

  if not Assigned(Product) then
  begin
    const Service = TServiceDescription.Describe(Registration);
    const FailedPath = DescribePathTo(Service);
    raise EResolve.CreateFmt(FactoryReturnedNilMessage, [FailedPath]);
  end;

  const IsDelivered = Delivers(Product, Registration, Result);
  if not IsDelivered then
  begin
    const Service = TServiceDescription.Describe(Registration);
    const FailedPath = DescribePathTo(Service);
    raise EResolve.CreateFmt(FactoryResultUnsupportedMessage, [FailedPath]);
  end;
end;

function TServiceResolver.Delivers(const Product: IInterface; const Registration: IRegistration; out Service: IInterface): Boolean;
begin
  if not Supports(Product, Registration.Guid, Service) then
  begin
    Exit(False);
  end;

  // Asked by GUID, a class that lists another interface with that GUID may have handed out the other one.
  const Provider = TObject(Product);
  const IsAmbiguous = (Assigned(Provider) and
                       TClassInterfaces.ListsSharedGuid(Provider.ClassType, Registration.InterfaceType));
  Result := not IsAmbiguous;
end;

function TServiceResolver.DescribePathTo(const LastService: string): string;
begin
  const Services = FPath.Describe(nil) + [LastService];
  Result := TServiceDescription.JoinPath(Services);
end;

{ TResolvingContainer }

constructor TResolvingContainer.Create(const Model: IContainerModel);
begin
  inherited Create;
  FModel      := Model;
  FSingletons := TInstanceCache.Create;
  FServices   := TDictionary<string, IRegistration>.Create;

  for var Registration in Model.GetRegistrations do
  begin
    const Key = TServiceIdentity.Key(Registration.InterfaceType, Registration.Name);
    FServices.Add(Key, Registration);
  end;
end;

destructor TResolvingContainer.Destroy;
begin
  // The singletons go while the model still exists.
  FSingletons.Free;
  FServices.Free;
  inherited Destroy;
end;

function TResolvingContainer.Resolve(const InterfaceType: PTypeInfo; const Name: string): IInterface;
begin
  const Resolver = CreateResolver;
  Result := Resolver.Resolve(InterfaceType, Name);
end;

function TResolvingContainer.TryResolve(const InterfaceType: PTypeInfo; const Name: string; out Instance: IInterface): Boolean;
begin
  const Resolver = CreateResolver;
  Result := Resolver.TryResolve(InterfaceType, Name, Instance);
end;

function TResolvingContainer.CreateScope: IContainerScope;
begin
  Result := TResolvingScope.Create(Self);
end;

function TResolvingContainer.GetModel: IContainerModel;
begin
  Result := FModel;
end;

function TResolvingContainer.GetOrCreate(const Registration: IRegistration; const CreateInstance: TInstanceFactory): IInterface;
begin
  Result := FSingletons.GetOrCreate(Registration, CreateInstance);
end;

function TResolvingContainer.TryFindRegistration(const InterfaceType: PTypeInfo; const Name: string; out Registration: IRegistration): Boolean;
begin
  Registration := nil;

  // An interface without a GUID cannot be registered.
  const TypeData = GetTypeData(InterfaceType);
  const HasGuid = (ifHasGuid in TypeData.IntfFlags);
  if not HasGuid then
  begin
    Exit(False);
  end;

  const Key = TServiceIdentity.Key(InterfaceType, Name);
  Result := FServices.TryGetValue(Key, Registration);
end;

function TResolvingContainer.GetPlan(const Registration: IRegistration): IConstructionPlan;
begin
  const HasPlan = FModel.TryGetPlan(Registration, Result);
  if not HasPlan then
  begin
    const Service = TServiceDescription.Describe(Registration);
    raise EResolve.CreateFmt(NoConstructorMessage, [Service]);
  end;
end;

function TResolvingContainer.CreateResolver: IResolver;
begin
  const EmptyPath: IResolvePath = TResolvePath.Create;
  Result := TServiceResolver.Create(Self, EmptyPath);
end;

{ TResolvingScope }

constructor TResolvingScope.Create(const Source: IServiceSource);
begin
  inherited Create;
  FSource    := Source;
  FInstances := TInstanceCache.Create;
end;

destructor TResolvingScope.Destroy;
begin
  // The scoped services go before the reference to the container does.
  FInstances.Free;
  inherited Destroy;
end;

function TResolvingScope.Resolve(const InterfaceType: PTypeInfo; const Name: string): IInterface;
begin
  const Resolver = CreateResolver;
  Result := Resolver.Resolve(InterfaceType, Name);
end;

function TResolvingScope.TryResolve(const InterfaceType: PTypeInfo; const Name: string; out Instance: IInterface): Boolean;
begin
  const Resolver = CreateResolver;
  Result := Resolver.TryResolve(InterfaceType, Name, Instance);
end;

function TResolvingScope.GetOrCreate(const Registration: IRegistration; const CreateInstance: TInstanceFactory): IInterface;
begin
  Result := FInstances.GetOrCreate(Registration, CreateInstance);
end;

function TResolvingScope.CreateResolver: IResolver;
begin
  const EmptyPath: IResolvePath = TResolvePath.Create;
  Result := TServiceResolver.Create(FSource, Self, EmptyPath);
end;

end.
