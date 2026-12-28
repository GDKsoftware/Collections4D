unit Collections4D.List.Tests;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  DUnitX.TestFramework,
  Collections4D.Interfaces;

type
  [TestFixture]
  [Category('Collections4D.List')]
  TListTests = class
  private
    FList: IList<Integer>;

    procedure AddNumbers;
    procedure AssertItems(const Expected: string; const Items: TArray<Integer>);
    // Separate methods: a comparer made next to a closure that captures it would keep itself alive.
    function CreateFailingOrder: IComparer<Integer>;
    function CreateChangingOrder: IComparer<Integer>;

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Add_Items_KeepsOrderAndCount;
    [Test]
    procedure Insert_AtEnds_ShiftsItems;
    [Test]
    procedure Delete_Middle_ShiftsItems;
    [Test]
    [TestCase('Negative', '-1')]
    [TestCase('Count', '3')]
    procedure Items_InvalidIndex_RaisesIndexOutOfRange(const Index: Integer);
    [Test]
    [TestCase('Negative', '-1')]
    [TestCase('BeyondCount', '4')]
    procedure Insert_InvalidIndex_RaisesIndexOutOfRange(const Index: Integer);
    [Test]
    procedure Items_Assign_ReplacesItem;
    [Test]
    procedure IndexOf_ReturnsFirstPositionOrMinusOne;
    [Test]
    procedure Remove_Value_RemovesFirstOccurrence;
    [Test]
    procedure Extract_Value_ReturnsAndRemovesIt;
    [Test]
    procedure Extract_AbsentValue_RaisesKeyNotFound;
    [Test]
    procedure Clear_RemovesAllItems;
    [Test]
    procedure Sort_Default_SortsAscending;
    [Test]
    procedure Sort_Comparer_UsesComparer;
    [Test]
    procedure Sort_NilComparer_SortsAscending;
    [Test]
    procedure Contains_PerElementType_FindsValue;
    [Test]
    procedure NewList_Comparer_IsUsedForSearching;
    [Test]
    procedure AddRange_OwnItems_DoublesList;
    [Test]
    procedure ForIn_RemoveInsideLoop_IteratesSnapshot;
    [Test]
    procedure ForEach_RemoveInsideLoop_IteratesSnapshot;
    [Test]
    procedure AsReadOnly_LaterAdd_IsVisible;
    [Test]
    procedure AsReadOnly_Reading_DelegatesToList;
    [Test]
    procedure AsReadOnly_ListReleased_KeepsListAlive;
    [Test]
    procedure AsReadOnly_CastToList_Fails;
    [Test]
    procedure Add_ManyThreads_LosesNothing;
    [Test]
    procedure RemoveAll_Matches_KeepsOrderOfOthers;
    [Test]
    procedure RemoveAll_NoMatch_ReturnsZero;
    [Test]
    procedure RemoveAll_ListChangedMeanwhile_KeepsAddedItems;
    [Test]
    procedure RemoveAll_CustomComparer_RemovesOnlyMatches;
    [Test]
    procedure RemoveAll_NaN_IsRemoved;
    [Test]
    procedure ExtractAll_Items_EmptiesList;
    [Test]
    procedure ExtractAll_ManyThreads_LosesNothing;
    [Test]
    procedure Sort_NaN_ComesFirst;
    [Test]
    procedure Sort_ComparerRaises_LeavesListUnchanged;
    [Test]
    procedure Sort_ComparerChangesList_RaisesCollectionChanged;
    [Test]
    procedure Sort_EqualOrder_KeepsOrder;
  end;

  [TestFixture]
  [Category('Collections4D.List')]
  TListOwnershipTests = class
  private
    FDestroyedCount: Integer;

    // A separate method, so no temporary reference of the caller keeps the object alive.
    procedure AddProbe(const List: IList<IInterface>; const OnDestroy: TProc);
    // Blocks, and so fails, when the calling thread holds the lock of the list.
    function CreateLockProbe(const Count: TFunc<Integer>): TProc;

  public
    [Setup]
    procedure Setup;

    [Test]
    procedure Remove_OwnedObject_FreesIt;
    [Test]
    procedure Remove_NotOwningList_KeepsObjectAlive;
    [Test]
    procedure Delete_OwnedObject_FreesIt;
    [Test]
    procedure Extract_OwnedObject_KeepsItAlive;
    [Test]
    procedure Clear_OwnedObjects_FreesThem;
    [Test]
    procedure Destroy_OwnedObjects_FreesThem;
    [Test]
    procedure SetItem_SameOwnedObject_DoesNotFree;
    [Test]
    procedure SetItem_OtherObject_FreesOld;
    [Test]
    procedure OwnedObjects_Leaving_AreFreedOutsideLock;
    [Test]
    procedure Interfaces_Leaving_AreReleasedOutsideLock;
    [Test]
    procedure RemoveAll_OwnedObjects_FreesOnlyMatches;
    [Test]
    procedure RemoveAll_Interfaces_AreReleasedOutsideLock;
    [Test]
    procedure ExtractAll_OwnedObjects_HandsThemOver;
    [Test]
    procedure SetItem_ManyThreadsOwned_FreesEachOnce;
    [Test]
    procedure RemoveAll_ItemRemovedMeanwhile_KeepsItAliveForPredicate;
    [Test]
    procedure RemoveAll_ObjectAddedMeanwhile_KeepsIt;
    [Test]
    procedure Extract_ItemInUseByOtherThread_WaitsForPredicate;
    [Test]
    procedure Clear_DestructorRaises_FreesOthers;
  end;

implementation

uses
  Collections4D.Exceptions,
  Collections4D.List,
  Collections4D.ReadOnly,
  Collections4D.Factory,
  Collections4D.TestThreads,
  Collections4D.TestObjects;

type
  TPosition = record
    Row: Integer;
    Column: Integer;

    constructor Create(const Row: Integer; const Column: Integer);
  end;

{ TPosition }

constructor TPosition.Create(const Row: Integer; const Column: Integer);
begin
  Self.Row    := Row;
  Self.Column := Column;
end;

{ TListTests }

procedure TListTests.Setup;
begin
  FList := TCollections.NewList<Integer>;
end;

procedure TListTests.TearDown;
begin
  FList := nil;
end;

procedure TListTests.AddNumbers;
begin
  FList.AddRange([1, 2, 3]);
end;

procedure TListTests.AssertItems(const Expected: string; const Items: TArray<Integer>);
begin
  var Texts: TArray<string>;
  SetLength(Texts, Length(Items));
  for var Index := 0 to High(Items) do
  begin
    Texts[Index] := Items[Index].ToString;
  end;

  const Actual = string.Join(',', Texts);
  Assert.AreEqual(Expected, Actual);
end;

procedure TListTests.Add_Items_KeepsOrderAndCount;
begin
  Assert.AreEqual(0, FList.Add(3));
  Assert.AreEqual(1, FList.Add(1));
  Assert.AreEqual(2, FList.Add(2));

  Assert.AreEqual(3, FList.Count);
  AssertItems('3,1,2', FList.ToArray);
end;

procedure TListTests.Insert_AtEnds_ShiftsItems;
begin
  AddNumbers;

  FList.Insert(0, 0);
  FList.Insert(FList.Count, 4);

  AssertItems('0,1,2,3,4', FList.ToArray);
end;

procedure TListTests.Delete_Middle_ShiftsItems;
begin
  AddNumbers;

  FList.Delete(1);

  AssertItems('1,3', FList.ToArray);
end;

procedure TListTests.Items_InvalidIndex_RaisesIndexOutOfRange(const Index: Integer);
begin
  AddNumbers;
  const List = FList;

  Assert.WillRaise(
    procedure
    begin
      List[Index];
    end,
    EIndexOutOfRange);
  Assert.WillRaise(
    procedure
    begin
      List[Index] := 9;
    end,
    EIndexOutOfRange);
  Assert.WillRaise(
    procedure
    begin
      List.Delete(Index);
    end,
    EIndexOutOfRange);
  AssertItems('1,2,3', FList.ToArray);
end;

procedure TListTests.Insert_InvalidIndex_RaisesIndexOutOfRange(const Index: Integer);
begin
  AddNumbers;
  const List = FList;

  Assert.WillRaise(
    procedure
    begin
      List.Insert(Index, 9);
    end,
    EIndexOutOfRange);
  AssertItems('1,2,3', FList.ToArray);
end;

procedure TListTests.Items_Assign_ReplacesItem;
begin
  AddNumbers;

  FList[1] := 9;

  Assert.AreEqual(9, FList[1]);
  AssertItems('1,9,3', FList.ToArray);
end;

procedure TListTests.IndexOf_ReturnsFirstPositionOrMinusOne;
begin
  FList.AddRange([1, 2, 2]);

  Assert.AreEqual(1, FList.IndexOf(2));
  Assert.AreEqual(-1, FList.IndexOf(3));
end;

procedure TListTests.Remove_Value_RemovesFirstOccurrence;
begin
  FList.AddRange([1, 2, 1]);

  Assert.IsTrue(FList.Remove(1));
  Assert.IsFalse(FList.Remove(5));
  AssertItems('2,1', FList.ToArray);
end;

procedure TListTests.Extract_Value_ReturnsAndRemovesIt;
begin
  AddNumbers;

  Assert.AreEqual(2, FList.Extract(2));
  AssertItems('1,3', FList.ToArray);
end;

procedure TListTests.Extract_AbsentValue_RaisesKeyNotFound;
begin
  const List = FList;

  Assert.WillRaise(
    procedure
    begin
      List.Extract(1);
    end,
    EKeyNotFound);
end;

procedure TListTests.Clear_RemovesAllItems;
begin
  AddNumbers;

  FList.Clear;

  Assert.IsTrue(FList.IsEmpty);
  FList.Add(4);
  AssertItems('4', FList.ToArray);
end;

procedure TListTests.Sort_Default_SortsAscending;
begin
  FList.AddRange([3, 1, 2]);

  FList.Sort;

  AssertItems('1,2,3', FList.ToArray);
end;

procedure TListTests.Sort_NilComparer_SortsAscending;
begin
  FList.AddRange([3, 1, 2]);
  const Comparer: IComparer<Integer> = nil;

  FList.Sort(Comparer);

  AssertItems('1,2,3', FList.ToArray);
end;

procedure TListTests.Sort_Comparer_UsesComparer;
begin
  FList.AddRange([1, 3, 2]);
  const Descending = TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      Result := Right - Left;
    end);

  FList.Sort(Descending);

  AssertItems('3,2,1', FList.ToArray);
end;

procedure TListTests.Contains_PerElementType_FindsValue;
begin
  FList.Add(7);
  Assert.IsTrue(FList.Contains(7));
  Assert.IsFalse(FList.Contains(8));

  const Texts = TCollections.NewList<string>;
  Texts.Add(Format('item %d', [1]));
  Assert.IsTrue(Texts.Contains('item 1'));
  Assert.IsFalse(Texts.Contains('item 2'));

  const Positions = TCollections.NewList<TPosition>;
  Positions.Add(TPosition.Create(1, 2));
  Assert.IsTrue(Positions.Contains(TPosition.Create(1, 2)));
  Assert.IsFalse(Positions.Contains(TPosition.Create(2, 1)));

  const Objects = TCollections.NewObjectList<TObject>;
  const Element = TObject.Create;
  Objects.Add(Element);
  Assert.IsTrue(Objects.Contains(Element));
  Assert.IsFalse(Objects.Contains(nil));

  const Interfaces = TCollections.NewList<IInterface>;
  const Item: IInterface = TInterfacedObject.Create;
  const Other: IInterface = TInterfacedObject.Create;
  Interfaces.Add(Item);
  Assert.IsTrue(Interfaces.Contains(Item));
  Assert.IsFalse(Interfaces.Contains(Other));
end;

procedure TListTests.NewList_Comparer_IsUsedForSearching;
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
  const Texts = TCollections.NewList<string>(IgnoreCase);
  Texts.Add('Alpha');

  Assert.IsTrue(Texts.Contains('ALPHA'));
  Assert.IsTrue(Texts.Query.Contains('alpha'));
  Assert.AreEqual(0, Texts.IndexOf('aLPHA'));
  Assert.IsTrue(Texts.Remove('alpha'));
end;

procedure TListTests.AddRange_OwnItems_DoublesList;
begin
  FList.AddRange([1, 2]);

  FList.AddRange(FList.ToArray);

  AssertItems('1,2,1,2', FList.ToArray);
end;

procedure TListTests.ForIn_RemoveInsideLoop_IteratesSnapshot;
begin
  AddNumbers;

  var Visits := 0;
  for var Element in FList do
  begin
    FList.Remove(Element);
    Inc(Visits);
  end;

  Assert.AreEqual(3, Visits);
  Assert.IsTrue(FList.IsEmpty);
end;

procedure TListTests.ForEach_RemoveInsideLoop_IteratesSnapshot;
begin
  AddNumbers;
  const List = FList;
  var Visits := 0;

  FList.Query.ForEach(
    procedure(Element: Integer)
    begin
      List.Remove(Element);
      Inc(Visits);
    end);

  Assert.AreEqual(3, Visits);
  Assert.IsTrue(FList.IsEmpty);
end;

procedure TListTests.AsReadOnly_LaterAdd_IsVisible;
begin
  const View = FList.AsReadOnly;

  FList.Add(5);

  Assert.AreEqual(1, View.Count);
  Assert.AreEqual(5, View[0]);
end;

procedure TListTests.AsReadOnly_Reading_DelegatesToList;
begin
  AddNumbers;
  const View = FList.AsReadOnly;

  Assert.IsFalse(View.IsEmpty);
  Assert.IsTrue(View.Contains(2));
  Assert.AreEqual(2, View.IndexOf(3));
  Assert.AreEqual(3, View.Query.Last);
  AssertItems('1,2,3', View.ToArray);

  var Visited := '';
  for var Element in View do
  begin
    Visited := Visited + Element.ToString;
  end;
  Assert.AreEqual('123', Visited);
end;

procedure TListTests.AsReadOnly_ListReleased_KeepsListAlive;
begin
  AddNumbers;
  const View = FList.AsReadOnly;

  FList := nil;

  Assert.AreEqual(3, View.Count);
end;

procedure TListTests.AsReadOnly_CastToList_Fails;
begin
  const View = FList.AsReadOnly;

  const ViewObject = View as TObject;
  const ListObject = FList as TObject;

  Assert.IsTrue(ViewObject <> ListObject);
  Assert.IsTrue(ViewObject is TReadOnlyList<Integer>);
  Assert.IsFalse(ViewObject is TInterfacedList<Integer>);
end;

procedure TListTests.Add_ManyThreads_LosesNothing;
const
  WriterCount = 8;
  ReaderCount = 2;
  ItemsPerWriter = 10000;
  ItemCount = WriterCount * ItemsPerWriter;
begin
  const List = FList;
  var FinishedWriters := 0;

  TTestThreads.Run(WriterCount + ReaderCount,
    procedure(ThreadIndex: Integer)
    begin
      const IsWriter = (ThreadIndex < WriterCount);
      if IsWriter then
      begin
        for var Number := 0 to ItemsPerWriter - 1 do
        begin
          List.Add(ThreadIndex * ItemsPerWriter + Number);
        end;
        AtomicIncrement(FinishedWriters);
      end
      else
      begin
        repeat
          for var Element in List do
          begin
            const IsKnown = (Element >= 0) and (Element < ItemCount);
            if not IsKnown then
              raise EKeyNotFound.CreateFmt('Unexpected item %d', [Element]);
          end;
        until AtomicCmpExchange(FinishedWriters, 0, 0) = WriterCount;
      end;
    end);

  Assert.AreEqual(ItemCount, List.Count);
  var Seen: TArray<Boolean>;
  SetLength(Seen, ItemCount);
  for var Element in List do
  begin
    const FailureMessage = Format('Value %d', [Element]);
    Assert.IsFalse(Seen[Element], FailureMessage);
    Seen[Element] := True;
  end;
end;

procedure TListTests.RemoveAll_Matches_KeepsOrderOfOthers;
begin
  const Numbers = TCollections.NewList<Integer>;
  Numbers.AddRange([5, 2, 8, 2, 9]);

  const RemovedCount = Numbers.RemoveAll(
    function(Number: Integer): Boolean
    begin
      Result := (Number = 2);
    end);

  Assert.AreEqual(2, RemovedCount);
  Assert.AreEqual(3, Numbers.Count);
  Assert.AreEqual(5, Numbers[0]);
  Assert.AreEqual(8, Numbers[1]);
  Assert.AreEqual(9, Numbers[2]);
end;

procedure TListTests.RemoveAll_NoMatch_ReturnsZero;
begin
  const Numbers = TCollections.NewList<Integer>;
  Numbers.Add(1);

  const RemovedCount = Numbers.RemoveAll(
    function(Number: Integer): Boolean
    begin
      Result := False;
    end);

  Assert.AreEqual(0, RemovedCount);
  Assert.AreEqual(1, Numbers.Count);
end;

procedure TListTests.RemoveAll_ListChangedMeanwhile_KeepsAddedItems;
begin
  const Numbers = TCollections.NewList<Integer>;
  Numbers.AddRange([1, 2]);

  // The predicate changes the list, which is what another thread could do at that moment.
  const RemovedCount = Numbers.RemoveAll(
    function(Number: Integer): Boolean
    begin
      Numbers.Insert(0, Number + 10);
      Result := True;
    end);

  Assert.AreEqual(2, RemovedCount);
  Assert.AreEqual(2, Numbers.Count);
  Assert.AreEqual(12, Numbers[0]);
  Assert.AreEqual(11, Numbers[1]);
end;

procedure TListTests.RemoveAll_CustomComparer_RemovesOnlyMatches;
begin
  const Names = TCollections.NewList<string>(TIStringComparer.Ordinal);
  Names.AddRange(['bob', 'BOB']);

  Names.RemoveAll(
    function(Name: string): Boolean
    begin
      Result := (Name = 'BOB');
    end);

  Assert.AreEqual(1, Names.Count);
  Assert.AreEqual('bob', Names[0]);
end;

procedure TListTests.RemoveAll_NaN_IsRemoved;
begin
  const Values = TCollections.NewList<Double>;
  Values.AddRange([1.5, Double.NaN]);

  const RemovedCount = Values.RemoveAll(
    function(Value: Double): Boolean
    begin
      Result := Value.IsNan;
    end);

  Assert.AreEqual(1, RemovedCount);
  Assert.AreEqual(1, Values.Count);
end;

procedure TListTests.ExtractAll_Items_EmptiesList;
begin
  const Numbers = TCollections.NewList<Integer>;
  Numbers.AddRange([3, 1, 2]);

  const Extracted = Numbers.ExtractAll;

  Assert.IsTrue(Numbers.IsEmpty);
  Assert.AreEqual<NativeInt>(3, Length(Extracted));
  Assert.AreEqual(3, Extracted[0]);
  Assert.AreEqual(2, Extracted[2]);
end;

procedure TListTests.ExtractAll_ManyThreads_LosesNothing;
const
  WriterCount = 4;
  ItemsPerWriter = 10000;
begin
  const Numbers = TCollections.NewList<Integer>;
  var FinishedWriters := 0;
  var Collected: NativeInt := 0;

  TTestThreads.Run(WriterCount + 1,
    procedure(ThreadIndex: Integer)
    begin
      const IsWriter = (ThreadIndex < WriterCount);
      if IsWriter then
      begin
        for var Number := 1 to ItemsPerWriter do
        begin
          Numbers.Add(Number);
        end;
        AtomicIncrement(FinishedWriters);
      end
      else
      begin
        while AtomicCmpExchange(FinishedWriters, 0, 0) < WriterCount do
        begin
          Inc(Collected, Length(Numbers.ExtractAll));
        end;
      end;
    end);

  Inc(Collected, Numbers.Count);
  Assert.AreEqual<NativeInt>(WriterCount * ItemsPerWriter, Collected);
end;

procedure TListTests.Sort_NaN_ComesFirst;
begin
  const Numbers = TCollections.NewList<Double>;
  Numbers.AddRange([3, Double.NaN, 1, 2]);

  Numbers.Sort;

  Assert.IsTrue(Numbers[0].IsNan);
  Assert.AreEqual<Double>(1, Numbers[1]);
  Assert.AreEqual<Double>(2, Numbers[2]);
  Assert.AreEqual<Double>(3, Numbers[3]);
end;

function TListTests.CreateFailingOrder: IComparer<Integer>;
begin
  Result := TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      const MustRaise = (Right = 2);
      if MustRaise then
        raise EInvalidOpException.Create('No order');
      Result := Left - Right;
    end);end;

procedure TListTests.Sort_ComparerRaises_LeavesListUnchanged;
begin
  FList.AddRange([3, 1, 2]);


  Assert.WillRaise(
    procedure
    begin
      FList.Sort(CreateFailingOrder);
    end,
    EInvalidOpException);

  AssertItems('3,1,2', FList.ToArray);
end;

function TListTests.CreateChangingOrder: IComparer<Integer>;
begin
  Result := TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      FList.Add(4);
      Result := Left - Right;
    end);end;

procedure TListTests.Sort_ComparerChangesList_RaisesCollectionChanged;
begin
  FList.AddRange([3, 1, 2]);


  Assert.WillRaise(
    procedure
    begin
      FList.Sort(CreateChangingOrder);
    end,
    ECollectionChanged);

  Assert.AreEqual(3, FList[0]);
end;

procedure TListTests.Sort_EqualOrder_KeepsOrder;
begin
  FList.AddRange([25, 11, 21, 19]);
  const Tens = TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      Result := (Left div 10) - (Right div 10);
    end);

  FList.Sort(Tens);

  AssertItems('11,19,25,21', FList.ToArray);
end;

{ TListOwnershipTests }

procedure TListOwnershipTests.Setup;
begin
  FDestroyedCount := 0;
end;

procedure TListOwnershipTests.AddProbe(const List: IList<IInterface>; const OnDestroy: TProc);
begin
  List.Add(TTrackedObject.Create(@FDestroyedCount, OnDestroy));
end;

function TListOwnershipTests.CreateLockProbe(const Count: TFunc<Integer>): TProc;
begin
  Result :=
    procedure
    begin
      TTestThreads.Run(1,
        procedure(ThreadIndex: Integer)
        begin
          Count();
        end);
    end;
end;

procedure TListOwnershipTests.Remove_OwnedObject_FreesIt;
begin
  const List = TCollections.NewObjectList<TTrackedObject>;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  List.Add(Element);

  Assert.IsTrue(List.Remove(Element));

  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TListOwnershipTests.Remove_NotOwningList_KeepsObjectAlive;
begin
  const List = TCollections.NewObjectList<TTrackedObject>(False);
  const Element = TTrackedObject.Create(@FDestroyedCount);
  try
    List.Add(Element);
    List.Add(Element);

    List.Remove(Element);
    List.Clear;

    Assert.AreEqual(0, FDestroyedCount);
  finally
    Element.Free;
  end;
end;

procedure TListOwnershipTests.Delete_OwnedObject_FreesIt;
begin
  const List = TCollections.NewObjectList<TTrackedObject>;
  List.Add(TTrackedObject.Create(@FDestroyedCount));

  List.Delete(0);

  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TListOwnershipTests.Extract_OwnedObject_KeepsItAlive;
begin
  const List = TCollections.NewObjectList<TTrackedObject>;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  List.Add(Element);

  const Extracted = List.Extract(Element);
  try
    Assert.IsTrue(Extracted = Element);
    Assert.IsTrue(List.IsEmpty);
    Assert.AreEqual(0, FDestroyedCount);
  finally
    Extracted.Free;
  end;
end;

procedure TListOwnershipTests.Clear_OwnedObjects_FreesThem;
begin
  const List = TCollections.NewObjectList<TTrackedObject>;
  List.Add(TTrackedObject.Create(@FDestroyedCount));
  List.Add(TTrackedObject.Create(@FDestroyedCount));

  List.Clear;

  Assert.AreEqual(2, FDestroyedCount);
  Assert.IsTrue(List.IsEmpty);
end;

procedure TListOwnershipTests.Destroy_OwnedObjects_FreesThem;
begin
  var List := TCollections.NewObjectList<TTrackedObject>;
  List.Add(TTrackedObject.Create(@FDestroyedCount));
  List.Add(TTrackedObject.Create(@FDestroyedCount));

  List := nil;

  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TListOwnershipTests.SetItem_SameOwnedObject_DoesNotFree;
begin
  const List = TCollections.NewObjectList<TTrackedObject>;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  List.Add(Element);

  List[0] := Element;

  Assert.AreEqual(0, FDestroyedCount);
end;

procedure TListOwnershipTests.SetItem_OtherObject_FreesOld;
begin
  const List = TCollections.NewObjectList<TTrackedObject>;
  List.Add(TTrackedObject.Create(@FDestroyedCount));
  const Replacement = TTrackedObject.Create(@FDestroyedCount);

  List[0] := Replacement;

  Assert.AreEqual(1, FDestroyedCount);
  Assert.IsTrue(List[0] = Replacement);
end;

procedure TListOwnershipTests.OwnedObjects_Leaving_AreFreedOutsideLock;
begin
  const List = TCollections.NewObjectList<TTrackedObject>;
  const Probe = CreateLockProbe(
    function: Integer
    begin
      Result := List.Count;
    end);
  for var Index := 1 to 4 do
  begin
    List.Add(TTrackedObject.Create(@FDestroyedCount, Probe));
  end;

  List.Delete(0);
  List.Remove(List[0]);
  List[0] := TTrackedObject.Create(@FDestroyedCount, Probe);
  List.Clear;

  Assert.AreEqual(5, FDestroyedCount);
end;

procedure TListOwnershipTests.Interfaces_Leaving_AreReleasedOutsideLock;
begin
  const List = TCollections.NewList<IInterface>;
  const Probe = CreateLockProbe(
    function: Integer
    begin
      Result := List.Count;
    end);
  for var Index := 1 to 3 do
  begin
    AddProbe(List, Probe);
  end;

  List.Delete(0);
  List[0] := nil;
  List.Clear;

  Assert.AreEqual(3, FDestroyedCount);
end;

procedure TListOwnershipTests.RemoveAll_OwnedObjects_FreesOnlyMatches;
begin
  const Objects = TCollections.NewObjectList<TTrackedObject>;
  const Unwanted = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(Unwanted);
  Objects.Add(TTrackedObject.Create(@FDestroyedCount));

  Objects.RemoveAll(
    function(Element: TTrackedObject): Boolean
    begin
      Result := (Element = Unwanted);
    end);

  Assert.AreEqual(1, FDestroyedCount);
  Assert.AreEqual(1, Objects.Count);
end;

procedure TListOwnershipTests.RemoveAll_Interfaces_AreReleasedOutsideLock;
begin
  const Interfaces = TCollections.NewList<IInterface>;
  const Probe = CreateLockProbe(
    function: Integer
    begin
      Result := Interfaces.Count;
    end);
  AddProbe(Interfaces, Probe);
  AddProbe(Interfaces, Probe);

  Interfaces.RemoveAll(
    function(Element: IInterface): Boolean
    begin
      Result := True;
    end);

  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TListOwnershipTests.ExtractAll_OwnedObjects_HandsThemOver;
begin
  const Objects = TCollections.NewObjectList<TTrackedObject>;
  Objects.Add(TTrackedObject.Create(@FDestroyedCount));

  const Extracted = Objects.ExtractAll;

  Assert.IsTrue(Objects.IsEmpty);
  Assert.AreEqual(0, FDestroyedCount);
  Extracted[0].Free;
end;

procedure TListOwnershipTests.SetItem_ManyThreadsOwned_FreesEachOnce;
const
  ThreadCount = 8;
  RoundCount = 5000;
begin
  const Objects = TCollections.NewObjectList<TTrackedObject>;
  Objects.Add(nil);
  var CreatedCount := 0;
  var DestroyedCounts: TArray<Integer>;
  SetLength(DestroyedCounts, ThreadCount * RoundCount);

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Round := 1 to RoundCount do
      begin
        const Element = TTrackedObject.Create(@DestroyedCounts[AtomicIncrement(CreatedCount) - 1]);
        Objects[0] := Element;
      end;
    end);
  Objects.Clear;

  for var DestroyedCount in DestroyedCounts do
  begin
    Assert.AreEqual(1, DestroyedCount);
  end;
end;

procedure TListOwnershipTests.RemoveAll_ItemRemovedMeanwhile_KeepsItAliveForPredicate;
begin
  const Objects = TCollections.NewObjectList<TTrackedObject>;
  Objects.Add(TTrackedObject.Create(@FDestroyedCount));
  Objects.Add(TTrackedObject.Create(@FDestroyedCount));
  var DestroyedInside := 0;

  const RemovedCount = Objects.RemoveAll(
    function(Element: TTrackedObject): Boolean
    begin
      Objects.Clear;
      Inc(DestroyedInside, FDestroyedCount);
      Result := True;
    end);

  Assert.AreEqual(0, RemovedCount);
  Assert.AreEqual(0, DestroyedInside);
  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TListOwnershipTests.RemoveAll_ObjectAddedMeanwhile_KeepsIt;
begin
  const Objects = TCollections.NewObjectList<TTrackedObject>;
  Objects.Add(TTrackedObject.Create(@FDestroyedCount));

  // Would the first object be freed at once, then the new one could get its address and count as the first.
  const RemovedCount = Objects.RemoveAll(
    function(Element: TTrackedObject): Boolean
    begin
      Objects.Clear;
      Objects.Add(TTrackedObject.Create(@FDestroyedCount));
      Result := True;
    end);

  Assert.AreEqual(0, RemovedCount);
  Assert.AreEqual(1, Objects.Count);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TListOwnershipTests.Extract_ItemInUseByOtherThread_WaitsForPredicate;
begin
  const Objects = TCollections.NewObjectList<TTrackedObject>;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(Element);
  var Extractor: TBackgroundWork := nil;
  var IsExtractorBlocked := False;

  Objects.RemoveAll(
    function(Candidate: TTrackedObject): Boolean
    begin
      Extractor := TBackgroundWork.Create(
        procedure
        begin
          Objects.Extract(Element).Free;
        end);
      IsExtractorBlocked := Extractor.IsBlocked;
      Result := False;
    end);
  Extractor.Free;

  Assert.IsTrue(IsExtractorBlocked);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TListOwnershipTests.Clear_DestructorRaises_FreesOthers;
begin
  const Objects = TCollections.NewObjectList<TTrackedObject>;
  Objects.Add(TRaisingObject.Create(@FDestroyedCount));
  Objects.Add(TTrackedObject.Create(@FDestroyedCount));
  Objects.Add(TRaisingObject.Create(@FDestroyedCount));

  Assert.WillRaise(
    procedure
    begin
      Objects.Clear;
    end,
    EDestruction);

  Assert.IsTrue(Objects.IsEmpty);
  Assert.AreEqual(3, FDestroyedCount);
end;

end.
