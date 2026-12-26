unit Collections4D.UniqueSet.Tests;

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  Collections4D.Interfaces;

type
  [TestFixture]
  [Category('Collections4D.UniqueSet')]
  TUniqueSetTests = class
  private
    FDestroyedCount: Integer;

    function CreateSet(const Values: TArray<Integer>): ISet<Integer>;
    function CreateList(const Values: TArray<Integer>): IList<Integer>;
    // The values in ascending order, because a set has no order of its own.
    function Describe(const Values: IReadOnlyCollection<Integer>): string;
    function CreateIgnoreCaseSet: ISet<string>;
    // All elements count as the same element.
    function CreateSingleElementSet: ISet<IInterface>;
    // A separate method, so no temporary reference of the caller keeps the object alive.
    procedure AddProbe(const Values: ISet<IInterface>; const OnDestroy: TProc);

  public
    [Setup]
    procedure Setup;

    [Test]
    procedure Add_New_ReturnsTrue;
    [Test]
    procedure Add_Existing_ReturnsFalse;
    [Test]
    procedure Remove_Value_RemovesIt;
    [Test]
    procedure Clear_Values_EmptiesSet;
    [Test]
    procedure UnionWith_Other_HasAllValues;
    [Test]
    procedure IntersectWith_Other_KeepsSharedValues;
    [Test]
    procedure ExceptWith_Other_KeepsOwnValues;
    [Test]
    procedure IsSubsetOf_Other_ChecksOwnValues;
    [Test]
    procedure SetEquals_Other_ComparesContent;
    [Test]
    procedure SetEquals_DuplicatesInOther_IsTrue;
    [Test]
    procedure UnionWith_Itself_IsUnchanged;
    [Test]
    procedure IntersectWith_Itself_IsUnchanged;
    [Test]
    procedure ExceptWith_Itself_IsEmpty;
    [Test]
    procedure UnionWith_CrossedThreads_DoesNotDeadlock;
    [Test]
    procedure Add_ManyThreads_AddsEachValueOnce;
    [Test]
    procedure Add_OtherCase_KeepsStoredValue;
    [Test]
    procedure SetOperations_CaseInsensitiveComparer_UseOwnComparer;
    [Test]
    procedure Contains_Value_AgreesWithQuery;
    [Test]
    procedure ElementsLeaving_AreReleasedOutsideLock;
    [Test]
    procedure ForIn_RemoveInsideLoop_IteratesSnapshot;
    [Test]
    procedure AsReadOnly_LaterAdd_IsVisible;
    [Test]
    procedure RemoveAll_Matches_AreRemoved;
    [Test]
    procedure RemoveAll_ReplacedByEqualMeanwhile_KeepsNewValue;
    [Test]
    procedure ExtractAll_Values_EmptiesSet;
  end;

implementation

uses
  System.Generics.Defaults,
  Collections4D.Factory,
  Collections4D.TestThreads,
  Collections4D.TestObjects;

{ TUniqueSetTests }

procedure TUniqueSetTests.Setup;
begin
  FDestroyedCount := 0;
end;

function TUniqueSetTests.CreateSet(const Values: TArray<Integer>): ISet<Integer>;
begin
  Result := TCollections.NewSet<Integer>;
  for var Value in Values do
  begin
    Result.Add(Value);
  end;
end;

function TUniqueSetTests.CreateList(const Values: TArray<Integer>): IList<Integer>;
begin
  Result := TCollections.NewList<Integer>;
  Result.AddRange(Values);
end;

function TUniqueSetTests.Describe(const Values: IReadOnlyCollection<Integer>): string;
begin
  var Texts: TArray<string>;
  for var Value in Values.Query.Ordered do
  begin
    Texts := Texts + [IntToStr(Value)];
  end;
  Result := string.Join(',', Texts);
end;

function TUniqueSetTests.CreateIgnoreCaseSet: ISet<string>;
begin
  const IgnoreCase = TEqualityComparer<string>.Construct(
    function(const Left, Right: string): Boolean
    begin
      Result := SameText(Left, Right);
    end,
    function(const Value: string): Integer
    begin
      Result := Length(Value);
    end);
  Result := TCollections.NewSet<string>(IgnoreCase);
end;

function TUniqueSetTests.CreateSingleElementSet: ISet<IInterface>;
begin
  const AllEqual = TEqualityComparer<IInterface>.Construct(
    function(const Left, Right: IInterface): Boolean
    begin
      Result := True;
    end,
    function(const Value: IInterface): Integer
    begin
      Result := 0;
    end);
  Result := TCollections.NewSet<IInterface>(AllEqual);
end;

procedure TUniqueSetTests.AddProbe(const Values: ISet<IInterface>; const OnDestroy: TProc);
begin
  Values.Add(TTrackedObject.Create(@FDestroyedCount, OnDestroy));
end;

procedure TUniqueSetTests.Add_New_ReturnsTrue;
begin
  const Numbers = TCollections.NewSet<Integer>;

  Assert.IsTrue(Numbers.Add(1));
  Assert.IsTrue(Numbers.Add(2));
  Assert.AreEqual(2, Numbers.Count);
  Assert.IsTrue(Numbers.Contains(2));
  Assert.IsFalse(Numbers.Contains(3));
end;

procedure TUniqueSetTests.Add_Existing_ReturnsFalse;
begin
  const Numbers = CreateSet([1]);

  Assert.IsFalse(Numbers.Add(1));
  Assert.AreEqual(1, Numbers.Count);
end;

procedure TUniqueSetTests.Remove_Value_RemovesIt;
begin
  const Numbers = CreateSet([1, 2]);

  Assert.IsTrue(Numbers.Remove(1));
  Assert.IsFalse(Numbers.Remove(1));
  Assert.AreEqual('2', Describe(Numbers));
end;

procedure TUniqueSetTests.Clear_Values_EmptiesSet;
begin
  const Numbers = CreateSet([1, 2]);

  Numbers.Clear;

  Assert.IsTrue(Numbers.IsEmpty);
  Assert.IsTrue(Numbers.Add(1));
end;

procedure TUniqueSetTests.UnionWith_Other_HasAllValues;
begin
  const Numbers = CreateSet([1, 2, 3]);

  Numbers.UnionWith(CreateSet([2, 3, 4]));

  Assert.AreEqual('1,2,3,4', Describe(Numbers));
end;

procedure TUniqueSetTests.IntersectWith_Other_KeepsSharedValues;
begin
  const Numbers = CreateSet([1, 2, 3]);

  Numbers.IntersectWith(CreateSet([2, 3, 4]));

  Assert.AreEqual('2,3', Describe(Numbers));
end;

procedure TUniqueSetTests.ExceptWith_Other_KeepsOwnValues;
begin
  const Numbers = CreateSet([1, 2, 3]);

  Numbers.ExceptWith(CreateSet([2, 3, 4]));

  Assert.AreEqual('1', Describe(Numbers));
end;

procedure TUniqueSetTests.IsSubsetOf_Other_ChecksOwnValues;
begin
  const Numbers = CreateSet([1, 2, 3]);

  Assert.IsFalse(Numbers.IsSubsetOf(CreateSet([2, 3, 4])));
  Assert.IsTrue(Numbers.IsSubsetOf(CreateSet([1, 2, 3, 4])));
  Assert.IsTrue(Numbers.IsSubsetOf(Numbers));
  Assert.IsTrue(CreateSet([]).IsSubsetOf(Numbers));
end;

procedure TUniqueSetTests.SetEquals_Other_ComparesContent;
begin
  const Numbers = CreateSet([1, 2, 3]);

  Assert.IsFalse(Numbers.SetEquals(CreateSet([2, 3, 4])));
  Assert.IsFalse(Numbers.SetEquals(CreateSet([1, 2])));
  Assert.IsFalse(Numbers.SetEquals(CreateSet([1, 2, 3, 4])));
  Assert.IsTrue(Numbers.SetEquals(CreateSet([3, 2, 1])));
  Assert.IsTrue(Numbers.SetEquals(Numbers));
end;

procedure TUniqueSetTests.SetEquals_DuplicatesInOther_IsTrue;
begin
  const Numbers = CreateSet([1, 2, 3]);

  Assert.IsTrue(Numbers.SetEquals(CreateList([3, 1, 2, 2, 3])));
  Assert.IsFalse(Numbers.SetEquals(CreateList([1, 1, 2])));
end;

procedure TUniqueSetTests.UnionWith_Itself_IsUnchanged;
begin
  const Numbers = CreateSet([1, 2, 3]);

  Numbers.UnionWith(Numbers);

  Assert.AreEqual('1,2,3', Describe(Numbers));
end;

procedure TUniqueSetTests.IntersectWith_Itself_IsUnchanged;
begin
  const Numbers = CreateSet([1, 2, 3]);

  Numbers.IntersectWith(Numbers);

  Assert.AreEqual('1,2,3', Describe(Numbers));
end;

procedure TUniqueSetTests.ExceptWith_Itself_IsEmpty;
begin
  const Numbers = CreateSet([1, 2, 3]);

  Numbers.ExceptWith(Numbers);

  Assert.IsTrue(Numbers.IsEmpty);
end;

procedure TUniqueSetTests.UnionWith_CrossedThreads_DoesNotDeadlock;
const
  Repetitions = 1000;
begin
  const Left = CreateSet([1, 2]);
  const Right = CreateSet([3, 4]);

  TTestThreads.Run(2,
    procedure(ThreadIndex: Integer)
    begin
      const IsLeftThread = (ThreadIndex = 0);
      for var Repetition := 1 to Repetitions do
      begin
        if IsLeftThread then
        begin
          Left.UnionWith(Right);
        end
        else
        begin
          Right.UnionWith(Left);
        end;
      end;
    end);

  Assert.AreEqual('1,2,3,4', Describe(Left));
  Assert.AreEqual('1,2,3,4', Describe(Right));
end;

procedure TUniqueSetTests.Add_ManyThreads_AddsEachValueOnce;
const
  ThreadCount = 8;
  ValueCount = 5000;
begin
  const Numbers = TCollections.NewSet<Integer>;
  var Added := 0;

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Value := 0 to ValueCount - 1 do
      begin
        if Numbers.Add(Value) then
        begin
          AtomicIncrement(Added);
        end;
      end;
    end);

  Assert.AreEqual(ValueCount, Added);
  Assert.AreEqual(ValueCount, Numbers.Count);
end;

procedure TUniqueSetTests.Add_OtherCase_KeepsStoredValue;
begin
  const Names = CreateIgnoreCaseSet;
  Names.Add('Alpha');
  const Others = CreateIgnoreCaseSet;
  Others.Add('ALPHA');

  Assert.IsFalse(Names.Add('alpha'));
  Names.UnionWith(Others);

  Assert.AreEqual(1, Names.Count);
  Assert.AreEqual('Alpha', Names.ToArray[0], False);
end;

procedure TUniqueSetTests.SetOperations_CaseInsensitiveComparer_UseOwnComparer;
begin
  const Names = CreateIgnoreCaseSet;
  Names.Add('Alpha');
  Names.Add('Beta');
  // The other set tells the cases apart; only the comparer of the set itself counts.
  const Upper = TCollections.NewSet<string>;
  Upper.Add('ALPHA');
  Upper.Add('alpha');
  Upper.Add('BETA');

  Assert.IsTrue(Names.SetEquals(Upper));
  Assert.IsTrue(Names.IsSubsetOf(Upper));
  Names.IntersectWith(Upper);
  Assert.AreEqual(2, Names.Count);
  Names.ExceptWith(Upper);
  Assert.IsTrue(Names.IsEmpty);
end;

procedure TUniqueSetTests.Contains_Value_AgreesWithQuery;
begin
  const Names = CreateIgnoreCaseSet;
  Names.Add('Alpha');

  Assert.IsTrue(Names.Contains('aLPHA'));
  Assert.IsTrue(Names.Query.Contains('aLPHA'));
  Assert.IsFalse(Names.Contains('Beta'));
  Assert.IsFalse(Names.Query.Contains('Beta'));
  Assert.IsTrue(Names.Remove('ALPHA'));
  Assert.IsFalse(Names.Contains('Alpha'));
end;

procedure TUniqueSetTests.ElementsLeaving_AreReleasedOutsideLock;
begin
  const Values = CreateSingleElementSet;
  // Blocks, and so fails, when the releasing thread holds the lock of the set.
  const Probe: TProc =
    procedure
    begin
      TTestThreads.Run(1,
        procedure(ThreadIndex: Integer)
        begin
          Values.GetCount;
        end);
    end;
  const Other: IInterface = TInterfacedObject.Create;
  const Others = CreateSingleElementSet;
  Others.Add(Other);

  AddProbe(Values, Probe);
  Values.Remove(Other);
  Assert.AreEqual(1, FDestroyedCount);

  AddProbe(Values, Probe);
  Values.ExceptWith(Others);
  Assert.AreEqual(2, FDestroyedCount);

  AddProbe(Values, Probe);
  Values.IntersectWith(CreateSingleElementSet);
  Assert.AreEqual(3, FDestroyedCount);

  AddProbe(Values, Probe);
  Values.Clear;
  Assert.AreEqual(4, FDestroyedCount);
end;

procedure TUniqueSetTests.ForIn_RemoveInsideLoop_IteratesSnapshot;
begin
  const Numbers = CreateSet([1, 2, 3]);

  var Visits := 0;
  for var Number in Numbers do
  begin
    Numbers.Remove(Number);
    Inc(Visits);
  end;

  Assert.AreEqual(3, Visits);
  Assert.IsTrue(Numbers.IsEmpty);
end;

procedure TUniqueSetTests.AsReadOnly_LaterAdd_IsVisible;
begin
  var Numbers := CreateSet([1]);
  const View = Numbers.AsReadOnly;
  Numbers.Add(2);
  Numbers := nil;

  Assert.AreEqual(2, View.Count);
  Assert.IsFalse(View.IsEmpty);
  Assert.IsTrue(View.Contains(2));
  Assert.AreEqual(2, Integer(Length(View.ToArray)));
  Assert.AreEqual('1,2', Describe(View));
  var Sum := 0;
  for var Number in View do
  begin
    Sum := Sum + Number;
  end;
  Assert.AreEqual(3, Sum);
end;

procedure TUniqueSetTests.RemoveAll_Matches_AreRemoved;
begin
  const Numbers = TCollections.NewSet<Integer>;
  for var Number := 1 to 5 do
  begin
    Numbers.Add(Number);
  end;

  const RemovedCount = Numbers.RemoveAll(
    function(Number: Integer): Boolean
    begin
      Result := Odd(Number);
    end);

  Assert.AreEqual(3, RemovedCount);
  Assert.AreEqual(2, Numbers.Count);
  Assert.IsTrue(Numbers.Contains(4));
end;

procedure TUniqueSetTests.RemoveAll_ReplacedByEqualMeanwhile_KeepsNewValue;
begin
  const Names = TCollections.NewSet<string>(TIStringComparer.Ordinal);
  Names.Add('BOB');

  const RemovedCount = Names.RemoveAll(
    function(Name: string): Boolean
    begin
      Names.Remove('BOB');
      Names.Add('bob');
      Result := (Name = 'BOB');
    end);

  Assert.AreEqual(0, RemovedCount);
  Assert.AreEqual(1, Names.Count);
end;

procedure TUniqueSetTests.ExtractAll_Values_EmptiesSet;
begin
  const Numbers = TCollections.NewSet<Integer>;
  Numbers.Add(1);
  Numbers.Add(2);

  const Extracted = Numbers.ExtractAll;

  Assert.IsTrue(Numbers.IsEmpty);
  Assert.AreEqual<NativeInt>(2, Length(Extracted));
  Assert.IsTrue(Numbers.Add(1));
end;

end.
