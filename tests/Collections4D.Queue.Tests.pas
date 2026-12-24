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
  end;

implementation

uses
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

end.
