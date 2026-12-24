unit Collections4D.Container.Interfaces;

interface

uses
  System.TypInfo;

type
  {$SCOPEDENUMS ON}
  TLifetime = (Transient, Singleton, Scoped);
  {$SCOPEDENUMS OFF}

  // What a factory gets its own dependencies from.
  IResolver = interface
    ['{3D8A6C14-9F27-4B5E-8C02-E1A7B4936D5F}']
  end;

  // A factory without the type of its service; the result refers to an object that supports the registered interface.
  TServiceFactory = reference to function(const Resolver: IResolver): IInterface;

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

  // Collects registrations; safe to share between threads.
  // A service is identified by the GUID of its interface together with the case-sensitive name.
  IContainerBuilder = interface
    ['{5B20E9C3-1D74-4A6F-BE58-0C9F3A27D841}']
    procedure AddClass(const InterfaceType: PTypeInfo; const ImplementationClass: TClass; const Lifetime: TLifetime; const Name: string);
    procedure AddFactory(const InterfaceType: PTypeInfo; const Factory: TServiceFactory; const Lifetime: TLifetime; const Name: string);

    // A copy in order of registration.
    function GetRegistrations: TArray<IRegistration>;
  end;

implementation

end.
