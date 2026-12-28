unit Collections4D.SortedList.Tests;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  DUnitX.TestFramework,
  Collections4D.Interfaces,
  Collections4D.TestObjects;

type
  TNamedObject = class(TTrackedObject)
  private
    FName: string;

  public
    constructor Create(const Name: string; const DestroyedCount: PInteger); overload;
    // OnDestroy runs inside the destructor.
    constructor Create(const Name: string; const DestroyedCount: PInteger; const OnDestroy: TProc); overload;

    property Name: string read FName;
  end;

  [TestFixture]
  [Category('Collections4D.SortedList')]
  TSortedListTests = class
  private
    FList: ISortedList<Integer>;

    procedure AssertItems(const Expected: string; const Items: TArray<Integer>);
    // Orders on the tens only, so for example 21 and 25 have the same sort order.
    function CreateTensList: ISortedList<Integer>;
    // A separate method: a comparer made next to a closure that captures it would keep itself alive.
    function CreateFailingOrder: IComparer<Integer>;

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Add_Unordered_IsSorted;
    [Test]
    procedure Add_Value_ReturnsItsPosition;
    [Test]
    procedure Add_EqualOrder_KeepsInsertionOrder;
    [Test]
    procedure AddRange_Values_SameAsAddingOneByOne;
    [Test]
    procedure AddRange_OwnItems_DoublesEveryValue;
    [Test]
    procedure IndexOf_EqualOrder_FindsOnlyTheEqualValue;
    [Test]
    procedure Contains_ManyItems_SearchesBinary;
    [Test]
    procedure Remove_Value_RemovesFirstOccurrence;
    [Test]
    [TestCase('Negative', '-1')]
    [TestCase('Count', '3')]
    procedure Delete_InvalidIndex_RaisesIndexOutOfRange(const Index: Integer);
    [Test]
    procedure Delete_Middle_ShiftsItems;
    [Test]
    procedure Extract_Value_ReturnsAndRemovesIt;
    [Test]
    procedure Extract_AbsentValue_RaisesKeyNotFound;
    [Test]
    procedure Clear_RemovesAllItems;
    [Test]
    procedure AsReadOnly_LaterAdd_IsVisible;
    [Test]
    procedure Add_ManyThreads_StaysSorted;
    [Test]
    procedure RemoveAll_Matches_StaysSorted;
    [Test]
    procedure ExtractAll_Items_AreSorted;
    [Test]
    procedure AddRange_ManyValues_SameAsAddingOneByOne;
    [Test]
    procedure AddRange_ComparerRaises_LeavesListUnchanged;
    [Test]
    procedure Add_NaN_StaysSearchable;
  end;

  [TestFixture]
  [Category('Collections4D.SortedList')]
  TSortedListOwnershipTests = class
  private
    FDestroyedCount: Integer;

    function CreateNameComparer: IComparer<TNamedObject>;

  public
    [Setup]
    procedure Setup;

    [Test]
    procedure Remove_EqualNames_FreesOnlyGivenObject;
    [Test]
    procedure IndexOf_EqualOrderOtherObject_ReturnsMinusOne;
    [Test]
    procedure Delete_OwnedObject_FreesIt;
    [Test]
    procedure Extract_OwnedObject_KeepsItAlive;
    [Test]
    procedure Destroy_OwnedObjects_FreesThem;
    [Test]
    procedure Remove_NotOwningList_KeepsObjectAlive;
    [Test]
    procedure OwnedObjects_Leaving_AreFreedOutsideLock;
  end;

implementation

uses
  Collections4D.Exceptions,
  Collections4D.Factory,
  Collections4D.TestThreads;

{ TNamedObject }

constructor TNamedObject.Create(const Name: string; const DestroyedCount: PInteger);
begin
  inherited Create(DestroyedCount);
  FName := Name;
end;

constructor TNamedObject.Create(const Name: string; const DestroyedCount: PInteger; const OnDestroy: TProc);
begin
  inherited Create(DestroyedCount, OnDestroy);
  FName := Name;
end;

{ TSortedListTests }

procedure TSortedListTests.Setup;
begin
  FList := TCollections.NewSortedList<Integer>;
end;

procedure TSortedListTests.TearDown;
begin
  FList := nil;
end;

procedure TSortedListTests.AssertItems(const Expected: string; const Items: TArray<Integer>);
begin
  var Texts: TArray<string>;
  SetLength(Texts, Length(Items));
  for var Index: Integer := 0 to High(Items) do
  begin
    Texts[Index] := Items[Index].ToString;
  end;

  const Actual = string.Join(',', Texts);
  Assert.AreEqual(Expected, Actual);
end;

function TSortedListTests.CreateTensList: ISortedList<Integer>;
begin
  const Tens = TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      Result := (Left div 10) - (Right div 10);
    end);
  Result := TCollections.NewSortedList<Integer>(Tens);
end;

procedure TSortedListTests.Add_Unordered_IsSorted;
begin
  FList.Add(3);
  FList.Add(1);
  FList.Add(2);

  Assert.AreEqual(3, FList.Count);
  Assert.AreEqual(1, FList[0]);
  AssertItems('1,2,3', FList.ToArray);
end;

procedure TSortedListTests.Add_Value_ReturnsItsPosition;
begin
  Assert.AreEqual(0, FList.Add(5));
  Assert.AreEqual(0, FList.Add(1));
  Assert.AreEqual(1, FList.Add(3));
  Assert.AreEqual(3, FList.Add(9));
end;

procedure TSortedListTests.Add_EqualOrder_KeepsInsertionOrder;
begin
  const List = CreateTensList;

  List.Add(25);
  List.Add(11);
  List.Add(21);
  List.Add(30);
  List.Add(23);

  AssertItems('11,25,21,23,30', List.ToArray);
end;

procedure TSortedListTests.AddRange_Values_SameAsAddingOneByOne;
begin
  const List = CreateTensList;
  List.Add(22);

  List.AddRange([30, 25, 11, 21]);

  AssertItems('11,22,25,21,30', List.ToArray);
end;

procedure TSortedListTests.AddRange_OwnItems_DoublesEveryValue;
begin
  FList.AddRange([2, 1]);

  FList.AddRange(FList.ToArray);

  AssertItems('1,1,2,2', FList.ToArray);
end;

procedure TSortedListTests.IndexOf_EqualOrder_FindsOnlyTheEqualValue;
begin
  const List = CreateTensList;
  List.AddRange([11, 25, 21, 23, 30]);

  Assert.AreEqual(1, List.IndexOf(25));
  Assert.AreEqual(3, List.IndexOf(23));
  Assert.IsTrue(List.Contains(23));
  Assert.AreEqual(-1, List.IndexOf(24));
  Assert.IsFalse(List.Contains(24));
  Assert.IsFalse(List.Contains(5));
  Assert.IsFalse(List.Contains(45));
  Assert.IsFalse(List.Query.Contains(24));
end;

procedure TSortedListTests.Contains_ManyItems_SearchesBinary;
const
  ItemCount = 1024;
  MaximumComparisons = 16;
begin
  var Comparisons := 0;
  const Counting = TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      Inc(Comparisons);
      Result := Left - Right;
    end);
  const List = TCollections.NewSortedList<Integer>(Counting);
  for var Number := 0 to ItemCount - 1 do
  begin
    List.Add(Number);
  end;
  Comparisons := 0;

  Assert.IsTrue(List.Contains(ItemCount - 1));

  Assert.IsTrue(Comparisons <= MaximumComparisons, Format('%d comparisons', [Comparisons]));
end;

procedure TSortedListTests.Remove_Value_RemovesFirstOccurrence;
begin
  FList.AddRange([2, 1, 1]);

  Assert.IsTrue(FList.Remove(1));
  Assert.IsFalse(FList.Remove(5));

  AssertItems('1,2', FList.ToArray);
end;

procedure TSortedListTests.Delete_InvalidIndex_RaisesIndexOutOfRange(const Index: Integer);
begin
  FList.AddRange([1, 2, 3]);
  const List = FList;

  Assert.WillRaise(
    procedure
    begin
      List.Delete(Index);
    end,
    EIndexOutOfRange);
  Assert.WillRaise(
    procedure
    begin
      List[Index];
    end,
    EIndexOutOfRange);
  AssertItems('1,2,3', FList.ToArray);
end;

procedure TSortedListTests.Delete_Middle_ShiftsItems;
begin
  FList.AddRange([1, 2, 3]);

  FList.Delete(1);

  AssertItems('1,3', FList.ToArray);
end;

procedure TSortedListTests.Extract_Value_ReturnsAndRemovesIt;
begin
  FList.AddRange([3, 2, 1]);

  Assert.AreEqual(2, FList.Extract(2));

  AssertItems('1,3', FList.ToArray);
end;

procedure TSortedListTests.Extract_AbsentValue_RaisesKeyNotFound;
begin
  const List = FList;

  Assert.WillRaise(
    procedure
    begin
      List.Extract(1);
    end,
    EKeyNotFound);
end;

procedure TSortedListTests.Clear_RemovesAllItems;
begin
  FList.AddRange([1, 2, 3]);

  FList.Clear;

  Assert.IsTrue(FList.IsEmpty);
  FList.Add(4);
  AssertItems('4', FList.ToArray);
end;

procedure TSortedListTests.AsReadOnly_LaterAdd_IsVisible;
begin
  const View = FList.AsReadOnly;

  FList.Add(5);
  FList.Add(4);

  Assert.AreEqual(2, View.Count);
  Assert.AreEqual(4, View[0]);
end;

procedure TSortedListTests.Add_ManyThreads_StaysSorted;
const
  WriterCount = 8;
  ItemsPerWriter = 2000;
  ItemCount = WriterCount * ItemsPerWriter;
begin
  const List = FList;

  TTestThreads.Run(WriterCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Number := ItemsPerWriter - 1 downto 0 do
      begin
        List.Add(Number * WriterCount + ThreadIndex);
      end;
    end);

  Assert.AreEqual(ItemCount, List.Count);
  const Items = List.ToArray;
  for var Index: Integer := 0 to High(Items) do
  begin
    const FailureMessage = Format('Position %d', [Index]);
    Assert.AreEqual(Index, Items[Index], FailureMessage);
  end;
end;

procedure TSortedListTests.RemoveAll_Matches_StaysSorted;
begin
  const Numbers = TCollections.NewSortedList<Integer>;
  Numbers.AddRange([5, 2, 8, 2, 9]);

  const RemovedCount = Numbers.RemoveAll(
    function(Number: Integer): Boolean
    begin
      Result := (Number = 8);
    end);
  Numbers.Add(6);

  Assert.AreEqual(1, RemovedCount);
  Assert.AreEqual(3, Numbers.IndexOf(6));
  Assert.AreEqual(5, Numbers.Count);
end;

procedure TSortedListTests.ExtractAll_Items_AreSorted;
begin
  const Numbers = TCollections.NewSortedList<Integer>;
  Numbers.AddRange([3, 1, 2]);

  const Extracted = Numbers.ExtractAll;

  Assert.IsTrue(Numbers.IsEmpty);
  Assert.AreEqual(1, Extracted[0]);
  Assert.AreEqual(3, Extracted[2]);
end;

procedure TSortedListTests.AddRange_ManyValues_SameAsAddingOneByOne;
const
  ValueCount = 200;
begin
  const Expected = CreateTensList;
  const Actual = CreateTensList;
  var Values: TArray<Integer>;
  SetLength(Values, ValueCount);

  // Three rounds: into an empty list, and between and beside items that are there already.
  for var Round := 1 to 3 do
  begin
    for var Index := 0 to ValueCount - 1 do
    begin
      Values[Index] := (Index * 7919 * Round) mod 1000;
      Expected.Add(Values[Index]);
    end;
    Actual.AddRange(Values);
  end;

  Assert.AreEqual(3 * ValueCount, Actual.Count);
  for var Index := 0 to Actual.Count - 1 do
  begin
    Assert.AreEqual(Expected[Index], Actual[Index]);
  end;
end;

function TSortedListTests.CreateFailingOrder: IComparer<Integer>;
begin
  Result := TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      const MustRaise = (Left = 30) or (Right = 30);
      if MustRaise then
        raise EInvalidOpException.Create('No order');
      Result := Left - Right;
    end);end;

procedure TSortedListTests.AddRange_ComparerRaises_LeavesListUnchanged;
begin

  const Numbers = TCollections.NewSortedList<Integer>(CreateFailingOrder);
  Numbers.AddRange([2, 1]);
  var Values: TArray<Integer>;
  SetLength(Values, 40);
  for var Index: Integer := 0 to High(Values) do
  begin
    Values[Index] := Index;
  end;

  Assert.WillRaise(
    procedure
    begin
      Numbers.AddRange(Values);
    end,
    EInvalidOpException);

  AssertItems('1,2', Numbers.ToArray);
end;

procedure TSortedListTests.Add_NaN_StaysSearchable;
begin
  const Numbers = TCollections.NewSortedList<Double>;
  Numbers.AddRange([3, Double.NaN, 1, Double.NaN, 2]);

  Assert.AreEqual(0, Numbers.IndexOf(Double.NaN));
  Assert.AreEqual(2, Numbers.IndexOf(1));
  Assert.AreEqual(3, Numbers.IndexOf(2));
  Assert.AreEqual(4, Numbers.IndexOf(3));
end;

{ TSortedListOwnershipTests }

procedure TSortedListOwnershipTests.Setup;
begin
  FDestroyedCount := 0;
end;

function TSortedListOwnershipTests.CreateNameComparer: IComparer<TNamedObject>;
begin
  Result := TComparer<TNamedObject>.Construct(
    function(const Left, Right: TNamedObject): Integer
    begin
      Result := CompareStr(Left.Name, Right.Name);
    end);
end;

procedure TSortedListOwnershipTests.Remove_EqualNames_FreesOnlyGivenObject;
begin
  const List = TCollections.NewSortedObjectList<TNamedObject>(CreateNameComparer);
  const Kept = TNamedObject.Create('A', @FDestroyedCount);
  const Removed = TNamedObject.Create('A', @FDestroyedCount);
  List.Add(Kept);
  List.Add(Removed);

  Assert.IsTrue(List.Remove(Removed));

  Assert.AreEqual(1, FDestroyedCount);
  Assert.AreEqual(1, List.Count);
  Assert.IsTrue(List[0] = Kept);
  Assert.AreEqual('A', Kept.Name);
end;

procedure TSortedListOwnershipTests.IndexOf_EqualOrderOtherObject_ReturnsMinusOne;
begin
  const List = TCollections.NewSortedObjectList<TNamedObject>(CreateNameComparer);
  List.Add(TNamedObject.Create('A', @FDestroyedCount));
  const Other = TNamedObject.Create('A', @FDestroyedCount);
  try
    Assert.AreEqual(-1, List.IndexOf(Other));
    Assert.IsFalse(List.Contains(Other));
    Assert.IsFalse(List.Remove(Other));
  finally
    Other.Free;
  end;
end;

procedure TSortedListOwnershipTests.Delete_OwnedObject_FreesIt;
begin
  const List = TCollections.NewSortedObjectList<TNamedObject>(CreateNameComparer);
  List.Add(TNamedObject.Create('A', @FDestroyedCount));

  List.Delete(0);

  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TSortedListOwnershipTests.Extract_OwnedObject_KeepsItAlive;
begin
  const List = TCollections.NewSortedObjectList<TNamedObject>(CreateNameComparer);
  const Element = TNamedObject.Create('A', @FDestroyedCount);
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

procedure TSortedListOwnershipTests.Destroy_OwnedObjects_FreesThem;
begin
  var List := TCollections.NewSortedObjectList<TNamedObject>(CreateNameComparer);
  List.Add(TNamedObject.Create('B', @FDestroyedCount));
  List.Add(TNamedObject.Create('A', @FDestroyedCount));

  List := nil;

  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TSortedListOwnershipTests.Remove_NotOwningList_KeepsObjectAlive;
begin
  const List = TCollections.NewSortedObjectList<TNamedObject>(CreateNameComparer, False);
  const Element = TNamedObject.Create('A', @FDestroyedCount);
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

procedure TSortedListOwnershipTests.OwnedObjects_Leaving_AreFreedOutsideLock;
begin
  const List = TCollections.NewSortedObjectList<TNamedObject>(CreateNameComparer);
  // Blocks, and so fails, when the destroying thread holds the lock of the list.
  const Probe: TProc =
    procedure
    begin
      TTestThreads.Run(1,
        procedure(ThreadIndex: Integer)
        begin
          List.GetCount;
        end);
    end;
  for var Index := 1 to 3 do
  begin
    List.Add(TNamedObject.Create(Index.ToString, @FDestroyedCount, Probe));
  end;

  List.Delete(0);
  List.Remove(List[0]);
  List.Clear;

  Assert.AreEqual(3, FDestroyedCount);
end;

end.
