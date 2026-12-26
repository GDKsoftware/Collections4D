unit Collections4D.Container.Scope.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Collections4D.Container,
  Collections4D.Container.TestTypes;

type
  [TestFixture]
  [Category('Collections4D.Container.Scope')]
  TContainerScopeTests = class
  private
    FBuilder: TContainerBuilder;
    FContainer: TContainer;
    FScope: TContainerScope;

    // Empty when the action raises nothing; other exception classes pass through.
    function CaptureResolveError(const Action: TProc): string;
    function CreateReportFromConnection(Resolver: TResolver): IReport;
    // Separate methods, so that no temporary reference of the test keeps an instance alive.
    procedure BuildWithScopedLeaves;
    procedure BuildWithSingletonLeaves;
    procedure LinkNamedLeaf(const Name: string; const IsScoped: Boolean);
    procedure ResolveLeavesInScope;
    procedure ResolveLeavesInContainer;

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Scope_SameScope_SharesInstance;
    [Test]
    procedure Scope_OtherScope_OtherInstance;
    [Test]
    procedure Scope_Singleton_SameAsFromContainer;
    [Test]
    procedure Scope_ScopedUsingSingleton_IsCreated;
    [Test]
    procedure Scope_Transient_GetsScopedDependency;
    [Test]
    procedure Scope_Unknown_RaisesAndTryResolveReturnsFalse;
    [Test]
    procedure Scope_Uninitialized_RaisesResolve;

    [Test]
    procedure Resolve_ScopedOutsideScope_RaisesResolve;
    [Test]
    procedure Resolve_SingletonFactoryNeedsScoped_Raises;

    [Test]
    procedure Scope_Released_ReleasesInReverseOrder;
    [Test]
    procedure Container_Released_ReleasesInReverseOrder;
    [Test]
    procedure Scope_OutlivesContainerVariable_StillResolves;

    [Test]
    procedure Scope_ScopedManyThreads_CreatedOnce;
    [Test]
    procedure Scope_TwoScopesManyThreads_ShareOneSingleton;
  end;

implementation

uses
  Collections4D.Container.Exceptions,
  Collections4D.TestThreads;

const
  FirstName   = 'first';
  SecondName  = 'second';
  ThirdName   = 'third';
  ThreadCount = 16;
  ReverseLog  = 'third,second,first';

{ TContainerScopeTests }

procedure TContainerScopeTests.Setup;
begin
  TDestructionLog.Clear;
  TSlowLeaf.ResetCount;
  FBuilder := TContainerBuilder.New;
end;

procedure TContainerScopeTests.TearDown;
begin
  FScope := Default(TContainerScope);
  FContainer := Default(TContainer);
  FBuilder := Default(TContainerBuilder);
  TDestructionLog.Clear;
end;

procedure TContainerScopeTests.Scope_SameScope_SharesInstance;
begin
  FBuilder.Link<ILeaf, TLeaf>.AsScoped;
  FContainer := FBuilder.Build;
  FScope := FContainer.CreateScope;

  const First = FScope.Resolve<ILeaf>;
  const Second = FScope.Resolve<ILeaf>;

  Assert.IsTrue(First = Second);
end;

procedure TContainerScopeTests.Scope_OtherScope_OtherInstance;
begin
  FBuilder.Link<ILeaf, TLeaf>.AsScoped;
  FContainer := FBuilder.Build;
  const FirstScope = FContainer.CreateScope;
  const SecondScope = FContainer.CreateScope;

  const First = FirstScope.Resolve<ILeaf>;
  const Second = SecondScope.Resolve<ILeaf>;

  Assert.IsTrue(First <> Second);
end;

procedure TContainerScopeTests.Scope_Singleton_SameAsFromContainer;
begin
  FBuilder.Link<ILeaf, TLeaf>.AsSingleton;
  FContainer := FBuilder.Build;
  FScope := FContainer.CreateScope;

  const FromScope = FScope.Resolve<ILeaf>;
  const FromContainer = FContainer.Resolve<ILeaf>;

  Assert.IsTrue(FromScope = FromContainer);
end;

procedure TContainerScopeTests.Scope_ScopedUsingSingleton_IsCreated;
begin
  FBuilder.Link<ILeaf, TLeaf>.AsSingleton;
  FBuilder.Link<IBranch, TBranch>.AsScoped;
  FContainer := FBuilder.Build;
  FScope := FContainer.CreateScope;

  const Branch = FScope.Resolve<IBranch>;

  Assert.IsTrue(Branch.Leaf = FContainer.Resolve<ILeaf>);
end;

procedure TContainerScopeTests.Scope_Transient_GetsScopedDependency;
begin
  FBuilder.Link<ILeaf, TLeaf>.AsScoped;
  FBuilder.Link<IBranch, TBranch>;
  FContainer := FBuilder.Build;
  FScope := FContainer.CreateScope;

  const Branch = FScope.Resolve<IBranch>;

  Assert.IsTrue(Branch.Leaf = FScope.Resolve<ILeaf>);
end;

procedure TContainerScopeTests.Scope_Unknown_RaisesAndTryResolveReturnsFalse;
begin
  FContainer := FBuilder.Build;
  FScope := FContainer.CreateScope;

  var Leaf: ILeaf;
  const Found = FScope.TryResolve<ILeaf>(Leaf);
  const ErrorMessage = CaptureResolveError(
    procedure
    begin
      FScope.Resolve<ILeaf>;
    end);

  Assert.IsFalse(Found);
  Assert.AreEqual('ILeaf (not registered)', ErrorMessage);
end;

procedure TContainerScopeTests.Scope_Uninitialized_RaisesResolve;
begin
  const ResolveError = CaptureResolveError(
    procedure
    begin
      FScope.Resolve<ILeaf>;
    end);
  const TryResolveError = CaptureResolveError(
    procedure
    begin
      var Leaf: ILeaf;
      FScope.TryResolve<ILeaf>(Leaf);
    end);

  Assert.Contains(ResolveError, 'CreateScope');
  Assert.Contains(TryResolveError, 'CreateScope');
end;

procedure TContainerScopeTests.Resolve_ScopedOutsideScope_RaisesResolve;
begin
  FBuilder.Link<IConnection, TConnection>.AsScoped;
  FBuilder.Link<IReport>(CreateReportFromConnection);
  FContainer := FBuilder.Build;

  const DirectError = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IConnection>;
    end);
  const NestedError = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IReport>;
    end);

  Assert.AreEqual('IConnection (scoped service outside a scope)', DirectError);
  Assert.AreEqual('IReport -> IConnection (scoped service outside a scope)', NestedError);
end;

procedure TContainerScopeTests.Resolve_SingletonFactoryNeedsScoped_Raises;
const
  Expected = 'IReport -> IConnection (scoped service in a singleton)';
begin
  FBuilder.Link<IConnection, TConnection>.AsScoped;
  FBuilder.Link<IReport>(CreateReportFromConnection).AsSingleton;
  FContainer := FBuilder.Build;
  FScope := FContainer.CreateScope;

  const ContainerError = CaptureResolveError(
    procedure
    begin
      FContainer.Resolve<IReport>;
    end);
  const ScopeError = CaptureResolveError(
    procedure
    begin
      FScope.Resolve<IReport>;
    end);

  Assert.AreEqual(Expected, ContainerError);
  Assert.AreEqual(Expected, ScopeError);
end;

procedure TContainerScopeTests.Scope_Released_ReleasesInReverseOrder;
begin
  BuildWithScopedLeaves;
  ResolveLeavesInScope;
  Assert.AreEqual('', TDestructionLog.Text);

  FScope := Default(TContainerScope);

  Assert.AreEqual(ReverseLog, TDestructionLog.Text);
end;

procedure TContainerScopeTests.Container_Released_ReleasesInReverseOrder;
begin
  BuildWithSingletonLeaves;
  ResolveLeavesInContainer;
  Assert.AreEqual('', TDestructionLog.Text);

  FContainer := Default(TContainer);

  Assert.AreEqual(ReverseLog, TDestructionLog.Text);
end;

procedure TContainerScopeTests.Scope_OutlivesContainerVariable_StillResolves;
begin
  BuildWithScopedLeaves;

  FContainer := Default(TContainer);
  const Leaf = FScope.Resolve<ILeaf>(SecondName);

  Assert.AreEqual(SecondName, Leaf.Name);
end;

procedure TContainerScopeTests.Scope_ScopedManyThreads_CreatedOnce;
begin
  FBuilder.Link<ILeaf, TSlowLeaf>.AsScoped;
  FContainer := FBuilder.Build;
  FScope := FContainer.CreateScope;
  const Scope = FScope;
  var Leaves: TArray<ILeaf>;
  SetLength(Leaves, ThreadCount);

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      Leaves[ThreadIndex] := Scope.Resolve<ILeaf>;
    end);

  Assert.AreEqual(1, TSlowLeaf.ConstructedCount);
  for var Leaf in Leaves do
  begin
    Assert.IsTrue(Leaf = Leaves[0]);
  end;
end;

procedure TContainerScopeTests.Scope_TwoScopesManyThreads_ShareOneSingleton;
begin
  FBuilder.Link<ILeaf, TSlowLeaf>.AsSingleton;
  FBuilder.Link<IBranch, TBranch>.AsScoped;
  FContainer := FBuilder.Build;
  const Scopes: TArray<TContainerScope> = [FContainer.CreateScope, FContainer.CreateScope];
  var Branches: TArray<IBranch>;
  SetLength(Branches, ThreadCount);

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      Branches[ThreadIndex] := Scopes[ThreadIndex mod 2].Resolve<IBranch>;
    end);

  Assert.AreEqual(1, TSlowLeaf.ConstructedCount);
  Assert.IsTrue(Branches[0] <> Branches[1]);
  for var Index: Integer := 0 to ThreadCount - 1 do
  begin
    Assert.IsTrue(Branches[Index] = Branches[Index mod 2]);
    Assert.IsTrue(Branches[Index].Leaf = Branches[0].Leaf);
  end;
end;

function TContainerScopeTests.CaptureResolveError(const Action: TProc): string;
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

function TContainerScopeTests.CreateReportFromConnection(Resolver: TResolver): IReport;
begin
  Resolver.Resolve<IConnection>;
  Result := TPlainReport.Create;
end;

procedure TContainerScopeTests.BuildWithScopedLeaves;
begin
  LinkNamedLeaf(FirstName, True);
  LinkNamedLeaf(SecondName, True);
  LinkNamedLeaf(ThirdName, True);
  FContainer := FBuilder.Build;
  FScope := FContainer.CreateScope;
end;

procedure TContainerScopeTests.BuildWithSingletonLeaves;
begin
  LinkNamedLeaf(FirstName, False);
  LinkNamedLeaf(SecondName, False);
  LinkNamedLeaf(ThirdName, False);
  FContainer := FBuilder.Build;
end;

procedure TContainerScopeTests.LinkNamedLeaf(const Name: string; const IsScoped: Boolean);
begin
  const LeafName = Name;
  const Factory: TFunc<TResolver, ILeaf> =
    function(Resolver: TResolver): ILeaf
    begin
      Result := TLeaf.CreateNamed(LeafName);
    end;

  if IsScoped then
  begin
    FBuilder.Link<ILeaf>(Factory, Name).AsScoped;
  end
  else
  begin
    FBuilder.Link<ILeaf>(Factory, Name).AsSingleton;
  end;
end;

procedure TContainerScopeTests.ResolveLeavesInScope;
begin
  FScope.Resolve<ILeaf>(FirstName);
  FScope.Resolve<ILeaf>(SecondName);
  FScope.Resolve<ILeaf>(ThirdName);
end;

procedure TContainerScopeTests.ResolveLeavesInContainer;
begin
  FContainer.Resolve<ILeaf>(FirstName);
  FContainer.Resolve<ILeaf>(SecondName);
  FContainer.Resolve<ILeaf>(ThirdName);
end;

end.
