unit Collections4D.Guarded.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Collections4D.Guarded')]
  TGuardedCollectionTests = class
  public
    [Test]
    procedure ReleaseItems_Objects_FreesEveryItem;
    [Test]
    procedure ReleaseItems_Integers_DoesNothing;
    [Test]
    procedure ReleaseItems_Interfaces_KeepsReferences;
  end;

implementation

uses
  Collections4D.Guarded;

type
  TTrackedObject = class
  private
    FDestroyedCount: PInteger;

  public
    constructor Create(const DestroyedCount: PInteger);
    destructor Destroy; override;
  end;

  // Gives the tests access to the protected class method; it is never instantiated.
  TReleaser<T> = class(TGuardedCollection<T>)
  public
    class procedure Release(const Items: TArray<T>); static;
  end;

{ TTrackedObject }

constructor TTrackedObject.Create(const DestroyedCount: PInteger);
begin
  inherited Create;
  FDestroyedCount := DestroyedCount;
end;

destructor TTrackedObject.Destroy;
begin
  Inc(FDestroyedCount^);
  inherited Destroy;
end;

{ TReleaser<T> }

class procedure TReleaser<T>.Release(const Items: TArray<T>);
begin
  ReleaseItems(Items);
end;

{ TGuardedCollectionTests }

procedure TGuardedCollectionTests.ReleaseItems_Objects_FreesEveryItem;
begin
  var DestroyedCount := 0;
  const First = TTrackedObject.Create(@DestroyedCount);
  const Second = TTrackedObject.Create(@DestroyedCount);

  TReleaser<TTrackedObject>.Release([First, nil, Second]);

  Assert.AreEqual(2, DestroyedCount);
end;

procedure TGuardedCollectionTests.ReleaseItems_Integers_DoesNothing;
begin
  Assert.WillNotRaise(
    procedure
    begin
      TReleaser<Integer>.Release([1, 2]);
    end);
end;

procedure TGuardedCollectionTests.ReleaseItems_Interfaces_KeepsReferences;
begin
  const Item: IInterface = TInterfacedObject.Create;

  TReleaser<IInterface>.Release([Item]);

  Assert.AreEqual(1, (Item as TInterfacedObject).RefCount);
end;

end.
