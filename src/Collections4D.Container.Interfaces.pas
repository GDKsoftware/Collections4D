unit Collections4D.Container.Interfaces;

interface

uses
  System.TypInfo,
  System.Rtti;

type
  IContainerBuilder = interface;
  IServiceLink      = interface;
  IContainer        = interface;
  IContainerScope   = interface;
  IResolver         = interface;
  IRegistration     = interface;
  IContainerModel   = interface;
  IConstructionPlan = interface;

  {$SCOPEDENUMS ON}
  TLifetime = (Transient, Singleton, Scoped);
  {$SCOPEDENUMS OFF}

  // A factory without the type of its service; the result refers to an object that supports the registered interface.
  TServiceFactory = reference to function(const Resolver: IResolver): IInterface;

  // Collects registrations; safe to share between threads.
  // A service is identified by its interface, that is GUID and type name, together with the case-sensitive name.
  IContainerBuilder = interface
    ['{5B20E9C3-1D74-4A6F-BE58-0C9F3A27D841}']
    // A new registration is transient; the result changes its lifetime.
    function LinkClass(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Name: string): IServiceLink;
    function LinkFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Name: string): IServiceLink;

    // A copy in order of registration.
    function GetRegistrations: TArray<IRegistration>;
  end;

  // The link between an interface and what delivers it, as one registration of a builder.
  IServiceLink = interface
    ['{6D2F8A41-B93C-4E57-A1D8-3C7E05B4F962}']
    // Replaces the registration; a container that was built before does not change.
    procedure SetLifetime(const Lifetime: TLifetime);
  end;

  // The services of one container. Safe to share between threads.
  IContainer = interface
    ['{F1B46D09-8E2A-4C75-93D8-0A6C5E7F21B4}']
    function Resolve(const InterfaceType: PTypeInfo; const Name: string): IInterface;
    function TryResolve(const InterfaceType: PTypeInfo; const Name: string; out Instance: IInterface): Boolean;
    function CreateScope: IContainerScope;
    function GetModel: IContainerModel;

    property Model: IContainerModel read GetModel;
  end;

  // The lifetime of the scoped services; it keeps its container alive. Safe to share between threads.
  IContainerScope = interface
    ['{9A57C2E8-4B13-4D6F-A0C9-72E5D13B8F46}']
    function Resolve(const InterfaceType: PTypeInfo; const Name: string): IInterface;
    function TryResolve(const InterfaceType: PTypeInfo; const Name: string; out Instance: IInterface): Boolean;
  end;

  // What a factory gets its own dependencies from. A service is identified by its interface, that is
  // GUID and type name, together with the case-sensitive name; the result is a reference of that interface.
  IResolver = interface
    ['{3D8A6C14-9F27-4B5E-8C02-E1A7B4936D5F}']
    // Raises EResolve when the service cannot be delivered.
    function Resolve(const InterfaceType: PTypeInfo; const Name: string): IInterface;
    // False only when the requested service is not registered; every other problem raises.
    function TryResolve(const InterfaceType: PTypeInfo; const Name: string; out Instance: IInterface): Boolean;
  end;

  // One registered service. It never changes and has either an implementation class or a factory.
  IRegistration = interface
    ['{A4F1D0B7-6C39-4E82-9B15-72E8C5D3A0F6}']
    function GetInterfaceType: PTypeInfo;
    function GetGuid: TGUID;
    function GetName: string;
    function GetImplementationClass: TClass;
    function GetFactory: TServiceFactory;
    function GetLifetime: TLifetime;

    property InterfaceType: PTypeInfo read GetInterfaceType;
    property Guid: TGUID read GetGuid;
    property Name: string read GetName;
    property ImplementationClass: TClass read GetImplementationClass;
    property Factory: TServiceFactory read GetFactory;
    property Lifetime: TLifetime read GetLifetime;
  end;

  // The validated registrations of one container. It never changes.
  IContainerModel = interface
    ['{E20B9F64-7A15-4C3D-9E82-04D6A1C5B37F}']
    // A copy in order of registration.
    function GetRegistrations: TArray<IRegistration>;
    // False for a factory registration, which has no plan.
    function TryGetPlan(const Registration: IRegistration; out Plan: IConstructionPlan): Boolean;
  end;

  // How a registered class is constructed. It never changes.
  IConstructionPlan = interface
    ['{C71E5A39-2D84-4B0F-A6C3-58F19D0B7E24}']
    function GetImplementationClass: TClass;
    // Only valid as long as the model that handed out the plan exists.
    function GetConstructorMethod: TRttiMethod;
    // One registration for every parameter of the constructor, in order of declaration.
    function GetDependencies: TArray<IRegistration>;

    property ImplementationClass: TClass read GetImplementationClass;
    property ConstructorMethod: TRttiMethod read GetConstructorMethod;
    property Dependencies: TArray<IRegistration> read GetDependencies;
  end;

implementation

end.
