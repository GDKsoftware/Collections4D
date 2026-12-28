unit Collections4D.Container.Registration.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Collections4D.Container,
  Collections4D.Container.Interfaces,
  Collections4D.Container.OtherTestTypes,
  Collections4D.Container.TestTypes;

type
  [TestFixture]
  [Category('Collections4D.Container.Registration')]
  TContainerRegistrationTests = class
  private
    FBuilder: TContainerBuilder;

    // Empty when the action raises nothing; other exception classes pass through.
    function CaptureRegistrationError(const Action: TProc): string;
    function CreateGreeter(Resolver: TResolver): IGreeter;
    function CreateSimpleGreeter: IGreeter;
    procedure SetLifetime(const Link: TServiceLink; const Lifetime: TLifetime);
    procedure CheckRegistration(const Registration: IRegistration; const Lifetime: TLifetime; const Name: string);

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Link_SameInterfaceAndName_RaisesRegistration;
    [Test]
    procedure Link_SameInterfaceOtherName_IsAccepted;
    [Test]
    procedure Link_NameInOtherCase_IsAccepted;
    [Test]
    procedure Link_InterfaceWithoutGuid_RaisesRegistration;
    [Test]
    procedure Link_ClassWithoutInterface_RaisesRegistration;
    [Test]
    procedure Link_ClassWithDescendantInterfaceOnly_RaisesRegistration;
    [Test]
    procedure Link_ClassInheritingInterface_IsAccepted;
    [Test]
    procedure Link_TwoInstantiations_AreSeparateServices;
    [Test]
    procedure Link_SameInstantiationAndName_RaisesRegistration;
    [Test]
    procedure Link_CopiedGuid_RaisesRegistration;
    [Test]
    procedure Link_ClassOfOtherInstantiation_RaisesRegistration;
    [Test]
    procedure Link_ClassWithCopiedGuidOnly_RaisesRegistration;
    [Test]
    [TestCase('Listed together', 'False')]
    [TestCase('Added by a descendant', 'True')]
    procedure Link_ClassWithTwoInstantiations_RaisesRegistration(const IsExtended: Boolean);
    [Test]
    [TestCase('From an ancestor', 'False')]
    [TestCase('Listed again', 'True')]
    procedure Link_InheritedInstantiation_IsAccepted(const IsRelisted: Boolean);
    [Test]
    procedure Link_NilFactory_RaisesRegistration;
    [Test]
    procedure Link_UninitializedBuilder_RaisesRegistration;
    [Test]
    procedure Link_Class_KeepsDetails;
    [Test]
    procedure Link_Factory_KeepsDetails;
    [Test]
    procedure Factory_Invoked_ReturnsCountedReference;
    [Test]
    procedure GetRegistrations_LaterLink_LeavesResultUnchanged;
    [Test]
    procedure Link_WithoutLifetime_IsTransient;
    [Test]
    [TestCase('Singleton then transient', 'Singleton,Transient')]
    [TestCase('Singleton then scoped', 'Singleton,Scoped')]
    [TestCase('Scoped then singleton', 'Scoped,Singleton')]
    [TestCase('Transient then singleton', 'Transient,Singleton')]
    procedure Link_LifetimeSetTwice_LastCallWins(const First: TLifetime; const Last: TLifetime);
    [Test]
    procedure Link_LifetimeSet_KeepsOrderOfRegistrations;
    [Test]
    procedure Link_LifetimeSet_LeavesEarlierRegistrationUnchanged;
    [Test]
    procedure Link_SimpleFactory_KeepsDetails;
    [Test]
    procedure Link_NilSimpleFactory_RaisesRegistration;
    [Test]
    [TestCase('Singleton', 'Singleton')]
    [TestCase('Scoped', 'Scoped')]
    [TestCase('Transient', 'Transient')]
    procedure ServiceLink_Uninitialized_RaisesRegistration(const Lifetime: TLifetime);
    [Test]
    procedure Link_ManyThreads_KeepsEveryRegistration;
    [Test]
    procedure Link_SameNamesFromManyThreads_AcceptsEachOnce;
    [Test]
    procedure Link_SameNameInOtherUnit_RaisesRegistration;
    [Test]
    procedure Link_ClassOfOtherUnit_RaisesRegistration;
    [Test]
    procedure Link_ClassWithTwoInterfacesOfOneGuid_RaisesRegistration;
  end;

implementation

uses
  System.TypInfo,
  Collections4D.Container.Exceptions,
  Collections4D.TestThreads;

const
  GreeterTypeName    = 'IGreeter';
  PoliteName         = 'polite';
  TransientName      = 'transient';
  SingletonName      = 'singleton';
  ScopedName         = 'scoped';
  NotImplementedHint = 'does not implement';
  CustomerArgument   = 'TCustomer>';
  InvoiceArgument    = 'TInvoice>';

{ TContainerRegistrationTests }

procedure TContainerRegistrationTests.Setup;
begin
  FBuilder := TContainerBuilder.New;
end;

procedure TContainerRegistrationTests.TearDown;
begin
  FBuilder := Default(TContainerBuilder);
end;

procedure TContainerRegistrationTests.Link_SameInterfaceAndName_RaisesRegistration;
begin
  FBuilder.Link<IGreeter, TGreeter>(PoliteName);

  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<IGreeter>(CreateGreeter, PoliteName).AsSingleton;
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.Contains(ErrorMessage, PoliteName);
end;

procedure TContainerRegistrationTests.Link_SameInterfaceOtherName_IsAccepted;
begin
  FBuilder.Link<IGreeter, TGreeter>;
  FBuilder.Link<IGreeter, TGreeter>('other');

  Assert.AreEqual<NativeInt>(2, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Link_NameInOtherCase_IsAccepted;
begin
  FBuilder.Link<IGreeter, TGreeter>('csv');
  FBuilder.Link<IGreeter, TGreeter>('CSV');

  Assert.AreEqual<NativeInt>(2, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Link_InterfaceWithoutGuid_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<IWithoutGuid, TWithoutGuid>;
    end);

  Assert.Contains(ErrorMessage, 'IWithoutGuid');
end;

procedure TContainerRegistrationTests.Link_ClassWithoutInterface_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<IGreeter, TWithoutInterface>.AsSingleton;
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.Contains(ErrorMessage, 'TWithoutInterface');
end;

procedure TContainerRegistrationTests.Link_ClassWithDescendantInterfaceOnly_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<IGreeter, TPoliteOnlyGreeter>.AsScoped;
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.Contains(ErrorMessage, 'TPoliteOnlyGreeter');
end;

procedure TContainerRegistrationTests.Link_ClassInheritingInterface_IsAccepted;
begin
  FBuilder.Link<IGreeter, TInheritedGreeter>;

  Assert.AreEqual<NativeInt>(1, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Link_TwoInstantiations_AreSeparateServices;
begin
  FBuilder.Link<IStore<TCustomer>, TCustomerStore>;
  FBuilder.Link<IStore<TInvoice>, TInvoiceStore>;

  Assert.AreEqual<NativeInt>(2, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Link_SameInstantiationAndName_RaisesRegistration;
begin
  FBuilder.Link<IStore<TInvoice>, TInvoiceStore>(PoliteName);

  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<IStore<TInvoice>, TInheritedInvoiceStore>(PoliteName).AsSingleton;
    end);

  Assert.Contains(ErrorMessage, 'already registered');
  Assert.Contains(ErrorMessage, InvoiceArgument);
end;

procedure TContainerRegistrationTests.Link_CopiedGuid_RaisesRegistration;
begin
  FBuilder.Link<IGreeter, TGreeter>;

  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<ICopiedGreeter, TCopiedGreeter>(PoliteName);
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.Contains(ErrorMessage, 'ICopiedGreeter');
  Assert.AreEqual<NativeInt>(1, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Link_ClassOfOtherInstantiation_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<IStore<TCustomer>, TInvoiceStore>;
    end);

  Assert.Contains(ErrorMessage, NotImplementedHint);
  Assert.Contains(ErrorMessage, CustomerArgument);
end;

procedure TContainerRegistrationTests.Link_ClassWithCopiedGuidOnly_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<IGreeter, TCopiedGreeter>;
    end);

  Assert.Contains(ErrorMessage, NotImplementedHint);
end;

procedure TContainerRegistrationTests.Link_ClassWithTwoInstantiations_RaisesRegistration(const IsExtended: Boolean);
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      if IsExtended then
      begin
        FBuilder.Link<IStore<TInvoice>, TExtendedInvoiceStore>;
      end
      else
      begin
        FBuilder.Link<IStore<TInvoice>, TDoubleStore>;
      end;
    end);

  Assert.Contains(ErrorMessage, 'cannot tell them apart');
  Assert.Contains(ErrorMessage, CustomerArgument);
  Assert.Contains(ErrorMessage, InvoiceArgument);
end;

procedure TContainerRegistrationTests.Link_InheritedInstantiation_IsAccepted(const IsRelisted: Boolean);
begin
  if IsRelisted then
  begin
    FBuilder.Link<IStore<TInvoice>, TRelistingInvoiceStore>;
  end
  else
  begin
    FBuilder.Link<IStore<TInvoice>, TInheritedInvoiceStore>;
  end;

  Assert.AreEqual<NativeInt>(1, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Link_NilFactory_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      var Factory: TFunc<TResolver, IGreeter> := nil;
      FBuilder.Link<IGreeter>(Factory);
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.AreEqual<NativeInt>(0, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Link_UninitializedBuilder_RaisesRegistration;
begin
  const ClassError = CaptureRegistrationError(
    procedure
    begin
      const Builder = Default(TContainerBuilder);
      Builder.Link<IGreeter, TGreeter>;
    end);
  const FactoryError = CaptureRegistrationError(
    procedure
    begin
      const Builder = Default(TContainerBuilder);
      Builder.Link<IGreeter>(CreateGreeter).AsScoped;
    end);

  Assert.Contains(ClassError, GreeterTypeName);
  Assert.Contains(FactoryError, GreeterTypeName);
end;

procedure TContainerRegistrationTests.Link_Class_KeepsDetails;
begin
  FBuilder.Link<IGreeter, TGreeter>(TransientName);
  FBuilder.Link<IGreeter, TGreeter>(SingletonName).AsSingleton;
  FBuilder.Link<IGreeter, TGreeter>(ScopedName).AsScoped;

  const Registrations = FBuilder.Registry.GetRegistrations;

  Assert.AreEqual<NativeInt>(3, Length(Registrations));
  CheckRegistration(Registrations[0], TLifetime.Transient, TransientName);
  CheckRegistration(Registrations[1], TLifetime.Singleton, SingletonName);
  CheckRegistration(Registrations[2], TLifetime.Scoped, ScopedName);
  for var Registration in Registrations do
  begin
    Assert.IsTrue(Registration.ImplementationClass = TGreeter);
    Assert.IsFalse(Assigned(Registration.Factory));
  end;
end;

procedure TContainerRegistrationTests.Link_Factory_KeepsDetails;
begin
  FBuilder.Link<IGreeter>(CreateGreeter, TransientName);
  FBuilder.Link<IGreeter>(CreateGreeter, SingletonName).AsSingleton;
  FBuilder.Link<IGreeter>(CreateGreeter, ScopedName).AsScoped;

  const Registrations = FBuilder.Registry.GetRegistrations;

  Assert.AreEqual<NativeInt>(3, Length(Registrations));
  CheckRegistration(Registrations[0], TLifetime.Transient, TransientName);
  CheckRegistration(Registrations[1], TLifetime.Singleton, SingletonName);
  CheckRegistration(Registrations[2], TLifetime.Scoped, ScopedName);
  for var Registration in Registrations do
  begin
    Assert.IsNull(Registration.ImplementationClass);
    Assert.IsTrue(Assigned(Registration.Factory));
  end;
end;

procedure TContainerRegistrationTests.Factory_Invoked_ReturnsCountedReference;
begin
  FBuilder.Link<IGreeter>(
    function(Resolver: TResolver): IGreeter
    begin
      Result := TGreeter.Create;
    end);
  const Registrations = FBuilder.Registry.GetRegistrations;
  const Factory = Registrations[0].Factory;
  const DestroyedBefore = TGreeter.DestroyedCount;

  var Service: IInterface := Factory(nil);
  var Greeter: IGreeter;
  const IsGreeter = Supports(Service, IGreeter, Greeter);

  Assert.IsTrue(IsGreeter);
  Assert.AreEqual('Hello', Greeter.Greet);
  Service := nil;
  Assert.AreEqual(DestroyedBefore, TGreeter.DestroyedCount);
  Greeter := nil;
  Assert.AreEqual(DestroyedBefore + 1, TGreeter.DestroyedCount);
end;

procedure TContainerRegistrationTests.GetRegistrations_LaterLink_LeavesResultUnchanged;
begin
  FBuilder.Link<IGreeter, TGreeter>;
  const Registrations = FBuilder.Registry.GetRegistrations;

  FBuilder.Link<IGreeter, TGreeter>('later');

  Assert.AreEqual<NativeInt>(1, Length(Registrations));
end;

procedure TContainerRegistrationTests.Link_WithoutLifetime_IsTransient;
begin
  FBuilder.Link<IGreeter, TGreeter>(TransientName);

  const Registrations = FBuilder.Registry.GetRegistrations;

  CheckRegistration(Registrations[0], TLifetime.Transient, TransientName);
end;

procedure TContainerRegistrationTests.Link_LifetimeSetTwice_LastCallWins(const First: TLifetime; const Last: TLifetime);
begin
  const Link = FBuilder.Link<IGreeter, TGreeter>(PoliteName);

  SetLifetime(Link, First);
  SetLifetime(Link, Last);

  const Registrations = FBuilder.Registry.GetRegistrations;
  Assert.AreEqual<NativeInt>(1, Length(Registrations));
  CheckRegistration(Registrations[0], Last, PoliteName);
end;

procedure TContainerRegistrationTests.Link_LifetimeSet_KeepsOrderOfRegistrations;
begin
  FBuilder.Link<IGreeter, TGreeter>(TransientName);
  const Link = FBuilder.Link<IGreeter>(CreateGreeter, SingletonName);
  FBuilder.Link<IGreeter, TGreeter>(ScopedName).AsScoped;

  Link.AsSingleton;

  const Registrations = FBuilder.Registry.GetRegistrations;
  Assert.AreEqual<NativeInt>(3, Length(Registrations));
  CheckRegistration(Registrations[0], TLifetime.Transient, TransientName);
  CheckRegistration(Registrations[1], TLifetime.Singleton, SingletonName);
  CheckRegistration(Registrations[2], TLifetime.Scoped, ScopedName);
  Assert.IsTrue(Assigned(Registrations[1].Factory));
  Assert.IsNull(Registrations[1].ImplementationClass);
end;

procedure TContainerRegistrationTests.Link_LifetimeSet_LeavesEarlierRegistrationUnchanged;
begin
  const Link = FBuilder.Link<IGreeter, TGreeter>;
  const Registrations = FBuilder.Registry.GetRegistrations;

  Link.AsSingleton;

  Assert.AreEqual<TLifetime>(TLifetime.Transient, Registrations[0].Lifetime);
end;

procedure TContainerRegistrationTests.Link_SimpleFactory_KeepsDetails;
begin
  FBuilder.Link<IGreeter>(CreateSimpleGreeter, TransientName);
  FBuilder.Link<IGreeter>(
    function: IGreeter
    begin
      Result := TGreeter.Create;
    end,
    SingletonName).AsSingleton;

  const Registrations = FBuilder.Registry.GetRegistrations;

  Assert.AreEqual<NativeInt>(2, Length(Registrations));
  CheckRegistration(Registrations[0], TLifetime.Transient, TransientName);
  CheckRegistration(Registrations[1], TLifetime.Singleton, SingletonName);
  for var Registration in Registrations do
  begin
    Assert.IsNull(Registration.ImplementationClass);
    Assert.IsTrue(Assigned(Registration.Factory));
  end;
end;

procedure TContainerRegistrationTests.Link_NilSimpleFactory_RaisesRegistration;
begin
  const ResolvingError = CaptureRegistrationError(
    procedure
    begin
      var Factory: TFunc<TResolver, IGreeter> := nil;
      FBuilder.Link<IGreeter>(Factory);
    end);
  const SimpleError = CaptureRegistrationError(
    procedure
    begin
      var Factory: TFunc<IGreeter> := nil;
      FBuilder.Link<IGreeter>(Factory);
    end);

  Assert.Contains(SimpleError, GreeterTypeName);
  Assert.AreEqual(ResolvingError, SimpleError);
  Assert.AreEqual<NativeInt>(0, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.ServiceLink_Uninitialized_RaisesRegistration(const Lifetime: TLifetime);
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      SetLifetime(Default(TServiceLink), Lifetime);
    end);

  Assert.Contains(ErrorMessage, 'TContainerBuilder.Link');
end;

procedure TContainerRegistrationTests.Link_ManyThreads_KeepsEveryRegistration;
const
  ThreadCount = 8;
  NamesPerThread = 100;
begin
  const Builder = FBuilder;

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Number := 0 to NamesPerThread - 1 do
      begin
        const Name = Format('%d-%d', [ThreadIndex, Number]);
        Builder.Link<IGreeter, TGreeter>(Name).AsSingleton;
      end;
    end);

  const Registrations = Builder.Registry.GetRegistrations;
  Assert.AreEqual<NativeInt>(ThreadCount * NamesPerThread, Length(Registrations));
  for var Registration in Registrations do
  begin
    Assert.AreEqual<TLifetime>(TLifetime.Singleton, Registration.Lifetime);
  end;
end;

procedure TContainerRegistrationTests.Link_SameNamesFromManyThreads_AcceptsEachOnce;
const
  ThreadCount = 8;
  NameCount = 100;
begin
  const Builder = FBuilder;
  var RejectedCount := 0;

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Number := 0 to NameCount - 1 do
      begin
        try
          Builder.Link<IGreeter, TGreeter>(Number.ToString);
        except
          on ERegistration do
          begin
            AtomicIncrement(RejectedCount);
          end;
        end;
      end;
    end);

  Assert.AreEqual<NativeInt>(NameCount, Length(Builder.Registry.GetRegistrations));
  Assert.AreEqual((ThreadCount - 1) * NameCount, RejectedCount);
end;

function TContainerRegistrationTests.CaptureRegistrationError(const Action: TProc): string;
begin
  Result := '';
  try
    Action;
  except
    on E: ERegistration do
    begin
      Result := E.Message;
    end;
  end;
end;

function TContainerRegistrationTests.CreateGreeter(Resolver: TResolver): IGreeter;
begin
  Result := TGreeter.Create;
end;

function TContainerRegistrationTests.CreateSimpleGreeter: IGreeter;
begin
  Result := TGreeter.Create;
end;

procedure TContainerRegistrationTests.SetLifetime(const Link: TServiceLink; const Lifetime: TLifetime);
begin
  case Lifetime of
    TLifetime.Transient : Link.AsTransient;
    TLifetime.Singleton : Link.AsSingleton;
    TLifetime.Scoped    : Link.AsScoped;
  else
    raise ENotSupportedException.CreateFmt(UnsupportedLifetimeMessage, [Ord(Lifetime)]);
  end;
end;

procedure TContainerRegistrationTests.CheckRegistration(const Registration: IRegistration; const Lifetime: TLifetime; const Name: string);
begin
  const GreeterType: PTypeInfo = TypeInfo(IGreeter);

  Assert.IsTrue(Registration.InterfaceType = GreeterType);
  Assert.IsTrue(IsEqualGUID(IGreeter, Registration.Guid));
  Assert.AreEqual(Name, Registration.Name);
  Assert.AreEqual<TLifetime>(Lifetime, Registration.Lifetime);
end;

procedure TContainerRegistrationTests.Link_SameNameInOtherUnit_RaisesRegistration;
begin
  FBuilder.Link<IGreeter, TGreeter>;

  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<Collections4D.Container.OtherTestTypes.IGreeter, TOtherUnitGreeter>(PoliteName);
    end);

  Assert.Contains(ErrorMessage, 'Collections4D.Container.TestTypes.IGreeter');
  Assert.Contains(ErrorMessage, 'Collections4D.Container.OtherTestTypes.IGreeter');
  Assert.AreEqual<NativeInt>(1, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Link_ClassOfOtherUnit_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<IGreeter, TOtherUnitGreeter>;
    end);

  Assert.Contains(ErrorMessage, NotImplementedHint);
end;

procedure TContainerRegistrationTests.Link_ClassWithTwoInterfacesOfOneGuid_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.Link<IGreeter, TDoubleGreeter>;
    end);

  Assert.Contains(ErrorMessage, 'share one GUID');
end;

end.
