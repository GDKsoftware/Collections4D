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
  FBuilder.AddTransient<IConnection, TConnection>;
  const First = FBuilder.Build;

  FBuilder.AddTransient<IReport, TReport>;
  const Second = FBuilder.Build;

  Assert.AreEqual<NativeInt>(1, Length(First.Model.GetRegistrations));
  Assert.AreEqual<NativeInt>(2, Length(Second.Model.GetRegistrations));
end;

procedure TContainerValidationTests.Build_CompleteGraph_PlansEveryParameter;
begin
  FBuilder.AddTransient<IOrderService, TDiamondService>;
  FBuilder.AddTransient<IOrderRepository, TOrderRepository>;
  FBuilder.AddSingleton<IReport, TPlainReport>;
  FBuilder.AddTransient<IConnection, TConnection>;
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
  FBuilder.AddTransient<IConnection>(CreateConnection);
  const Container = FBuilder.Build;
  const Registrations = Container.Model.GetRegistrations;

  var Plan: IConstructionPlan;
  const HasPlan = Container.Model.TryGetPlan(Registrations[0], Plan);

  Assert.IsFalse(HasPlan);
end;

procedure TContainerValidationTests.Build_ClassWithoutConstructor_UsesTObject;
begin
  FBuilder.AddTransient<IConnection, TConnection>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.AreEqual('TObject', Plan.ConstructorMethod.Parent.Name);
  Assert.AreEqual<NativeInt>(0, Length(Plan.Dependencies));
end;

procedure TContainerValidationTests.Build_InheritedConstructor_IsUsed;
begin
  FBuilder.AddTransient<IOrderRepository, TInheritedRepository>;
  FBuilder.AddTransient<IConnection, TConnection>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.IsTrue(Plan.ImplementationClass = TInheritedRepository);
  Assert.AreEqual('TOrderRepository', Plan.ConstructorMethod.Parent.Name);
  Assert.AreEqual<NativeInt>(1, Length(Plan.Dependencies));
end;

procedure TContainerValidationTests.Build_TwoConstructors_ChoosesLargestKnown;
begin
  FBuilder.AddTransient<IOrderService, TGrowingService>;
  FBuilder.AddTransient<IConnection, TConnection>;
  FBuilder.AddTransient<IReport, TPlainReport>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.AreEqual<NativeInt>(2, Length(Plan.Dependencies));
  Assert.AreEqual<NativeInt>(2, Length(Plan.ConstructorMethod.GetParameters));
end;

procedure TContainerValidationTests.Build_PrivateConstructor_IsIgnored;
begin
  FBuilder.AddTransient<IOrderService, THiddenConstructorService>;
  FBuilder.AddTransient<IConnection, TConnection>;
  FBuilder.AddTransient<IReport, TPlainReport>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.AreEqual('Create', Plan.ConstructorMethod.Name);
  Assert.AreEqual<NativeInt>(1, Length(Plan.Dependencies));
end;

procedure TContainerValidationTests.Build_Diamond_IsAccepted;
begin
  FBuilder.AddSingleton<IOrderService, TDiamondService>;
  FBuilder.AddTransient<IOrderRepository, TOrderRepository>;
  FBuilder.AddTransient<IReport, TReport>;
  FBuilder.AddTransient<IConnection, TConnection>;

  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_BothInstantiations_PlansEachItsOwn;
begin
  FBuilder.AddTransient<IBilling, TBilling>;
  FBuilder.AddTransient<IStore<TCustomer>, TCustomerStore>;
  FBuilder.AddTransient<IStore<TInvoice>, TInvoiceStore>;

  const Container = FBuilder.Build;
  const Plan = GetPlan(Container, 0);
  const Dependencies = Plan.Dependencies;

  Assert.AreEqual<NativeInt>(2, Length(Dependencies));
  Assert.IsTrue(Dependencies[0].ImplementationClass = TCustomerStore);
  Assert.IsTrue(Dependencies[1].ImplementationClass = TInvoiceStore);
end;

procedure TContainerValidationTests.Build_OtherInstantiationOnly_IsMissing;
begin
  FBuilder.AddTransient<IBilling, TBilling>;
  FBuilder.AddTransient<IStore<TCustomer>, TCustomerStore>;

  CheckBuildError(['IBilling -> IStore<Collections4D.Container.TestTypes.TInvoice> (not registered)']);
end;

procedure TContainerValidationTests.Build_MissingDependency_ReportsPath;
begin
  FBuilder.AddTransient<IOrderService, TOrderService>;
  FBuilder.AddTransient<IOrderRepository, TOrderRepository>;

  CheckBuildError(['IOrderService -> IOrderRepository -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_MissingDependency_DoesNotFallBackToTObject;
begin
  FBuilder.AddTransient<IReport, TReport>;

  CheckBuildError(['IReport -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_MissingDependencyOfNamedService_ShowsName;
begin
  FBuilder.AddTransient<IReport, TReport>('csv');

  CheckBuildError(['IReport("csv") -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_DependencyOnlyRegisteredByName_IsMissing;
begin
  FBuilder.AddTransient<IReport, TReport>;
  FBuilder.AddTransient<IConnection, TConnection>('main');

  CheckBuildError(['IReport -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_ParameterWithoutGuid_IsMissing;
begin
  FBuilder.AddTransient<IOrderService, TWithoutGuidService>;

  CheckBuildError(['IOrderService -> IWithoutGuid (not registered)']);
end;

procedure TContainerValidationTests.Build_NoUsableConstructor_ReportsEveryParameterOfTheLargest;
begin
  FBuilder.AddTransient<IOrderService, TGrowingService>;

  CheckBuildError(['IOrderService -> IConnection (not registered)',
                   'IOrderService -> IReport (not registered)',
                   'IOrderService -> IScreen (not registered)']);
end;

procedure TContainerValidationTests.Build_NoUsableConstructorOfEqualSize_ReportsTheFirstDeclared;
begin
  FBuilder.AddTransient<IOrderService, TAmbiguousService>;

  CheckBuildError(['IOrderService -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_SameMissingParameterTwice_ReportsOnce;
begin
  FBuilder.AddTransient<IOrderService, TTwiceService>;

  CheckBuildError(['IOrderService -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_ProblemAlongTwoRoutes_ReportsOnce;
begin
  FBuilder.AddTransient<IScreen, TTwoRouteScreen>;
  FBuilder.AddTransient<IOrderService, TOrderService>;
  FBuilder.AddTransient<IOrderRepository, TOrderRepository>;

  CheckBuildError(['IScreen -> IOrderService -> IOrderRepository -> IConnection (not registered)']);
end;

procedure TContainerValidationTests.Build_AmbiguousConstructors_Raises;
begin
  FBuilder.AddTransient<IOrderService, TAmbiguousService>;
  FBuilder.AddTransient<IConnection, TConnection>;
  FBuilder.AddTransient<IReport, TPlainReport>;

  CheckBuildError(['TAmbiguousService (ambiguous constructors)']);
end;

procedure TContainerValidationTests.Build_TextParameter_IsNotAnInterface;
begin
  FBuilder.AddTransient<IOrderService, TTextService>;

  CheckBuildError(['TTextService.Create: parameter Name (string) is not an interface']);
end;

procedure TContainerValidationTests.Build_ClassRegisteredTwice_ReportsParameterOnce;
begin
  FBuilder.AddTransient<IOrderService, TTextScreen>;
  FBuilder.AddTransient<IScreen, TTextScreen>;

  CheckBuildError(['TTextScreen.Create: parameter Name (string) is not an interface']);
end;

procedure TContainerValidationTests.Build_VarParameter_IsNotAnInterface;
begin
  FBuilder.AddTransient<IOrderService, TVarService>;
  FBuilder.AddTransient<IConnection, TConnection>;

  CheckBuildError(['TVarService.Create: parameter Connection (IConnection) is not an interface']);
end;

procedure TContainerValidationTests.Build_OutParameter_IsNotAnInterface;
begin
  FBuilder.AddTransient<IOrderService, TOutService>;
  FBuilder.AddTransient<IConnection, TConnection>;

  CheckBuildError(['TOutService.Create: parameter Connection (IConnection) is not an interface']);
end;

procedure TContainerValidationTests.Build_ArrayParameter_IsNotAnInterface;
begin
  FBuilder.AddTransient<IOrderService, TArrayService>;
  FBuilder.AddTransient<IConnection, TConnection>;

  CheckBuildError(['TArrayService.Create: parameter Connections (IConnection) is not an interface']);
end;

procedure TContainerValidationTests.Build_UntypedParameter_IsNotAnInterface;
begin
  FBuilder.AddTransient<IOrderService, TUntypedService>;

  CheckBuildError(['TUntypedService.Create: parameter Buffer (untyped) is not an interface']);
end;

procedure TContainerValidationTests.Build_ConstructorWithoutTypeInfo_Raises;
begin
  FBuilder.AddTransient<IOrderService, TSparseService>;

  CheckBuildError(['TSparseService.Create: a parameter has no type information']);
end;

procedure TContainerValidationTests.Build_InheritedConstructorWithoutTypeInfo_NamesDeclaringClass;
begin
  FBuilder.AddTransient<IOrderService, TInheritedSparseService>;

  CheckBuildError(['TSparseService.Create: a parameter has no type information']);
end;

procedure TContainerValidationTests.Build_OtherMethodWithoutTypeInfo_IsAccepted;
begin
  FBuilder.AddTransient<IOrderService, TSparseReportingService>;

  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_UsableConstructorBesideOneWithoutTypeInfo_IsUsed;
begin
  FBuilder.AddTransient<IOrderService, TPartlySparseService>;
  FBuilder.AddTransient<IConnection, TConnection>;
  const Container = FBuilder.Build;

  const Plan = GetPlan(Container, 0);

  Assert.AreEqual<NativeInt>(1, Length(Plan.Dependencies));
end;

procedure TContainerValidationTests.Build_TwoErrors_ReportsBoth;
begin
  FBuilder.AddTransient<IReport, TReport>;
  FBuilder.AddTransient<IOrderService, TTextService>;

  CheckBuildError(['IReport -> IConnection (not registered)',
                   'TTextService.Create: parameter Name (string) is not an interface']);
end;

procedure TContainerValidationTests.Build_Cycle_ReportsPath;
begin
  FBuilder.AddTransient<IConnection, TReportingConnection>;
  FBuilder.AddTransient<IReport, TReport>;

  CheckBuildError(['IConnection -> IReport -> IConnection (circular)']);
end;

procedure TContainerValidationTests.Build_CycleBehindService_ReportsOnlyTheCycle;
begin
  FBuilder.AddTransient<IOrderService, TOrderService>;
  FBuilder.AddTransient<IOrderRepository, TOrderRepository>;
  FBuilder.AddTransient<IConnection, TReportingConnection>;
  FBuilder.AddTransient<IReport, TReport>;

  CheckBuildError(['IConnection -> IReport -> IConnection (circular)']);
end;

procedure TContainerValidationTests.Build_FactoryBreaksCycle_IsAccepted;
begin
  FBuilder.AddTransient<IConnection, TReportingConnection>;
  FBuilder.AddTransient<IReport>(CreateReport);

  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_ScopedInSingleton_Raises;
begin
  FBuilder.AddSingleton<IReport, TReport>;
  FBuilder.AddScoped<IConnection, TConnection>;

  CheckBuildError(['IReport -> IConnection (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_ScopedBehindTransients_ReportsFullPath;
begin
  FBuilder.AddSingleton<IScreen, TScreen>('main');
  FBuilder.AddTransient<IOrderService, TOrderService>;
  FBuilder.AddTransient<IOrderRepository, TOrderRepository>;
  FBuilder.AddScoped<IConnection, TConnection>;

  CheckBuildError(['IScreen("main") -> IOrderService -> IOrderRepository -> IConnection (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_ScopedAlongTwoRoutes_ReportsOnce;
begin
  FBuilder.AddSingleton<IOrderService, TDiamondService>;
  FBuilder.AddTransient<IOrderRepository, TOrderRepository>;
  FBuilder.AddTransient<IReport, TReport>;
  FBuilder.AddScoped<IConnection, TConnection>;

  CheckBuildError(['IOrderService -> IOrderRepository -> IConnection (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_ScopedBehindOtherSingleton_ReportsThatSingleton;
begin
  FBuilder.AddSingleton<IScreen, TScreen>;
  FBuilder.AddSingleton<IOrderService, TOrderService>;
  FBuilder.AddScoped<IOrderRepository, TOrderRepository>;
  FBuilder.AddTransient<IConnection, TConnection>;

  CheckBuildError(['IOrderService -> IOrderRepository (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_ScopedFactoryInSingleton_Raises;
begin
  FBuilder.AddSingleton<IReport, TReport>;
  FBuilder.AddScoped<IConnection>(CreateConnection);

  CheckBuildError(['IReport -> IConnection (scoped service in a singleton)']);
end;

procedure TContainerValidationTests.Build_FactoryEndsScopeSearch_IsAccepted;
begin
  FBuilder.AddSingleton<IOrderService, TDiamondService>;
  FBuilder.AddTransient<IOrderRepository, TOrderRepository>;
  FBuilder.AddTransient<IReport>(CreateReport);
  FBuilder.AddSingleton<IConnection>(CreateConnection);

  CheckBuildError([]);
end;

procedure TContainerValidationTests.Build_SingletonBeforeCycle_ReportsOnlyTheCycle;
begin
  FBuilder.AddSingleton<IOrderRepository, TOrderRepository>;
  FBuilder.AddTransient<IConnection, TReportingConnection>;
  FBuilder.AddTransient<IReport, TReport>;

  CheckBuildError(['IConnection -> IReport -> IConnection (circular)']);
end;

procedure TContainerValidationTests.Build_ScopedUsingSingleton_IsAccepted;
begin
  FBuilder.AddScoped<IReport, TReport>;
  FBuilder.AddSingleton<IConnection, TConnection>;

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
