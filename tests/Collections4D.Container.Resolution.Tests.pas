unit Collections4D.Container.Resolution.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Collections4D.Container,
  Collections4D.Container.TestTypes;

type
  [TestFixture]
  [Category('Collections4D.Container.Resolution')]
  TContainerResolutionTests = class
  private
    FBuilder: TContainerBuilder;
    FContainer: TContainer;

    // Empty when the action raises nothing; other exception classes pass through.
    function CaptureResolveError(const Action: TProc): string;
    function CreateInvoiceStore(Resolver: TResolver): IStore<TInvoice>;
    function CreateDoubleStore(Resolver: TResolver): IStore<TInvoice>;
    function CreateOakBranch(Resolver: TResolver): IBranch;
    function CreateOakLeaf(Resolver: TResolver): ILeaf;
    function CreateConnectionFromReport(Resolver: TResolver): IConnection;
    function CreateReportFromConnection(Resolver: TResolver): IReport;
    function CreateNothing(Resolver: TResolver): IGreeter;
    function CreateOtherGreeter(Resolver: TResolver): IGreeter;
    function CreateBrokenLeaf(Resolver: TResolver): ILeaf;

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Resolve_Transient_NewInstanceEachTime;
    [Test]
    procedure Resolve_Singleton_SameInstance;
    [Test]
    procedure Resolve_Named_ReturnsNamedService;
    [Test]
    procedure Resolve_NameInOtherCase_IsUnknown;
    [Test]
    procedure Resolve_NestedDependencies_InjectsAll;
    [Test]
    procedure Resolve_NamedServiceThroughFactory_IsInjected;
    [Test]
    procedure Resolve_ClassInheritingConstructor_IsCreated;

    [Test]
    procedure Resolve_BothInstantiations_DeliversEachItsOwn;
    [Test]
    procedure Resolve_ConstructorWithBothInstantiations_InjectsEachItsOwn;
    [Test]
    procedure Resolve_OtherInstantiationOnly_IsNotRegistered;
    [Test]
    procedure Resolve_FactoryOfGenericInterface_DeliversResult;
    [Test]
    procedure Resolve_InstantiationFromAncestor_IsDelivered;
    [Test]
    procedure Resolve_FactoryResultWithTwoInstantiations_RaisesResolve;
    [Test]
    procedure Resolve_CopiedGuid_IsNotRegistered;

    [Test]
    procedure Resolve_Unknown_RaisesResolve;
    [Test]
    procedure TryResolve_Unknown_ReturnsFalse;
    [Test]
    procedure TryResolve_Registered_ReturnsService;
    [Test]
    procedure TryResolve_FactoryMissesDependency_Raises;
    [Test]
    procedure Resolve_MissingBehindFactories_ReportsFullPath;
    [Test]
    procedure Resolve_InterfaceWithoutGuid_IsNotRegistered;
    [Test]
    procedure Resolve_UninitializedContainer_RaisesResolve;
    [Test]
    procedure Resolve_UninitializedResolver_RaisesResolve;

    [Test]
    procedure Resolve_FactoryCycle_RaisesWithPath;
    [Test]
    procedure Resolve_CycleBehindService_ReportsOnlyTheCycle;
    [Test]
    procedure Resolve_FactoryReturnsNil_RaisesResolve;
    [Test]
    procedure Resolve_FactoryResultWithoutInterface_RaisesResolve;
    [Test]
    procedure Resolve_ClassNotProvidingInterface_FreesAndRaises;

    [Test]
    procedure Resolve_ConstructorRaises_PassesThrough;
    [Test]
    procedure Resolve_FactoryRaises_PassesThrough;
    [Test]
    procedure Resolve_SecondArgumentRaises_ReleasesTheFirst;
    [Test]
    procedure Resolve_SingletonConstructorRaises_RetriesNextTime;
    [Test]
    procedure Resolve_SingletonManyThreads_CreatedOnce;

    [Test]
    procedure Build_LaterRegistration_IsNotVisible;
  end;

implementation

uses
  Collections4D.Container.Exceptions,
  Collections4D.TestThreads;

const
  OakName              = 'oak';
  ThreadCount          = 16;
  ConnectionCycle      = 'IConnection -> IReport -> IConnection (circular)';
  BrokenFactoryMessage = 'The factory broke';
  BuildHint            = 'TContainerBuilder.Build';
  FactoryHint          = 'factory';

{ TContainerResolutionTests }

procedure TContainerResolutionTests.Setup;
begin
  TDestructionLog.Clear;
  TSlowLeaf.ResetCount;
  TBrittleLeaf.FailuresLeft := 0;
  FBuilder := TContainerBuilder.New;
end;

procedure TContainerResolutionTests.TearDown;
begin
  FContainer := Default(TContainer);
  FBuilder := Default(TContainerBuilder);
  TDestructionLog.Clear;
end;

procedure TContainerResolutionTests.Resolve_Transient_NewInstanceEachTime;
begin
  FBuilder.AddTransient<ILeaf, TLeaf>;
  FContainer := FBuilder.Build;

  const First = FContainer.Resolve<ILeaf>;
  const Second = FContainer.Resolve<ILeaf>;

  Assert.IsTrue(First <> Second);
  Assert.AreEqual(DefaultLeafName, First.Name);
end;

procedure TContainerResolutionTests.Resolve_Singleton_SameInstance;
begin
  FBuilder.AddSingleton<ILeaf, TLeaf>;
  FContainer := FBuilder.Build;

  const First = FContainer.Resolve<ILeaf>;
  const Second = FContainer.Resolve<ILeaf>;

  Assert.IsTrue(First = Second);
end;

procedure TContainerResolutionTests.Resolve_Named_ReturnsNamedService;
begin
  FBuilder.AddSingleton<ILeaf, TLeaf>;
  FBuilder.AddSingleton<ILeaf>(CreateOakLeaf, OakName);
  FContainer := FBuilder.Build;

  const Unnamed = FContainer.Resolve<ILeaf>;
  const Named = FContainer.Resolve<ILeaf>(OakName);

  Assert.AreEqual(DefaultLeafName, Unnamed.Name);
  Assert.AreEqual(OakName, Named.Name);
end;

procedure TContainerResolutionTests.Resolve_NameInOtherCase_IsUnknown;
begin
  FBuilder.AddSingleton<ILeaf>(CreateOakLeaf, OakName);
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<ILeaf>('Oak');
    end);

  Assert.AreEqual('ILeaf("Oak") (not registered)', ErrorMessage);
end;

procedure TContainerResolutionTests.Resolve_NestedDependencies_InjectsAll;
begin
  FBuilder.AddTransient<ILeaf, TLeaf>;
  FBuilder.AddTransient<IBranch, TBranch>;
  FBuilder.AddTransient<ITrunk, TTrunk>;
  FContainer := FBuilder.Build;

  const Trunk = FContainer.Resolve<ITrunk>;

  Assert.AreEqual(DefaultLeafName, Trunk.Branch.Leaf.Name);
end;

procedure TContainerResolutionTests.Resolve_NamedServiceThroughFactory_IsInjected;
begin
  FBuilder.AddSingleton<ILeaf>(CreateOakLeaf, OakName);
  FBuilder.AddTransient<IBranch>(CreateOakBranch);
  FContainer := FBuilder.Build;

  const Branch = FContainer.Resolve<IBranch>;

  Assert.AreEqual(OakName, Branch.Leaf.Name);
end;

procedure TContainerResolutionTests.Resolve_ClassInheritingConstructor_IsCreated;
begin
  FBuilder.AddTransient<IConnection, TConnection>;
  FBuilder.AddTransient<IOrderRepository, TInheritedRepository>;
  FContainer := FBuilder.Build;

  const Repository = FContainer.Resolve<IOrderRepository>;

  Assert.AreEqual('TInheritedRepository', (Repository as TObject).ClassName);
end;

procedure TContainerResolutionTests.Resolve_BothInstantiations_DeliversEachItsOwn;
begin
  FBuilder.AddSingleton<IStore<TCustomer>, TCustomerStore>;
  FBuilder.AddSingleton<IStore<TInvoice>, TInvoiceStore>;
  FContainer := FBuilder.Build;

  const Customers = FContainer.Resolve<IStore<TCustomer>>;
  const Invoices = FContainer.Resolve<IStore<TInvoice>>;

  Assert.AreEqual(CustomerContents, Customers.Contents);
  Assert.AreEqual(InvoiceContents, Invoices.Contents);
end;

procedure TContainerResolutionTests.Resolve_ConstructorWithBothInstantiations_InjectsEachItsOwn;
begin
  FBuilder.AddTransient<IStore<TCustomer>, TCustomerStore>;
  FBuilder.AddTransient<IStore<TInvoice>, TInvoiceStore>;
  FBuilder.AddTransient<IBilling, TBilling>;
  FContainer := FBuilder.Build;

  const Billing = FContainer.Resolve<IBilling>;

  const Expected = Format('%s,%s', [CustomerContents, InvoiceContents]);
  Assert.AreEqual(Expected, Billing.Contents);
end;

procedure TContainerResolutionTests.Resolve_OtherInstantiationOnly_IsNotRegistered;
begin
  FBuilder.AddSingleton<IStore<TCustomer>, TCustomerStore>;
  FContainer := FBuilder.Build;

  var Invoices: IStore<TInvoice>;
  const Found = FContainer.TryResolve<IStore<TInvoice>>(Invoices);
  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IStore<TInvoice>>;
    end);

  Assert.IsFalse(Found);
  Assert.AreEqual('IStore<Collections4D.Container.TestTypes.TInvoice> (not registered)', ErrorMessage);
end;

procedure TContainerResolutionTests.Resolve_FactoryOfGenericInterface_DeliversResult;
begin
  FBuilder.AddSingleton<IStore<TCustomer>, TCustomerStore>;
  FBuilder.AddTransient<IStore<TInvoice>>(CreateInvoiceStore);
  FContainer := FBuilder.Build;

  const Invoices = FContainer.Resolve<IStore<TInvoice>>;

  Assert.AreEqual(InvoiceContents, Invoices.Contents);
end;

procedure TContainerResolutionTests.Resolve_InstantiationFromAncestor_IsDelivered;
begin
  FBuilder.AddTransient<IStore<TInvoice>, TInheritedInvoiceStore>;
  FContainer := FBuilder.Build;

  const Invoices = FContainer.Resolve<IStore<TInvoice>>;

  Assert.AreEqual(InvoiceContents, Invoices.Contents);
end;

procedure TContainerResolutionTests.Resolve_FactoryResultWithTwoInstantiations_RaisesResolve;
begin
  FBuilder.AddTransient<IStore<TInvoice>>(CreateDoubleStore);
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IStore<TInvoice>>;
    end);

  Assert.Contains(ErrorMessage, 'does not support the interface');
end;

procedure TContainerResolutionTests.Resolve_CopiedGuid_IsNotRegistered;
begin
  FBuilder.AddTransient<IGreeter, TGreeter>;
  FContainer := FBuilder.Build;

  var Greeter: ICopiedGreeter;
  const Found = FContainer.TryResolve<ICopiedGreeter>(Greeter);

  Assert.IsFalse(Found);
end;

procedure TContainerResolutionTests.Resolve_Unknown_RaisesResolve;
begin
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<ILeaf>;
    end);

  Assert.AreEqual('ILeaf (not registered)', ErrorMessage);
end;

procedure TContainerResolutionTests.TryResolve_Unknown_ReturnsFalse;
begin
  FContainer := FBuilder.Build;

  var Leaf: ILeaf;
  const Found = FContainer.TryResolve<ILeaf>(Leaf);

  Assert.IsFalse(Found);
  Assert.IsNull(Leaf);
end;

procedure TContainerResolutionTests.TryResolve_Registered_ReturnsService;
begin
  FBuilder.AddTransient<ILeaf>(CreateOakLeaf, OakName);
  FContainer := FBuilder.Build;

  var Leaf: ILeaf;
  const Found = FContainer.TryResolve<ILeaf>(Leaf, OakName);

  Assert.IsTrue(Found);
  Assert.AreEqual(OakName, Leaf.Name);
end;

procedure TContainerResolutionTests.TryResolve_FactoryMissesDependency_Raises;
begin
  FBuilder.AddTransient<IReport>(CreateReportFromConnection);
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      var Report: IReport;
      FContainer.TryResolve<IReport>(Report);
    end);

  Assert.AreEqual('IReport -> IConnection (not registered)', ErrorMessage);
end;

procedure TContainerResolutionTests.Resolve_MissingBehindFactories_ReportsFullPath;
begin
  FBuilder.AddTransient<IOrderService, TOrderService>;
  FBuilder.AddSingleton<IOrderRepository>(
    function(Resolver: TResolver): IOrderRepository
    begin
      Resolver.Resolve<IReport>;
      Result := nil;
    end);
  FBuilder.AddTransient<IReport>(CreateReportFromConnection);
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IOrderService>;
    end);

  Assert.AreEqual('IOrderService -> IOrderRepository -> IReport -> IConnection (not registered)', ErrorMessage);
end;

procedure TContainerResolutionTests.Resolve_InterfaceWithoutGuid_IsNotRegistered;
begin
  FContainer := FBuilder.Build;

  var Service: IWithoutGuid;
  const Found = FContainer.TryResolve<IWithoutGuid>(Service);
  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IWithoutGuid>;
    end);

  Assert.IsFalse(Found);
  Assert.AreEqual('IWithoutGuid (not registered)', ErrorMessage);
end;

procedure TContainerResolutionTests.Resolve_UninitializedContainer_RaisesResolve;
begin
  const ResolveError = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<ILeaf>;
    end);
  const TryResolveError = CaptureResolveError(
    procedure
    begin
      var Leaf: ILeaf;
      FContainer.TryResolve<ILeaf>(Leaf);
    end);
  const ScopeError = CaptureResolveError(
    procedure
    begin
      FContainer.CreateScope;
    end);

  Assert.Contains(ResolveError, BuildHint);
  Assert.Contains(TryResolveError, BuildHint);
  Assert.Contains(ScopeError, BuildHint);
  Assert.IsNull(FContainer.Model);
end;

procedure TContainerResolutionTests.Resolve_UninitializedResolver_RaisesResolve;
begin
  const ResolveError = CaptureResolveError(
    procedure
    begin
      const Resolver = Default(TResolver);
      Resolver.Resolve<ILeaf>;
    end);
  const TryResolveError = CaptureResolveError(
    procedure
    begin
      const Resolver = Default(TResolver);
      var Leaf: ILeaf;
      Resolver.TryResolve<ILeaf>(Leaf);
    end);

  Assert.Contains(ResolveError, FactoryHint);
  Assert.Contains(TryResolveError, FactoryHint);
end;

procedure TContainerResolutionTests.Resolve_FactoryCycle_RaisesWithPath;
begin
  FBuilder.AddTransient<IConnection>(CreateConnectionFromReport);
  FBuilder.AddSingleton<IReport>(CreateReportFromConnection);
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IConnection>;
    end);

  Assert.AreEqual(ConnectionCycle, ErrorMessage);
end;

procedure TContainerResolutionTests.Resolve_CycleBehindService_ReportsOnlyTheCycle;
begin
  FBuilder.AddTransient<IOrderRepository, TOrderRepository>;
  FBuilder.AddTransient<IConnection>(CreateConnectionFromReport, '');
  FBuilder.AddTransient<IReport>(CreateReportFromConnection);
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IOrderRepository>;
    end);

  Assert.AreEqual(ConnectionCycle, ErrorMessage);
end;

procedure TContainerResolutionTests.Resolve_FactoryReturnsNil_RaisesResolve;
begin
  FBuilder.AddSingleton<IGreeter>(CreateNothing);
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IGreeter>;
    end);

  Assert.AreEqual('IGreeter (the factory returned nil)', ErrorMessage);
end;

procedure TContainerResolutionTests.Resolve_FactoryResultWithoutInterface_RaisesResolve;
begin
  FBuilder.AddTransient<IGreeter>(CreateOtherGreeter);
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IGreeter>;
    end);

  Assert.AreEqual('IGreeter (the factory result does not support the interface)', ErrorMessage);
end;

procedure TContainerResolutionTests.Resolve_ClassNotProvidingInterface_FreesAndRaises;
begin
  FBuilder.AddTransient<ILeaf, TEmptyDelegatingLeaf>;
  FContainer := FBuilder.Build;

  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<ILeaf>;
    end);

  Assert.AreEqual('ILeaf (class TEmptyDelegatingLeaf does not provide the interface)', ErrorMessage);
  Assert.AreEqual('delegating', TDestructionLog.Text);
end;

procedure TContainerResolutionTests.Resolve_ConstructorRaises_PassesThrough;
begin
  FBuilder.AddTransient<ILeaf, TBrittleLeaf>;
  FContainer := FBuilder.Build;
  TBrittleLeaf.FailuresLeft := 1;

  Assert.WillRaiseWithMessage(
    procedure
    begin
      FContainer.Resolve<ILeaf>;
    end,
    EBrokenConstructor,
    BrittleLeafMessage);
end;

procedure TContainerResolutionTests.Resolve_FactoryRaises_PassesThrough;
begin
  FBuilder.AddSingleton<ILeaf>(CreateBrokenLeaf);
  FContainer := FBuilder.Build;

  Assert.WillRaiseWithMessage(
    procedure
    begin
      var Leaf: ILeaf;
      FContainer.TryResolve<ILeaf>(Leaf);
    end,
    EBrokenConstructor,
    BrokenFactoryMessage);
end;

procedure TContainerResolutionTests.Resolve_SecondArgumentRaises_ReleasesTheFirst;
begin
  FBuilder.AddTransient<ILeaf, TLeaf>;
  FBuilder.AddTransient<IGreeter>(
    function(Resolver: TResolver): IGreeter
    begin
      raise EBrokenConstructor.Create('The greeter broke');
    end);
  FBuilder.AddTransient<IBranch, TTwoLeafBranch>;
  FContainer := FBuilder.Build;

  Assert.WillRaise(
    procedure
    begin
      FContainer.Resolve<IBranch>;
    end,
    EBrokenConstructor);
  Assert.AreEqual(DefaultLeafName, TDestructionLog.Text);
end;

procedure TContainerResolutionTests.Resolve_SingletonConstructorRaises_RetriesNextTime;
begin
  FBuilder.AddSingleton<ILeaf, TBrittleLeaf>;
  FContainer := FBuilder.Build;
  TBrittleLeaf.FailuresLeft := 1;

  Assert.WillRaise(
    procedure
    begin
      FContainer.Resolve<ILeaf>;
    end,
    EBrokenConstructor);
  const Leaf = FContainer.Resolve<ILeaf>;

  Assert.AreEqual(BrittleLeafName, Leaf.Name);
end;

procedure TContainerResolutionTests.Resolve_SingletonManyThreads_CreatedOnce;
begin
  FBuilder.AddSingleton<ILeaf, TSlowLeaf>;
  FContainer := FBuilder.Build;
  const Container = FContainer;
  var Leaves: TArray<ILeaf>;
  SetLength(Leaves, ThreadCount);

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      Leaves[ThreadIndex] := Container.Resolve<ILeaf>;
    end);

  Assert.AreEqual(1, TSlowLeaf.ConstructedCount);
  for var Leaf in Leaves do
  begin
    Assert.IsTrue(Leaf = Leaves[0]);
  end;
end;

procedure TContainerResolutionTests.Build_LaterRegistration_IsNotVisible;
begin
  FContainer := FBuilder.Build;
  FBuilder.AddTransient<ILeaf, TLeaf>;

  var Leaf: ILeaf;
  const Found = FContainer.TryResolve<ILeaf>(Leaf);

  Assert.IsFalse(Found);
end;

function TContainerResolutionTests.CaptureResolveError(const Action: TProc): string;
begin
  Result := '';
  try
    Action;
  except
    on E: EResolve do
    begin
      Result := E.Message;
    end;
  end;
end;

function TContainerResolutionTests.CreateInvoiceStore(Resolver: TResolver): IStore<TInvoice>;
begin
  Result := TInvoiceStore.Create;
end;

function TContainerResolutionTests.CreateDoubleStore(Resolver: TResolver): IStore<TInvoice>;
begin
  Result := TDoubleStore.Create;
end;

function TContainerResolutionTests.CreateOakBranch(Resolver: TResolver): IBranch;
begin
  const Leaf = Resolver.Resolve<ILeaf>(OakName);
  Result := TBranch.Create(Leaf);
end;

function TContainerResolutionTests.CreateOakLeaf(Resolver: TResolver): ILeaf;
begin
  Result := TLeaf.CreateNamed(OakName);
end;

function TContainerResolutionTests.CreateConnectionFromReport(Resolver: TResolver): IConnection;
begin
  Resolver.Resolve<IReport>;
  Result := TConnection.Create;
end;

function TContainerResolutionTests.CreateReportFromConnection(Resolver: TResolver): IReport;
begin
  Resolver.Resolve<IConnection>;
  Result := TPlainReport.Create;
end;

function TContainerResolutionTests.CreateNothing(Resolver: TResolver): IGreeter;
begin
  Result := nil;
end;

function TContainerResolutionTests.CreateOtherGreeter(Resolver: TResolver): IGreeter;
begin
  // Compiles because IPoliteGreeter inherits IGreeter, but the class lists only the descendant.
  const Greeter: IPoliteGreeter = TPoliteOnlyGreeter.Create;
  Result := Greeter;
end;

function TContainerResolutionTests.CreateBrokenLeaf(Resolver: TResolver): ILeaf;
begin
  raise EBrokenConstructor.Create(BrokenFactoryMessage);
end;

end.
