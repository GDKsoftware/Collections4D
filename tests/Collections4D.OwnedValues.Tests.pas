unit Collections4D.OwnedValues.Tests;

interface

uses
  System.SyncObjs,
  DUnitX.TestFramework,
  Collections4D.OwnedValues,
  Collections4D.TestObjects;

type
  [TestFixture]
  [Category('Collections4D.OwnedValues')]
  TOwnedValuesTests = class
  private
    FDestroyedCount: Integer;
    FLock: TCriticalSection;
    FOwned: TOwnedValues<TTrackedObject>;

    procedure Pin(const Value: TTrackedObject);

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure FreeInstances_Objects_FreesEveryItem;
    [Test]
    procedure FreeInstances_Integers_DoesNothing;
    [Test]
    procedure FreeInstances_Interfaces_KeepsReferences;
    [Test]
    procedure FreeInstances_DestructorRaises_FreesOthersAndRaises;

    [Test]
    procedure Release_UnusedValue_FreesIt;
    [Test]
    procedure Release_NotOwning_KeepsIt;
    [Test]
    procedure Release_UsedTwice_FreesAfterLastUse;
    [Test]
    procedure AwaitUnused_OwnUse_DoesNotWait;
    [Test]
    procedure AwaitUnused_UseByOtherThread_WaitsForIt;
  end;

implementation

uses
  System.SysUtils,
  Collections4D.TestThreads;

{ TOwnedValuesTests }

procedure TOwnedValuesTests.Setup;
begin
  FDestroyedCount := 0;
  FLock           := TCriticalSection.Create;
  FOwned          := TOwnedValues<TTrackedObject>.Create(True, FLock);
end;

procedure TOwnedValuesTests.TearDown;
begin
  FreeAndNil(FOwned);
  FreeAndNil(FLock);
end;

procedure TOwnedValuesTests.Pin(const Value: TTrackedObject);
begin
  FLock.Enter;
  try
    FOwned.Pin([Value]);
  finally
    FLock.Leave;
  end;
end;

procedure TOwnedValuesTests.FreeInstances_Objects_FreesEveryItem;
begin
  const First = TTrackedObject.Create(@FDestroyedCount);
  const Second = TTrackedObject.Create(@FDestroyedCount);

  TOwnedValues<TTrackedObject>.FreeInstances([First, nil, Second]);

  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TOwnedValuesTests.FreeInstances_Integers_DoesNothing;
begin
  Assert.WillNotRaise(
    procedure
    begin
      TOwnedValues<Integer>.FreeInstances([1, 2]);
    end);
end;

procedure TOwnedValuesTests.FreeInstances_Interfaces_KeepsReferences;
begin
  const Item: IInterface = TInterfacedObject.Create;

  TOwnedValues<IInterface>.FreeInstances([Item]);

  Assert.AreEqual(1, (Item as TInterfacedObject).RefCount);
end;

procedure TOwnedValuesTests.FreeInstances_DestructorRaises_FreesOthersAndRaises;
begin
  Assert.WillRaise(
    procedure
    begin
      const First = TRaisingObject.Create(@FDestroyedCount);
      const Second = TRaisingObject.Create(@FDestroyedCount);
      const Third = TTrackedObject.Create(@FDestroyedCount);
      TOwnedValues<TTrackedObject>.FreeInstances([First, Second, Third]);
    end,
    EDestruction);

  Assert.AreEqual(3, FDestroyedCount);
end;

procedure TOwnedValuesTests.Release_UnusedValue_FreesIt;
begin
  FOwned.Release([TTrackedObject.Create(@FDestroyedCount)]);

  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TOwnedValuesTests.Release_NotOwning_KeepsIt;
begin
  const Value = TTrackedObject.Create(@FDestroyedCount);
  const NotOwned = TOwnedValues<TTrackedObject>.Create(False, FLock);
  try
    NotOwned.Release([Value]);

    Assert.AreEqual(0, FDestroyedCount);
  finally
    NotOwned.Free;
    Value.Free;
  end;
end;

procedure TOwnedValuesTests.Release_UsedTwice_FreesAfterLastUse;
begin
  const Value = TTrackedObject.Create(@FDestroyedCount);
  Pin(Value);
  Pin(Value);

  FOwned.Release([Value]);
  Assert.AreEqual(0, FDestroyedCount);
  FOwned.Unpin([Value]);
  Assert.AreEqual(0, FDestroyedCount);
  FOwned.Unpin([Value]);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TOwnedValuesTests.AwaitUnused_OwnUse_DoesNotWait;
begin
  const Value = TTrackedObject.Create(@FDestroyedCount);
  Pin(Value);

  FOwned.AwaitUnused([Value]);

  FOwned.Unpin([Value]);
  Assert.AreEqual(0, FDestroyedCount);
  Value.Free;
end;

procedure TOwnedValuesTests.AwaitUnused_UseByOtherThread_WaitsForIt;
begin
  const Value = TTrackedObject.Create(@FDestroyedCount);
  Pin(Value);

  const Waiter = TBackgroundWork.Create(
    procedure
    begin
      FOwned.AwaitUnused([Value]);
    end);
  try
    Assert.IsTrue(Waiter.IsBlocked);
    FOwned.Unpin([Value]);
    Waiter.Finish;
  finally
    Waiter.Free;
  end;

  Assert.AreEqual(0, FDestroyedCount);
  Value.Free;
end;

end.
