unit Collections4D.Container.Registration.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Collections4D.Container,
  Collections4D.Container.Interfaces,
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
    procedure CheckRegistration(const Registration: IRegistration; const Lifetime: TLifetime; const Name: string);

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Add_SameInterfaceAndName_RaisesRegistration;
    [Test]
    procedure Add_SameInterfaceOtherName_IsAccepted;
    [Test]
    procedure Add_NameInOtherCase_IsAccepted;
    [Test]
    procedure Add_InterfaceWithoutGuid_RaisesRegistration;
    [Test]
    procedure Add_ClassWithoutInterface_RaisesRegistration;
    [Test]
    procedure Add_ClassWithDescendantInterfaceOnly_RaisesRegistration;
    [Test]
    procedure Add_ClassInheritingInterface_IsAccepted;
    [Test]
    procedure Add_TwoInstantiations_AreSeparateServices;
    [Test]
    procedure Add_SameInstantiationAndName_RaisesRegistration;
    [Test]
    procedure Add_CopiedGuid_RaisesRegistration;
    [Test]
    procedure Add_ClassOfOtherInstantiation_RaisesRegistration;
    [Test]
    procedure Add_ClassWithCopiedGuidOnly_RaisesRegistration;
    [Test]
    [TestCase('Listed together', 'False')]
    [TestCase('Added by a descendant', 'True')]
    procedure Add_ClassWithTwoInstantiations_RaisesRegistration(const IsExtended: Boolean);
    [Test]
    [TestCase('From an ancestor', 'False')]
    [TestCase('Listed again', 'True')]
    procedure Add_InheritedInstantiation_IsAccepted(const IsRelisted: Boolean);
    [Test]
    procedure Add_NilFactory_RaisesRegistration;
    [Test]
    procedure Add_UninitializedBuilder_RaisesRegistration;
    [Test]
    procedure Add_Class_KeepsDetails;
    [Test]
    procedure Add_Factory_KeepsDetails;
    [Test]
    procedure Factory_Invoked_ReturnsCountedReference;
    [Test]
    procedure GetRegistrations_LaterAdd_LeavesResultUnchanged;
    [Test]
    procedure Add_ManyThreads_KeepsEveryRegistration;
    [Test]
    procedure Add_SameNamesFromManyThreads_AcceptsEachOnce;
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

procedure TContainerRegistrationTests.Add_SameInterfaceAndName_RaisesRegistration;
begin
  FBuilder.AddTransient<IGreeter, TGreeter>(PoliteName);

  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.AddSingleton<IGreeter>(CreateGreeter, PoliteName);
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.Contains(ErrorMessage, PoliteName);
end;

procedure TContainerRegistrationTests.Add_SameInterfaceOtherName_IsAccepted;
begin
  FBuilder.AddTransient<IGreeter, TGreeter>;
  FBuilder.AddTransient<IGreeter, TGreeter>('other');

  Assert.AreEqual<NativeInt>(2, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Add_NameInOtherCase_IsAccepted;
begin
  FBuilder.AddTransient<IGreeter, TGreeter>('csv');
  FBuilder.AddTransient<IGreeter, TGreeter>('CSV');

  Assert.AreEqual<NativeInt>(2, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Add_InterfaceWithoutGuid_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.AddTransient<IWithoutGuid, TWithoutGuid>;
    end);

  Assert.Contains(ErrorMessage, 'IWithoutGuid');
end;

procedure TContainerRegistrationTests.Add_ClassWithoutInterface_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.AddSingleton<IGreeter, TWithoutInterface>;
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.Contains(ErrorMessage, 'TWithoutInterface');
end;

procedure TContainerRegistrationTests.Add_ClassWithDescendantInterfaceOnly_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.AddScoped<IGreeter, TPoliteOnlyGreeter>;
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.Contains(ErrorMessage, 'TPoliteOnlyGreeter');
end;

procedure TContainerRegistrationTests.Add_ClassInheritingInterface_IsAccepted;
begin
  FBuilder.AddTransient<IGreeter, TInheritedGreeter>;

  Assert.AreEqual<NativeInt>(1, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Add_TwoInstantiations_AreSeparateServices;
begin
  FBuilder.AddTransient<IStore<TCustomer>, TCustomerStore>;
  FBuilder.AddTransient<IStore<TInvoice>, TInvoiceStore>;

  Assert.AreEqual<NativeInt>(2, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Add_SameInstantiationAndName_RaisesRegistration;
begin
  FBuilder.AddTransient<IStore<TInvoice>, TInvoiceStore>(PoliteName);

  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.AddSingleton<IStore<TInvoice>, TInheritedInvoiceStore>(PoliteName);
    end);

  Assert.Contains(ErrorMessage, 'already registered');
  Assert.Contains(ErrorMessage, InvoiceArgument);
end;

procedure TContainerRegistrationTests.Add_CopiedGuid_RaisesRegistration;
begin
  FBuilder.AddTransient<IGreeter, TGreeter>;

  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.AddTransient<ICopiedGreeter, TCopiedGreeter>(PoliteName);
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.Contains(ErrorMessage, 'ICopiedGreeter');
  Assert.AreEqual<NativeInt>(1, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Add_ClassOfOtherInstantiation_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.AddTransient<IStore<TCustomer>, TInvoiceStore>;
    end);

  Assert.Contains(ErrorMessage, NotImplementedHint);
  Assert.Contains(ErrorMessage, CustomerArgument);
end;

procedure TContainerRegistrationTests.Add_ClassWithCopiedGuidOnly_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      FBuilder.AddTransient<IGreeter, TCopiedGreeter>;
    end);

  Assert.Contains(ErrorMessage, NotImplementedHint);
end;

procedure TContainerRegistrationTests.Add_ClassWithTwoInstantiations_RaisesRegistration(const IsExtended: Boolean);
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      if IsExtended then
      begin
        FBuilder.AddTransient<IStore<TInvoice>, TExtendedInvoiceStore>;
      end
      else
      begin
        FBuilder.AddTransient<IStore<TInvoice>, TDoubleStore>;
      end;
    end);

  Assert.Contains(ErrorMessage, 'cannot tell them apart');
  Assert.Contains(ErrorMessage, CustomerArgument);
  Assert.Contains(ErrorMessage, InvoiceArgument);
end;

procedure TContainerRegistrationTests.Add_InheritedInstantiation_IsAccepted(const IsRelisted: Boolean);
begin
  if IsRelisted then
  begin
    FBuilder.AddTransient<IStore<TInvoice>, TRelistingInvoiceStore>;
  end
  else
  begin
    FBuilder.AddTransient<IStore<TInvoice>, TInheritedInvoiceStore>;
  end;

  Assert.AreEqual<NativeInt>(1, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Add_NilFactory_RaisesRegistration;
begin
  const ErrorMessage = CaptureRegistrationError(
    procedure
    begin
      var Factory: TFunc<TResolver, IGreeter> := nil;
      FBuilder.AddTransient<IGreeter>(Factory);
    end);

  Assert.Contains(ErrorMessage, GreeterTypeName);
  Assert.AreEqual<NativeInt>(0, Length(FBuilder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Add_UninitializedBuilder_RaisesRegistration;
begin
  const ClassError = CaptureRegistrationError(
    procedure
    begin
      const Builder = Default(TContainerBuilder);
      Builder.AddTransient<IGreeter, TGreeter>;
    end);
  const FactoryError = CaptureRegistrationError(
    procedure
    begin
      const Builder = Default(TContainerBuilder);
      Builder.AddScoped<IGreeter>(CreateGreeter);
    end);

  Assert.Contains(ClassError, GreeterTypeName);
  Assert.Contains(FactoryError, GreeterTypeName);
end;

procedure TContainerRegistrationTests.Add_Class_KeepsDetails;
begin
  FBuilder.AddTransient<IGreeter, TGreeter>(TransientName);
  FBuilder.AddSingleton<IGreeter, TGreeter>(SingletonName);
  FBuilder.AddScoped<IGreeter, TGreeter>(ScopedName);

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

procedure TContainerRegistrationTests.Add_Factory_KeepsDetails;
begin
  FBuilder.AddTransient<IGreeter>(CreateGreeter, TransientName);
  FBuilder.AddSingleton<IGreeter>(CreateGreeter, SingletonName);
  FBuilder.AddScoped<IGreeter>(CreateGreeter, ScopedName);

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
  FBuilder.AddTransient<IGreeter>(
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

procedure TContainerRegistrationTests.GetRegistrations_LaterAdd_LeavesResultUnchanged;
begin
  FBuilder.AddTransient<IGreeter, TGreeter>;
  const Registrations = FBuilder.Registry.GetRegistrations;

  FBuilder.AddTransient<IGreeter, TGreeter>('later');

  Assert.AreEqual<NativeInt>(1, Length(Registrations));
end;

procedure TContainerRegistrationTests.Add_ManyThreads_KeepsEveryRegistration;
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
        Builder.AddTransient<IGreeter, TGreeter>(Name);
      end;
    end);

  Assert.AreEqual<NativeInt>(ThreadCount * NamesPerThread, Length(Builder.Registry.GetRegistrations));
end;

procedure TContainerRegistrationTests.Add_SameNamesFromManyThreads_AcceptsEachOnce;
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
          Builder.AddTransient<IGreeter, TGreeter>(Number.ToString);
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

procedure TContainerRegistrationTests.CheckRegistration(const Registration: IRegistration; const Lifetime: TLifetime; const Name: string);
begin
  const GreeterType: PTypeInfo = TypeInfo(IGreeter);

  Assert.IsTrue(Registration.InterfaceType = GreeterType);
  Assert.IsTrue(IsEqualGUID(IGreeter, Registration.Guid));
  Assert.AreEqual(Name, Registration.Name);
  Assert.AreEqual<TLifetime>(Lifetime, Registration.Lifetime);
end;

end.
