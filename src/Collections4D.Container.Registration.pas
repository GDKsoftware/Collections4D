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

  TContainerRegistry = class(TInterfacedObject, IContainerBuilder)
  private
    FLock: TCriticalSection;
    FRegistrations: TList<IRegistration>;

    procedure GuardGuid(const InterfaceType: PTypeInfo);
    procedure GuardImplements(const InterfaceType: PTypeInfo; const ImplementationClass: TClass);
    procedure GuardUnambiguous(const ImplementationClass: TClass);
    procedure GuardFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory);
    procedure Append(const Registration: IRegistration);

    // Called inside the lock.
    procedure GuardUnique(const Registration: IRegistration);
    procedure GuardNotCopied(const Existing: IRegistration; const Registration: IRegistration);

  public
    constructor Create;
    destructor Destroy; override;

    procedure AddClass(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Lifetime: TLifetime; const Name: string);
    procedure AddFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Lifetime: TLifetime; const Name: string);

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

procedure TContainerRegistry.AddClass(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Lifetime: TLifetime; const Name: string);
begin
  GuardGuid(InterfaceType);
  GuardImplements(InterfaceType, ImplementationClass);
  GuardUnambiguous(ImplementationClass);

  const Registration: IRegistration = TRegistration.Create(InterfaceType, ImplementationClass, Lifetime, Name);
  Append(Registration);
end;

procedure TContainerRegistry.AddFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Lifetime: TLifetime; const Name: string);
begin
  GuardGuid(InterfaceType);
  GuardFactory(InterfaceType, Factory);

  const Registration: IRegistration = TRegistration.Create(InterfaceType, Factory, Lifetime, Name);
  Append(Registration);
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
  const HasSiblings = TClassInterfaces.TryFindSiblings(ImplementationClass, First, Second);
  if HasSiblings then
  begin
    const FirstName = GetTypeName(First);
    const SecondName = GetTypeName(Second);
    raise ERegistration.CreateFmt(SiblingInterfacesMessage, [ImplementationClass.ClassName, FirstName, SecondName]);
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

procedure TContainerRegistry.Append(const Registration: IRegistration);
begin
  FLock.Enter;
  try
    GuardUnique(Registration);
    FRegistrations.Add(Registration);
  finally
    FLock.Leave;
  end;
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
    const ExistingName = GetTypeName(Existing.InterfaceType);
    const InterfaceName = GetTypeName(Registration.InterfaceType);
    raise ERegistration.CreateFmt(CopiedGuidMessage, [ExistingName, InterfaceName]);
  end;
end;

end.
