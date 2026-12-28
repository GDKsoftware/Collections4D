unit Collections4D.Queue.Tests;

interface

uses
  DUnitX.TestFramework,
  Collections4D.Interfaces;

type
  [TestFixture]
  [Category('Collections4D.Queue')]
  TQueueTests = class
  private
    FQueue: IQueue<Integer>;

    procedure EnqueueNumbers;

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Dequeue_ReturnsInOrder;
    [Test]
    procedure Dequeue_Empty_RaisesEmptyCollection;
    [Test]
    procedure Peek_Empty_RaisesEmptyCollection;
    [Test]
    procedure TryDequeue_Empty_ReturnsFalse;
    [Test]
    procedure TryPeek_Empty_ReturnsFalse;
    [Test]
    procedure Peek_KeepsItem;
    [Test]
    procedure ReadMembers_ReflectItemsInOrder;
    [Test]
    procedure ToArray_Queue_StartsAtFront;
    [Test]
    procedure ForIn_ChangingQueue_KeepsSnapshot;
    [Test]
    procedure Clear_RemovesAllItems;
    [Test]
    procedure TryDequeue_ManyThreads_EachItemOnce;
    [Test]
    procedure ExtractAll_Items_InReadingOrder;
  end;

  [TestFixture]
  [Category('Collections4D.Queue')]
  TQueueOwnershipTests = class
  private
    FDestroyedCount: Integer;

  public
    [Setup]
    procedure Setup;
    [Test]
    procedure Dequeue_OwnedObject_HandsItOver;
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

{ TQueueTests }

procedure TQueueTests.Setup;
begin
  FQueue := TCollections.NewQueue<Integer>;
end;

procedure TQueueTests.TearDown;
begin
  FQueue := nil;
end;

procedure TQueueTests.EnqueueNumbers;
begin
  FQueue.Enqueue(1);
  FQueue.Enqueue(2);
  FQueue.Enqueue(3);
end;

procedure TQueueTests.Dequeue_ReturnsInOrder;
begin
  EnqueueNumbers;

  Assert.AreEqual(1, FQueue.Dequeue);
  Assert.AreEqual(2, FQueue.Dequeue);
  Assert.AreEqual(3, FQueue.Dequeue);
  Assert.IsTrue(FQueue.IsEmpty);
end;

procedure TQueueTests.Dequeue_Empty_RaisesEmptyCollection;
begin
  Assert.WillRaise(
    procedure
    begin
      FQueue.Dequeue;
    end,
    EEmptyCollection);
end;

procedure TQueueTests.Peek_Empty_RaisesEmptyCollection;
begin
  Assert.WillRaise(
    procedure
    begin
      FQueue.Peek;
    end,
    EEmptyCollection);
end;

procedure TQueueTests.TryDequeue_Empty_ReturnsFalse;
begin
  var Value := 5;

  const Found = FQueue.TryDequeue(Value);

  Assert.IsFalse(Found);
  Assert.AreEqual(0, Value);
end;

procedure TQueueTests.TryPeek_Empty_ReturnsFalse;
begin
  var Value := 5;

  const Found = FQueue.TryPeek(Value);

  Assert.IsFalse(Found);
  Assert.AreEqual(0, Value);
end;

procedure TQueueTests.Peek_KeepsItem;
begin
  EnqueueNumbers;

  var Value: Integer;
  const Found = FQueue.TryPeek(Value);

  Assert.IsTrue(Found);
  Assert.AreEqual(1, Value);
  Assert.AreEqual(1, FQueue.Peek);
  Assert.AreEqual(3, FQueue.Count);
end;

procedure TQueueTests.ReadMembers_ReflectItemsInOrder;
begin
  EnqueueNumbers;
  const Query = FQueue.Query;

  Assert.AreEqual(3, FQueue.Count);
  Assert.IsFalse(FQueue.IsEmpty);
  Assert.IsTrue(FQueue.Contains(2));
  Assert.IsFalse(FQueue.Contains(4));
  Assert.AreEqual(3, Query.Count);
  Assert.AreEqual(1, Query.First);
  Assert.AreEqual(3, Query.Last);
end;

procedure TQueueTests.ToArray_Queue_StartsAtFront;
begin
  EnqueueNumbers;

  const Items = FQueue.ToArray;

  Assert.AreEqual<NativeInt>(3, Length(Items));
  Assert.AreEqual(1, Items[0]);
  Assert.AreEqual(2, Items[1]);
  Assert.AreEqual(3, Items[2]);
end;

procedure TQueueTests.ForIn_ChangingQueue_KeepsSnapshot;
begin
  EnqueueNumbers;

  var Visited := '';
  for var Element in FQueue do
  begin
    Visited := Visited + Element.ToString;
    FQueue.Enqueue(Element);
  end;

  Assert.AreEqual('123', Visited);
  Assert.AreEqual(6, FQueue.Count);
end;

procedure TQueueTests.Clear_RemovesAllItems;
begin
  EnqueueNumbers;

  FQueue.Clear;

  Assert.AreEqual(0, FQueue.Count);
  FQueue.Enqueue(4);
  Assert.AreEqual(4, FQueue.Dequeue);
end;

procedure TQueueTests.TryDequeue_ManyThreads_EachItemOnce;
const
  WriterCount = 4;
  ReaderCount = 4;
  ItemsPerWriter = 10000;
  ItemCount = WriterCount * ItemsPerWriter;
begin
  var Seen: TArray<Integer>;
  SetLength(Seen, ItemCount);
  var TakenCount := 0;
  const Queue = FQueue;

  TTestThreads.Run(WriterCount + ReaderCount,
    procedure(ThreadIndex: Integer)
    begin
      const IsWriter = (ThreadIndex < WriterCount);
      if IsWriter then
      begin
        for var Number := 0 to ItemsPerWriter - 1 do
        begin
          Queue.Enqueue(ThreadIndex * ItemsPerWriter + Number);
        end;
      end
      else
      begin
        var Value: Integer;
        while AtomicCmpExchange(TakenCount, 0, 0) < ItemCount do
        begin
          if Queue.TryDequeue(Value) then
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
  Assert.IsTrue(Queue.IsEmpty);
  for var Index := 0 to ItemCount - 1 do
  begin
    const FailureMessage = Format('Value %d', [Index]);
    Assert.AreEqual(1, Seen[Index], FailureMessage);
  end;
end;

procedure TQueueTests.ExtractAll_Items_InReadingOrder;
begin
  EnqueueNumbers;

  const Extracted = FQueue.ExtractAll;

  Assert.IsTrue(FQueue.IsEmpty);
  Assert.AreEqual<NativeInt>(3, Length(Extracted));
  Assert.AreEqual(1, Extracted[0]);
  Assert.AreEqual(3, Extracted[2]);
end;

{ TQueueOwnershipTests }

procedure TQueueOwnershipTests.Setup;
begin
  FDestroyedCount := 0;
end;

procedure TQueueOwnershipTests.Dequeue_OwnedObject_HandsItOver;
begin
  const Objects = TCollections.NewObjectQueue<TTrackedObject>;
  Objects.Enqueue(TTrackedObject.Create(@FDestroyedCount));

  const Taken = Objects.Dequeue;

  Assert.AreEqual(0, FDestroyedCount);
  Taken.Free;
end;

procedure TQueueOwnershipTests.Clear_OwnedObjects_FreesThem;
begin
  const Objects = TCollections.NewObjectQueue<TTrackedObject>;
  Objects.Enqueue(TTrackedObject.Create(@FDestroyedCount));
  Objects.Enqueue(TTrackedObject.Create(@FDestroyedCount));

  Objects.Clear;

  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TQueueOwnershipTests.Destroy_OwnedObjects_FreesThem;
begin
  var Objects := TCollections.NewObjectQueue<TTrackedObject>;
  Objects.Enqueue(TTrackedObject.Create(@FDestroyedCount));

  Objects := nil;

  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TQueueOwnershipTests.ExtractAll_OwnedObjects_HandsThemOver;
begin
  const Objects = TCollections.NewObjectQueue<TTrackedObject>;
  Objects.Enqueue(TTrackedObject.Create(@FDestroyedCount));

  const Extracted = Objects.ExtractAll;

  Assert.AreEqual(0, FDestroyedCount);
  Extracted[0].Free;
end;

procedure TQueueOwnershipTests.Clear_NotOwning_KeepsObjectsAlive;
begin
  const Objects = TCollections.NewQueue<TTrackedObject>;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Enqueue(Element);

  Objects.Clear;

  Assert.AreEqual(0, FDestroyedCount);
  Element.Free;
end;

procedure TQueueOwnershipTests.Contains_OtherThreadTakesItem_WaitsForComparison;
begin
  const Objects = TCollections.NewObjectQueue<TComparedObject>;
  const Element = TComparedObject.Create(@FDestroyedCount);
  Objects.Enqueue(Element);
  var Taker: TBackgroundWork := nil;
  var IsTakerBlocked := False;
  Element.OnCompare :=
    procedure
    begin
      Taker := TBackgroundWork.Create(
        procedure
        begin
          Objects.Dequeue.Free;
        end);
      IsTakerBlocked := Taker.IsBlocked;
    end;

  const IsFound = Objects.Contains(Element);
  Taker.Free;

  Assert.IsTrue(IsFound);
  Assert.IsTrue(IsTakerBlocked);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TQueueOwnershipTests.Clear_DestructorRaises_FreesOthers;
begin
  const Objects = TCollections.NewObjectQueue<TTrackedObject>;
  Objects.Enqueue(TRaisingObject.Create(@FDestroyedCount));
  Objects.Enqueue(TTrackedObject.Create(@FDestroyedCount));
  Objects.Enqueue(TRaisingObject.Create(@FDestroyedCount));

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
