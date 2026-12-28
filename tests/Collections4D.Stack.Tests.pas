unit Collections4D.Stack.Tests;

interface

uses
  DUnitX.TestFramework,
  Collections4D.Interfaces;

type
  [TestFixture]
  [Category('Collections4D.Stack')]
  TStackTests = class
  private
    FStack: IStack<Integer>;

    procedure PushNumbers;

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Pop_ReturnsInReverseOrder;
    [Test]
    procedure Pop_Empty_RaisesEmptyCollection;
    [Test]
    procedure Peek_Empty_RaisesEmptyCollection;
    [Test]
    procedure TryPop_Empty_ReturnsFalse;
    [Test]
    procedure TryPeek_Empty_ReturnsFalse;
    [Test]
    procedure Peek_KeepsItem;
    [Test]
    procedure ReadMembers_ReflectItemsInOrder;
    [Test]
    procedure ToArray_Stack_StartsAtTop;
    [Test]
    procedure ForIn_ChangingStack_KeepsSnapshot;
    [Test]
    procedure Clear_RemovesAllItems;
    [Test]
    procedure TryPop_ManyThreads_EachItemOnce;
    [Test]
    procedure ExtractAll_Items_InReadingOrder;
  end;

  [TestFixture]
  [Category('Collections4D.Stack')]
  TStackOwnershipTests = class
  private
    FDestroyedCount: Integer;

  public
    [Setup]
    procedure Setup;
    [Test]
    procedure Pop_OwnedObject_HandsItOver;
    [Test]
    procedure Clear_OwnedObjects_FreesThem;
    [Test]
    procedure Destroy_OwnedObjects_FreesThem;
    [Test]
    procedure ExtractAll_OwnedObjects_HandsThemOver;
    [Test]
    procedure Clear_NotOwning_KeepsObjectsAlive;
    [Test]
    procedure Contains_OtherThreadTakesItem_WaitsForComparison;
    [Test]
    procedure Clear_DestructorRaises_FreesOthers;
  end;

implementation

uses
  Collections4D.TestObjects,
  System.SysUtils,
  System.Classes,
  Collections4D.Exceptions,
  Collections4D.Factory,
  Collections4D.TestThreads;

{ TStackTests }

procedure TStackTests.Setup;
begin
  FStack := TCollections.NewStack<Integer>;
end;

procedure TStackTests.TearDown;
begin
  FStack := nil;
end;

procedure TStackTests.PushNumbers;
begin
  FStack.Push(1);
  FStack.Push(2);
  FStack.Push(3);
end;

procedure TStackTests.Pop_ReturnsInReverseOrder;
begin
  PushNumbers;

  Assert.AreEqual(3, FStack.Pop);
  Assert.AreEqual(2, FStack.Pop);
  Assert.AreEqual(1, FStack.Pop);
  Assert.IsTrue(FStack.IsEmpty);
end;

procedure TStackTests.Pop_Empty_RaisesEmptyCollection;
begin
  Assert.WillRaise(
    procedure
    begin
      FStack.Pop;
    end,
    EEmptyCollection);
end;

procedure TStackTests.Peek_Empty_RaisesEmptyCollection;
begin
  Assert.WillRaise(
    procedure
    begin
      FStack.Peek;
    end,
    EEmptyCollection);
end;

procedure TStackTests.TryPop_Empty_ReturnsFalse;
begin
  var Value := 5;

  const Found = FStack.TryPop(Value);

  Assert.IsFalse(Found);
  Assert.AreEqual(0, Value);
end;

procedure TStackTests.TryPeek_Empty_ReturnsFalse;
begin
  var Value := 5;

  const Found = FStack.TryPeek(Value);

  Assert.IsFalse(Found);
  Assert.AreEqual(0, Value);
end;

procedure TStackTests.Peek_KeepsItem;
begin
  PushNumbers;

  var Value: Integer;
  const Found = FStack.TryPeek(Value);

  Assert.IsTrue(Found);
  Assert.AreEqual(3, Value);
  Assert.AreEqual(3, FStack.Peek);
  Assert.AreEqual(3, FStack.Count);
end;

procedure TStackTests.ReadMembers_ReflectItemsInOrder;
begin
  PushNumbers;
  const Query = FStack.Query;

  Assert.AreEqual(3, FStack.Count);
  Assert.IsFalse(FStack.IsEmpty);
  Assert.IsTrue(FStack.Contains(2));
  Assert.IsFalse(FStack.Contains(4));
  Assert.AreEqual(3, Query.Count);
  Assert.AreEqual(3, Query.First);
  Assert.AreEqual(1, Query.Last);
end;

procedure TStackTests.ToArray_Stack_StartsAtTop;
begin
  PushNumbers;

  const Items = FStack.ToArray;

  Assert.AreEqual<NativeInt>(3, Length(Items));
  Assert.AreEqual(3, Items[0]);
  Assert.AreEqual(2, Items[1]);
  Assert.AreEqual(1, Items[2]);
end;

procedure TStackTests.ForIn_ChangingStack_KeepsSnapshot;
begin
  PushNumbers;

  var Visited := '';
  for var Element in FStack do
  begin
    Visited := Visited + Element.ToString;
    FStack.Push(Element);
  end;

  Assert.AreEqual('321', Visited);
  Assert.AreEqual(6, FStack.Count);
end;

procedure TStackTests.Clear_RemovesAllItems;
begin
  PushNumbers;

  FStack.Clear;

  Assert.AreEqual(0, FStack.Count);
  FStack.Push(4);
  Assert.AreEqual(4, FStack.Pop);
end;

procedure TStackTests.TryPop_ManyThreads_EachItemOnce;
const
  WriterCount = 4;
  ReaderCount = 4;
  ItemsPerWriter = 10000;
  ItemCount = WriterCount * ItemsPerWriter;
begin
  var Seen: TArray<Integer>;
  SetLength(Seen, ItemCount);
  var TakenCount := 0;
  const Stack = FStack;

  TTestThreads.Run(WriterCount + ReaderCount,
    procedure(ThreadIndex: Integer)
    begin
      const IsWriter = (ThreadIndex < WriterCount);
      if IsWriter then
      begin
        for var Number := 0 to ItemsPerWriter - 1 do
        begin
          Stack.Push(ThreadIndex * ItemsPerWriter + Number);
        end;
      end
      else
      begin
        var Value: Integer;
        while AtomicCmpExchange(TakenCount, 0, 0) < ItemCount do
        begin
          if Stack.TryPop(Value) then
          begin
            AtomicIncrement(Seen[Value]);
            AtomicIncrement(TakenCount);
          end
          else
          begin
            TThread.Yield;
          end;
        end;
      end;
    end);

  Assert.AreEqual(ItemCount, TakenCount);
  Assert.IsTrue(Stack.IsEmpty);
  for var Index := 0 to ItemCount - 1 do
  begin
    const FailureMessage = Format('Value %d', [Index]);
    Assert.AreEqual(1, Seen[Index], FailureMessage);
  end;
end;

procedure TStackTests.ExtractAll_Items_InReadingOrder;
begin
  PushNumbers;

  const Extracted = FStack.ExtractAll;

  Assert.IsTrue(FStack.IsEmpty);
  Assert.AreEqual<NativeInt>(3, Length(Extracted));
  Assert.AreEqual(3, Extracted[0]);
  Assert.AreEqual(1, Extracted[2]);
end;

{ TStackOwnershipTests }

procedure TStackOwnershipTests.Setup;
begin
  FDestroyedCount := 0;
end;

procedure TStackOwnershipTests.Pop_OwnedObject_HandsItOver;
begin
  const Objects = TCollections.NewObjectStack<TTrackedObject>;
  Objects.Push(TTrackedObject.Create(@FDestroyedCount));

  const Taken = Objects.Pop;

  Assert.AreEqual(0, FDestroyedCount);
  Taken.Free;
end;

procedure TStackOwnershipTests.Clear_OwnedObjects_FreesThem;
begin
  const Objects = TCollections.NewObjectStack<TTrackedObject>;
  Objects.Push(TTrackedObject.Create(@FDestroyedCount));
  Objects.Push(TTrackedObject.Create(@FDestroyedCount));

  Objects.Clear;

  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TStackOwnershipTests.Destroy_OwnedObjects_FreesThem;
begin
  var Objects := TCollections.NewObjectStack<TTrackedObject>;
  Objects.Push(TTrackedObject.Create(@FDestroyedCount));

  Objects := nil;

  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TStackOwnershipTests.ExtractAll_OwnedObjects_HandsThemOver;
begin
  const Objects = TCollections.NewObjectStack<TTrackedObject>;
  Objects.Push(TTrackedObject.Create(@FDestroyedCount));

  const Extracted = Objects.ExtractAll;

  Assert.AreEqual(0, FDestroyedCount);
  Extracted[0].Free;
end;

procedure TStackOwnershipTests.Clear_NotOwning_KeepsObjectsAlive;
begin
  const Objects = TCollections.NewStack<TTrackedObject>;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Push(Element);

  Objects.Clear;

  Assert.AreEqual(0, FDestroyedCount);
  Element.Free;
end;

procedure TStackOwnershipTests.Contains_OtherThreadTakesItem_WaitsForComparison;
begin
  const Objects = TCollections.NewObjectStack<TComparedObject>;
  const Element = TComparedObject.Create(@FDestroyedCount);
  Objects.Push(Element);
  var Taker: TBackgroundWork := nil;
  var IsTakerBlocked := False;
  Element.OnCompare :=
    procedure
    begin
      Taker := TBackgroundWork.Create(
        procedure
        begin
          Objects.Pop.Free;
        end);
      IsTakerBlocked := Taker.IsBlocked;
    end;

  const IsFound = Objects.Contains(Element);
  Taker.Free;

  Assert.IsTrue(IsFound);
  Assert.IsTrue(IsTakerBlocked);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TStackOwnershipTests.Clear_DestructorRaises_FreesOthers;
begin
  const Objects = TCollections.NewObjectStack<TTrackedObject>;
  Objects.Push(TRaisingObject.Create(@FDestroyedCount));
  Objects.Push(TTrackedObject.Create(@FDestroyedCount));
  Objects.Push(TRaisingObject.Create(@FDestroyedCount));

  Assert.WillRaise(
    procedure
    begin
      Objects.Clear;
    end,
    EDestruction);

  Assert.AreEqual(3, FDestroyedCount);
  Assert.IsTrue(Objects.IsEmpty);
end;

end.
