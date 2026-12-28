unit Collections4D.Container.Registration;

interface

uses
  System.TypInfo,
  System.SyncObjs,
  System.Generics.Collections,
  Collections4D.Container.Interfaces;

type
  TRegistration = class(TInterfacedObject, IRegistration)
  private
    FInterfaceType: PTypeInfo;
    FImplementationClass: TClass;
    FFactory: TServiceFactory;
    FLifetime: TLifetime;
    FName: string;

  public
    // The interface type must have a GUID. A registration has either an implementation class or a factory.
    constructor Create(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Lifetime: TLifetime; const Name: string); overload;
    constructor Create(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Lifetime: TLifetime; const Name: string); overload;
    // A nil class or factory means that the registration has none.
    constructor Create(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Factory: TServiceFactory; const Lifetime: TLifetime; const Name: string); overload;

    function GetInterfaceType: PTypeInfo;
    function GetGuid: TGUID;
    function GetName: string;
    function GetImplementationClass: TClass;
    function GetFactory: TServiceFactory;
    function GetLifetime: TLifetime;
  end;

  TContainerRegistry = class;

  TRegistryLink = class(TInterfacedObject, IServiceLink)
  private
    FRegistry: TContainerRegistry;
    // Keeps the registry alive for as long as the link exists.
    FRegistryReference: IContainerBuilder;
    FPosition: Integer;

  public
    constructor Create(const Registry: TContainerRegistry; const Position: Integer);

    procedure SetLifetime(const Lifetime: TLifetime);
  end;

  TContainerRegistry = class(TInterfacedObject, IContainerBuilder)
  private
    FLock: TCriticalSection;
    FRegistrations: TList<IRegistration>;

    procedure GuardGuid(const InterfaceType: PTypeInfo);
    procedure GuardImplements(const InterfaceType: PTypeInfo; const ImplementationClass: TClass);
    procedure GuardUnambiguous(const ImplementationClass: TClass);
    procedure GuardFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory);
    // Returns the position of the registration, which never changes.
    function Append(const Registration: IRegistration): Integer;
    function CreateLink(const Position: Integer): IServiceLink;

    // Called inside the lock.
    procedure GuardUnique(const Registration: IRegistration);
    procedure GuardNotCopied(const Existing: IRegistration; const Registration: IRegistration);

  public
    constructor Create;
    destructor Destroy; override;

    function LinkClass(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Name: string): IServiceLink;
    function LinkFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Name: string): IServiceLink;
    procedure ChangeLifetime(const Position: Integer; const Lifetime: TLifetime);

    function GetRegistrations: TArray<IRegistration>;
  end;

implementation

uses
  Collections4D.Container.Exceptions,
  Collections4D.Container.Identity;

{ TRegistration }

constructor TRegistration.Create(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Lifetime: TLifetime; const Name: string);
begin
  Create(InterfaceType, ImplementationClass, nil, Lifetime, Name);
end;

constructor TRegistration.Create(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Lifetime: TLifetime; const Name: string);
begin
  Create(InterfaceType, nil, Factory, Lifetime, Name);
end;

constructor TRegistration.Create(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Factory: TServiceFactory; const Lifetime: TLifetime; const Name: string);
begin
  inherited Create;
  FInterfaceType       := InterfaceType;
  FImplementationClass := ImplementationClass;
  FFactory             := Factory;
  FLifetime            := Lifetime;
  FName                := Name;
end;

function TRegistration.GetInterfaceType: PTypeInfo;
begin
  Result := FInterfaceType;
end;

function TRegistration.GetGuid: TGUID;
begin
  const TypeData = GetTypeData(FInterfaceType);
  Result := TypeData.Guid;
end;

function TRegistration.GetName: string;
begin
  Result := FName;
end;

function TRegistration.GetImplementationClass: TClass;
begin
  Result := FImplementationClass;
end;

function TRegistration.GetFactory: TServiceFactory;
begin
  Result := FFactory;
end;

function TRegistration.GetLifetime: TLifetime;
begin
  Result := FLifetime;
end;

{ TRegistryLink }

constructor TRegistryLink.Create(const Registry: TContainerRegistry; const Position: Integer);
begin
  inherited Create;
  FRegistry          := Registry;
  FRegistryReference := Registry;
  FPosition          := Position;
end;

procedure TRegistryLink.SetLifetime(const Lifetime: TLifetime);
begin
  FRegistry.ChangeLifetime(FPosition, Lifetime);
end;

{ TContainerRegistry }

constructor TContainerRegistry.Create;
begin
  inherited Create;
  FLock          := TCriticalSection.Create;
  FRegistrations := TList<IRegistration>.Create;
end;

destructor TContainerRegistry.Destroy;
begin
  FRegistrations.Free;
  FLock.Free;
  inherited Destroy;
end;

function TContainerRegistry.LinkClass(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Name: string): IServiceLink;
begin
  GuardGuid(InterfaceType);
  GuardImplements(InterfaceType, ImplementationClass);
  GuardUnambiguous(ImplementationClass);

  const Registration: IRegistration = TRegistration.Create(InterfaceType, ImplementationClass, TLifetime.Transient, Name);
  const Position = Append(Registration);
  Result := CreateLink(Position);
end;

function TContainerRegistry.LinkFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Name: string): IServiceLink;
begin
  GuardGuid(InterfaceType);
  GuardFactory(InterfaceType, Factory);

  const Registration: IRegistration = TRegistration.Create(InterfaceType, Factory, TLifetime.Transient, Name);
  const Position = Append(Registration);
  Result := CreateLink(Position);
end;

procedure TContainerRegistry.ChangeLifetime(const Position: Integer; const Lifetime: TLifetime);
begin
  FLock.Enter;
  try
    const Existing = FRegistrations[Position];
    FRegistrations[Position] := TRegistration.Create(Existing.InterfaceType, Existing.ImplementationClass, Existing.Factory, Lifetime, Existing.Name);
  finally
    FLock.Leave;
  end;
end;

function TContainerRegistry.GetRegistrations: TArray<IRegistration>;
begin
  FLock.Enter;
  try
    Result := FRegistrations.ToArray;
  finally
    FLock.Leave;
  end;
end;

procedure TContainerRegistry.GuardGuid(const InterfaceType: PTypeInfo);
begin
  const TypeData = GetTypeData(InterfaceType);
  const HasGuid = (ifHasGuid in TypeData.IntfFlags);
  if not HasGuid then
  begin
    const InterfaceName = GetTypeName(InterfaceType);
    raise ERegistration.CreateFmt(InterfaceWithoutGuidMessage, [InterfaceName]);
  end;
end;

procedure TContainerRegistry.GuardImplements(const InterfaceType: PTypeInfo; const ImplementationClass: TClass);
begin
  const IsImplemented = TClassInterfaces.Lists(ImplementationClass, InterfaceType);
  if not IsImplemented then
  begin
    const InterfaceName = GetTypeName(InterfaceType);
    raise ERegistration.CreateFmt(InterfaceNotImplementedMessage, [ImplementationClass.ClassName, InterfaceName]);
  end;
end;

procedure TContainerRegistry.GuardUnambiguous(const ImplementationClass: TClass);
begin
  var First: PTypeInfo;
  var Second: PTypeInfo;
  const HasSharedGuid = TClassInterfaces.TryFindSharedGuid(ImplementationClass, First, Second);
  if HasSharedGuid then
  begin
    const FirstName = TServiceIdentity.QualifiedName(First);
    const SecondName = TServiceIdentity.QualifiedName(Second);
    raise ERegistration.CreateFmt(SharedGuidMessage, [ImplementationClass.ClassName, FirstName, SecondName]);
  end;
end;

procedure TContainerRegistry.GuardFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory);
begin
  if not Assigned(Factory) then
  begin
    const InterfaceName = GetTypeName(InterfaceType);
    raise ERegistration.CreateFmt(FactoryNotAssignedMessage, [InterfaceName]);
  end;
end;

function TContainerRegistry.Append(const Registration: IRegistration): Integer;
begin
  FLock.Enter;
  try
    GuardUnique(Registration);
    Result := Integer(FRegistrations.Add(Registration));
  finally
    FLock.Leave;
  end;
end;

function TContainerRegistry.CreateLink(const Position: Integer): IServiceLink;
begin
  Result := TRegistryLink.Create(Self, Position);
end;

procedure TContainerRegistry.GuardUnique(const Registration: IRegistration);
begin
  const Key = TServiceIdentity.Key(Registration.InterfaceType, Registration.Name);
  for var Existing in FRegistrations do
  begin
    GuardNotCopied(Existing, Registration);

    const IsSameService = (TServiceIdentity.Key(Existing.InterfaceType, Existing.Name) = Key);
    if IsSameService then
    begin
      const InterfaceName = GetTypeName(Registration.InterfaceType);
      raise ERegistration.CreateFmt(DuplicateRegistrationMessage, [InterfaceName, Registration.Name]);
    end;
  end;
end;

procedure TContainerRegistry.GuardNotCopied(const Existing: IRegistration; const Registration: IRegistration);
begin
  const IsCopy = TServiceIdentity.IsCopiedGuid(Existing.InterfaceType, Registration.InterfaceType);
  if IsCopy then
  begin
    const ExistingName = TServiceIdentity.QualifiedName(Existing.InterfaceType);
    const InterfaceName = TServiceIdentity.QualifiedName(Registration.InterfaceType);
    raise ERegistration.CreateFmt(CopiedGuidMessage, [ExistingName, InterfaceName]);
  end;
end;

end.
