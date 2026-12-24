unit Collections4D.Container;

interface

uses
  System.SysUtils,
  System.TypInfo,
  Collections4D.Container.Exceptions,
  Collections4D.Container.Interfaces,
  Collections4D.Container.Registration;

type
  // What a factory receives to get its own dependencies.
  TResolver = record
  private
    FResolver: IResolver;

  public
    constructor Create(const Resolver: IResolver);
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

    // The registrations without generics; nil when the builder was not obtained through New.
    property Registry: IContainerBuilder read FRegistry;
  end;

implementation

{ TResolver }

constructor TResolver.Create(const Resolver: IResolver);
begin
  FResolver := Resolver;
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
