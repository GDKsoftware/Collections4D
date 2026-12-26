unit Collections4D.Container.Validation.Tests;

interface

uses
  DUnitX.TestFramework,
  Collections4D.Container,
  Collections4D.Container.Interfaces,
  Collections4D.Container.TestTypes;

type
  [TestFixture]
  [Category('Collections4D.Container.Validation')]
  TContainerValidationTests = class
  private
    FBuilder: TContainerBuilder;

    function CreateConnection(Resolver: TResolver): IConnection;
    function CreateReport(Resolver: TResolver): IReport;
    // Empty when the build succeeds; other exception classes pass through.
    function CaptureBuildError: string;
    // The plan of the registration with this index; fails the test when it has none.
    function GetPlan(const Container: TContainer; const Index: Integer): IConstructionPlan;
    procedure CheckBuildError(const Lines: array of string);

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Build_EmptyBuilder_IsAccepted;
    [Test]
    procedure Build_UninitializedBuilder_RaisesContainerBuild;
    [Test]
    procedure Build_Twice_IsAccepted;
    [Test]
    procedure Build_CompleteGraph_PlansEveryParameter;
    [Test]
    procedure Build_Factory_HasNoPlan;
    [Test]
    procedure Build_ClassWithoutConstructor_UsesTObject;
    [Test]
    procedure Build_InheritedConstructor_IsUsed;
    [Test]
    procedure Build_TwoConstructors_ChoosesLargestKnown;
    [Test]
    procedure Build_PrivateConstructor_IsIgnored;
    [Test]
    procedure Build_Diamond_IsAccepted;

    [Test]
    procedure Build_BothInstantiations_PlansEachItsOwn;
    [Test]
    procedure Build_OtherInstantiationOnly_IsMissing;
    [Test]
    procedure Build_MissingDependency_ReportsPath;
    [Test]
    procedure Build_MissingDependency_DoesNotFallBackToTObject;
    [Test]
    procedure Build_MissingDependencyOfNamedService_ShowsName;
    [Test]
    procedure Build_DependencyOnlyRegisteredByName_IsMissing;
    [Test]
    procedure Build_ParameterWithoutGuid_IsMissing;
    [Test]
    procedure Build_NoUsableConstructor_ReportsEveryParameterOfTheLargest;
    [Test]
    procedure Build_NoUsableConstructorOfEqualSize_ReportsTheFirstDeclared;
    [Test]
    procedure Build_SameMissingParameterTwice_ReportsOnce;
    [Test]
    procedure Build_ProblemAlongTwoRoutes_ReportsOnce;
    [Test]
    procedure Build_AmbiguousConstructors_Raises;
    [Test]
    procedure Build_TextParameter_IsNotAnInterface;
    [Test]
    procedure Build_ClassRegisteredTwice_ReportsParameterOnce;
    [Test]
    procedure Build_VarParameter_IsNotAnInterface;
    [Test]
    procedure Build_OutParameter_IsNotAnInterface;
    [Test]
    procedure Build_ArrayParameter_IsNotAnInterface;
    [Test]
    procedure Build_UntypedParameter_IsNotAnInterface;
    [Test]
    procedure Build_ConstructorWithoutTypeInfo_Raises;
    [Test]
    procedure Build_InheritedConstructorWithoutTypeInfo_NamesDeclaringClass;
    [Test]
    procedure Build_OtherMethodWithoutTypeInfo_IsAccepted;
    [Test]
    procedure Build_UsableConstructorBesideOneWithoutTypeInfo_IsUsed;
    [Test]
    procedure Build_TwoErrors_ReportsBoth;

    [Test]
    procedure Build_Cycle_ReportsPath;
    [Test]
    procedure Build_CycleBehindService_ReportsOnlyTheCycle;
    [Test]
    procedure Build_FactoryBreaksCycle_IsAccepted;

    [Test]
    procedure Build_ScopedInSingleton_Raises;
    [Test]
    procedure Build_LifetimeSetLater_IsValidated;
    [Test]
    procedure Build_ScopedBehindTransients_ReportsFullPath;
    [Test]
    procedure Build_ScopedAlongTwoRoutes_ReportsOnce;
    [Test]
    procedure Build_ScopedBehindOtherSingleton_ReportsThatSingleton;
    [Test]
    procedure Build_ScopedFactoryInSingleton_Raises;
    [Test]
    procedure Build_FactoryEndsScopeSearch_IsAccepted;
    [Test]
    procedure Build_SingletonBeforeCycle_ReportsOnlyTheCycle;
    [Test]
    procedure Build_ScopedUsingSingleton_IsAccepted;
  end;

implementation

uses
  System.SysUtils,
  Collections4D.Container.Exceptions;

{ TContainerValidationTests }

procedure TContainerValidationTests.Setup;
begin
  FBuilder := TContainerBuilder.New;
end;

procedure TContainerValidationTests.TearDown;
begin
  FBuilder := Default(TContainerBuilder);
end;

procedure TContainerValidationTests.Build_EmptyBuilder_IsAccepted;
begin
  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_UninitializedBuilder_RaisesContainerBuild;
begin
  FBuilder := Default(TContainerBuilder);

  CheckBuildError(['Cannot build the container: the builder was not created with TContainerBuilder.New']);
end;

procedure TContainerValidationTests.Build_Twice_IsAccepted;
begin
  FBuilder.Link<IConnection, TConnection>;
  const First = FBuilder.Build;

  FBuilder.Link<IReport, TReport>;
  const Second = FBuilder.Build;

  Assert.AreEqual<NativeInt>(1, Length(First.Model.GetRegistrations));
  Assert.AreEqual<NativeInt>(2, Length(Second.Model.GetRegistrations));
end;

procedure TContainerValidationTests.Build_CompleteGraph_PlansEveryParameter;
begin
  FBuilder.Link<IOrderService, TDiamondService>;
  FBuilder.Link<IOrderRepository, TOrderRepository>;
  FBuilder.Link<IReport, TPlainReport>.AsSingleton;
  FBuilder.Link<IConnection, TConnection>;
  const Container = FBuilder.Build;
  const Registrations = Container.Model.GetRegistrations;

  const Plan = GetPlan(Container, 0);
  const Dependencies = Plan.Dependencies;

  Assert.IsTrue(Plan.ImplementationClass = TDiamondService);
  Assert.AreEqual('Create', Plan.ConstructorMethod.Name);
  Assert.AreEqual<NativeInt>(2, Length(Dependencies));
  Assert.IsTrue(Dependencies[0] = Registrations[1]);
  Assert.IsTrue(Dependencies[1] = Registrations[2]);
end;

procedure TContainerValidationTests.Build_Factory_HasNoPlan;
begin
  FBuilder.Link<IConnection>(CreateConnection);
  const Container = FBuilder.Build;
  const Registrations = Container.Model.GetRegistrations;

  var Plan: IConstructionPlan;
  const HasPlan = Container.Model.TryGetPlan(Registrations[0], Plan);

  Assert.IsFalse(HasPlan);
end;

procedure TContainerValidationTests.Build_ClassWithoutConstructor_UsesTObject;
begin
  FBuilder.Link<IConnection, TConnection>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.AreEqual('TObject', Plan.ConstructorMethod.Parent.Name);
  Assert.AreEqual<NativeInt>(0, Length(Plan.Dependencies));
end;

procedure TContainerValidationTests.Build_InheritedConstructor_IsUsed;
begin
  FBuilder.Link<IOrderRepository, TInheritedRepository>;
  FBuilder.Link<IConnection, TConnection>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.IsTrue(Plan.ImplementationClass = TInheritedRepository);
  Assert.AreEqual('TOrderRepository', Plan.ConstructorMethod.Parent.Name);
  Assert.AreEqual<NativeInt>(1, Length(Plan.Dependencies));
end;

procedure TContainerValidationTests.Build_TwoConstructors_ChoosesLargestKnown;
begin
  FBuilder.Link<IOrderService, TGrowingService>;
  FBuilder.Link<IConnection, TConnection>;
  FBuilder.Link<IReport, TPlainReport>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.AreEqual<NativeInt>(2, Length(Plan.Dependencies));
  Assert.AreEqual<NativeInt>(2, Length(Plan.ConstructorMethod.GetParameters));
end;

procedure TContainerValidationTests.Build_PrivateConstructor_IsIgnored;
begin
  FBuilder.Link<IOrderService, THiddenConstructorService>;
  FBuilder.Link<IConnection, TConnection>;
  FBuilder.Link<IReport, TPlainReport>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.AreEqual('Create', Plan.ConstructorMethod.Name);
  Assert.AreEqual<NativeInt>(1, Length(Plan.Dependencies));
end;

procedure TContainerValidationTests.Build_Diamond_IsAccepted;
begin
  FBuilder.Link<IOrderService, TDiamondService>.AsSingleton;
  FBuilder.Link<IOrderRepository, TOrderRepository>;
  FBuilder.Link<IReport, TReport>;
  FBuilder.Link<IConnection, TConnection>;

  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_BothInstantiations_PlansEachItsOwn;
begin
  FBuilder.Link<IBilling, TBilling>;
  FBuilder.Link<IStore<TCustomer>, TCustomerStore>;
  FBuilder.Link<IStore<TInvoice>, TInvoiceStore>;

  const Container = FBuilder.Build;
  const Plan = GetPlan(Container, 0);
  const Dependencies = Plan.Dependencies;

  Assert.AreEqual<NativeInt>(2, Length(Dependencies));
  Assert.IsTrue(Dependencies[0].ImplementationClass = TCustomerStore);
  Assert.IsTrue(Dependencies[1].ImplementationClass = TInvoiceStore);
end;

procedure TContainerValidationTests.Build_OtherInstantiationOnly_IsMissing;
begin
  FBuilder.Link<IBilling, TBilling>;
  FBuilder.Link<IStore<TCustomer>, TCustomerStore>;

  CheckBuildError(['IBilling -> IStore<Collections4D.Container.TestTypes.TInvoice> (not registered)']);
end;

procedure TContainerValidationTests.Build_MissingDependency_ReportsPath;
begin
  FBuilder.Link<IOrderService, TOrderService>;
  FBuilder.Link<IOrderRepository, TOrderRepository>;

  CheckBuildError(['IOrderService -> IOrderRepository -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_MissingDependency_DoesNotFallBackToTObject;
begin
  FBuilder.Link<IReport, TReport>;

  CheckBuildError(['IReport -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_MissingDependencyOfNamedService_ShowsName;
begin
  FBuilder.Link<IReport, TReport>('csv');

  CheckBuildError(['IReport("csv") -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_DependencyOnlyRegisteredByName_IsMissing;
begin
  FBuilder.Link<IReport, TReport>;
  FBuilder.Link<IConnection, TConnection>('main');

  CheckBuildError(['IReport -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_ParameterWithoutGuid_IsMissing;
begin
  FBuilder.Link<IOrderService, TWithoutGuidService>;

  CheckBuildError(['IOrderService -> IWithoutGuid (not registered)']);
end;

procedure TContainerValidationTests.Build_NoUsableConstructor_ReportsEveryParameterOfTheLargest;
begin
  FBuilder.Link<IOrderService, TGrowingService>;

  CheckBuildError(['IOrderService -> IConnection (not registered)',
                   'IOrderService -> IReport (not registered)',
                   'IOrderService -> IScreen (not registered)']);
end;

procedure TContainerValidationTests.Build_NoUsableConstructorOfEqualSize_ReportsTheFirstDeclared;
begin
  FBuilder.Link<IOrderService, TAmbiguousService>;

  CheckBuildError(['IOrderService -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_SameMissingParameterTwice_ReportsOnce;
begin
  FBuilder.Link<IOrderService, TTwiceService>;

  CheckBuildError(['IOrderService -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_ProblemAlongTwoRoutes_ReportsOnce;
begin
  FBuilder.Link<IScreen, TTwoRouteScreen>;
  FBuilder.Link<IOrderService, TOrderService>;
  FBuilder.Link<IOrderRepository, TOrderRepository>;

  CheckBuildError(['IScreen -> IOrderService -> IOrderRepository -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_AmbiguousConstructors_Raises;
begin
  FBuilder.Link<IOrderService, TAmbiguousService>;
  FBuilder.Link<IConnection, TConnection>;
  FBuilder.Link<IReport, TPlainReport>;

  CheckBuildError(['TAmbiguousService (ambiguous constructors)']);
end;

procedure TContainerValidationTests.Build_TextParameter_IsNotAnInterface;
begin
  FBuilder.Link<IOrderService, TTextService>;

  CheckBuildError(['TTextService.Create: parameter Name (string) is not an interface']);
end;

procedure TContainerValidationTests.Build_ClassRegisteredTwice_ReportsParameterOnce;
begin
  FBuilder.Link<IOrderService, TTextScreen>;
  FBuilder.Link<IScreen, TTextScreen>;

  CheckBuildError(['TTextScreen.Create: parameter Name (string) is not an interface']);
end;

procedure TContainerValidationTests.Build_VarParameter_IsNotAnInterface;
begin
  FBuilder.Link<IOrderService, TVarService>;
  FBuilder.Link<IConnection, TConnection>;

  CheckBuildError(['TVarService.Create: parameter Connection (IConnection) is not an interface']);
end;

procedure TContainerValidationTests.Build_OutParameter_IsNotAnInterface;
begin
  FBuilder.Link<IOrderService, TOutService>;
  FBuilder.Link<IConnection, TConnection>;

  CheckBuildError(['TOutService.Create: parameter Connection (IConnection) is not an interface']);
end;

procedure TContainerValidationTests.Build_ArrayParameter_IsNotAnInterface;
begin
  FBuilder.Link<IOrderService, TArrayService>;
  FBuilder.Link<IConnection, TConnection>;

  CheckBuildError(['TArrayService.Create: parameter Connections (IConnection) is not an interface']);
end;

procedure TContainerValidationTests.Build_UntypedParameter_IsNotAnInterface;
begin
  FBuilder.Link<IOrderService, TUntypedService>;

  CheckBuildError(['TUntypedService.Create: parameter Buffer (untyped) is not an interface']);
end;

procedure TContainerValidationTests.Build_ConstructorWithoutTypeInfo_Raises;
begin
  FBuilder.Link<IOrderService, TSparseService>;

  CheckBuildError(['TSparseService.Create: a parameter has no type information']);
end;

procedure TContainerValidationTests.Build_InheritedConstructorWithoutTypeInfo_NamesDeclaringClass;
begin
  FBuilder.Link<IOrderService, TInheritedSparseService>;

  CheckBuildError(['TSparseService.Create: a parameter has no type information']);
end;

procedure TContainerValidationTests.Build_OtherMethodWithoutTypeInfo_IsAccepted;
begin
  FBuilder.Link<IOrderService, TSparseReportingService>;

  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_UsableConstructorBesideOneWithoutTypeInfo_IsUsed;
begin
  FBuilder.Link<IOrderService, TPartlySparseService>;
  FBuilder.Link<IConnection, TConnection>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.AreEqual<NativeInt>(1, Length(Plan.Dependencies));
end;

procedure TContainerValidationTests.Build_TwoErrors_ReportsBoth;
begin
  FBuilder.Link<IReport, TReport>;
  FBuilder.Link<IOrderService, TTextService>;

  CheckBuildError(['IReport -> IConnection (not registered)',
                   'TTextService.Create: parameter Name (string) is not an interface']);
end;

procedure TContainerValidationTests.Build_Cycle_ReportsPath;
begin
  FBuilder.Link<IConnection, TReportingConnection>;
  FBuilder.Link<IReport, TReport>;

  CheckBuildError(['IConnection -> IReport -> IConnection (circular)']);
end;

procedure TContainerValidationTests.Build_CycleBehindService_ReportsOnlyTheCycle;
begin
  FBuilder.Link<IOrderService, TOrderService>;
  FBuilder.Link<IOrderRepository, TOrderRepository>;
  FBuilder.Link<IConnection, TReportingConnection>;
  FBuilder.Link<IReport, TReport>;

  CheckBuildError(['IConnection -> IReport -> IConnection (circular)']);
end;

procedure TContainerValidationTests.Build_FactoryBreaksCycle_IsAccepted;
begin
  FBuilder.Link<IConnection, TReportingConnection>;
  FBuilder.Link<IReport>(CreateReport);

  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_ScopedInSingleton_Raises;
begin
  FBuilder.Link<IReport, TReport>.AsSingleton;
  FBuilder.Link<IConnection, TConnection>.AsScoped;

  CheckBuildError(['IReport -> IConnection (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_LifetimeSetLater_IsValidated;
begin
  const ConnectionLink = FBuilder.Link<IConnection, TConnection>;
  FBuilder.Link<IReport, TReport>.AsSingleton;
  CheckBuildError([]);

  ConnectionLink.AsScoped;
  CheckBuildError(['IReport -> IConnection (scoped service in a singleton)']);

  ConnectionLink.AsTransient;
  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_ScopedBehindTransients_ReportsFullPath;
begin
  FBuilder.Link<IScreen, TScreen>('main').AsSingleton;
  FBuilder.Link<IOrderService, TOrderService>;
  FBuilder.Link<IOrderRepository, TOrderRepository>;
  FBuilder.Link<IConnection, TConnection>.AsScoped;

  CheckBuildError(['IScreen("main") -> IOrderService -> IOrderRepository -> IConnection (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_ScopedAlongTwoRoutes_ReportsOnce;
begin
  FBuilder.Link<IOrderService, TDiamondService>.AsSingleton;
  FBuilder.Link<IOrderRepository, TOrderRepository>;
  FBuilder.Link<IReport, TReport>;
  FBuilder.Link<IConnection, TConnection>.AsScoped;

  CheckBuildError(['IOrderService -> IOrderRepository -> IConnection (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_ScopedBehindOtherSingleton_ReportsThatSingleton;
begin
  FBuilder.Link<IScreen, TScreen>.AsSingleton;
  FBuilder.Link<IOrderService, TOrderService>.AsSingleton;
  FBuilder.Link<IOrderRepository, TOrderRepository>.AsScoped;
  FBuilder.Link<IConnection, TConnection>;

  CheckBuildError(['IOrderService -> IOrderRepository (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_ScopedFactoryInSingleton_Raises;
begin
  FBuilder.Link<IReport, TReport>.AsSingleton;
  FBuilder.Link<IConnection>(CreateConnection).AsScoped;

  CheckBuildError(['IReport -> IConnection (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_FactoryEndsScopeSearch_IsAccepted;
begin
  FBuilder.Link<IOrderService, TDiamondService>.AsSingleton;
  FBuilder.Link<IOrderRepository, TOrderRepository>;
  FBuilder.Link<IReport>(CreateReport);
  FBuilder.Link<IConnection>(CreateConnection).AsSingleton;

  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_SingletonBeforeCycle_ReportsOnlyTheCycle;
begin
  FBuilder.Link<IOrderRepository, TOrderRepository>.AsSingleton;
  FBuilder.Link<IConnection, TReportingConnection>;
  FBuilder.Link<IReport, TReport>;

  CheckBuildError(['IConnection -> IReport -> IConnection (circular)']);
end;

procedure TContainerValidationTests.Build_ScopedUsingSingleton_IsAccepted;
begin
  FBuilder.Link<IReport, TReport>.AsScoped;
  FBuilder.Link<IConnection, TConnection>.AsSingleton;

  CheckBuildError([]);
end;

function TContainerValidationTests.CreateConnection(Resolver: TResolver): IConnection;
begin
  Result := TConnection.Create;
end;

function TContainerValidationTests.CreateReport(Resolver: TResolver): IReport;
begin
  Result := TPlainReport.Create;
end;

function TContainerValidationTests.CaptureBuildError: string;
begin
  Result := '';
  try
    FBuilder.Build;
  except
    on E: EContainerBuild do
    begin
      Result := E.Message;
    end;
  end;
end;

function TContainerValidationTests.GetPlan(const Container: TContainer; const Index: Integer): IConstructionPlan;
begin
  const Registrations = Container.Model.GetRegistrations;
  const HasPlan = Container.Model.TryGetPlan(Registrations[Index], Result);

  Assert.IsTrue(HasPlan);
end;

procedure TContainerValidationTests.CheckBuildError(const Lines: array of string);
begin
  const Expected = string.Join(sLineBreak, Lines);

  Assert.AreEqual(Expected, CaptureBuildError);
end;

end.
