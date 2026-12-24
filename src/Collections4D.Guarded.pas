unit Collections4D.Guarded;

interface

uses
  System.SysUtils,
  System.SyncObjs,
  System.TypInfo,
  System.Rtti,
  System.Generics.Defaults,
  Collections4D.Interfaces,
  Collections4D.Query,
  Collections4D.Enumerator;

type
  // Base of the thread-safe collections: owns the lock and implements all reading on top of a snapshot.
  TGuardedCollection<T> = class abstract(TInterfacedObject)
  private
    FLock: TCriticalSection;

    function TakeSnapshot: TArray<T>;

  protected
    procedure Lock;
    procedure Unlock;

    // Both are called inside the lock. Snapshot returns a new array that the collection does not change afterwards.
    function Snapshot: TArray<T>; virtual; abstract;
    function ItemCount: Integer; virtual; abstract;

    function EqualityComparer: IEqualityComparer<T>; virtual;

    // Frees the items when T is a class. Call it outside the lock.
    class procedure ReleaseItems(const Items: TArray<T>); static;

    // For values of another type than the items, such as the values of a dictionary.
    class procedure ReleaseInstances<U>(const Instances: TArray<U>); static;
    // False for types other than classes, which are never owned.
    class function IsSameInstance<U>(const Left: U; const Right: U): Boolean; static;

  public
    constructor Create;
    destructor Destroy; override;

    function Contains(const Value: T): Boolean; virtual;
    function ToArray: TArray<T>;
    function Query: TQuery<T>;
    function GetEnumerator: TSnapshotEnumerator<T>;

    function GetCount: Integer;
    function GetIsEmpty: Boolean;
  end;

implementation

{ TGuardedCollection<T> }

class procedure TGuardedCollection<T>.ReleaseItems(const Items: TArray<T>);
begin
  ReleaseInstances<T>(Items);
end;

class procedure TGuardedCollection<T>.ReleaseInstances<U>(const Instances: TArray<U>);
begin
  const HoldsObjects = (GetTypeKind(U) = tkClass);
  if not HoldsObjects then
    Exit;

  for var Element in Instances do
  begin
    const Value = TValue.From<U>(Element);
    const Instance = Value.AsObject;
    Instance.Free;
  end;
end;

class function TGuardedCollection<T>.IsSameInstance<U>(const Left: U; const Right: U): Boolean;
begin
  const HoldsObjects = (GetTypeKind(U) = tkClass);
  if not HoldsObjects then
    Exit(False);

  const LeftValue = TValue.From<U>(Left);
  const RightValue = TValue.From<U>(Right);
  Result := (LeftValue.AsObject = RightValue.AsObject);
end;

constructor TGuardedCollection<T>.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
end;

destructor TGuardedCollection<T>.Destroy;
begin
  FLock.Free;
  inherited Destroy;
end;

function TGuardedCollection<T>.Contains(const Value: T): Boolean;
begin
  const Items = Query;
  Result := Items.Contains(Value);
end;

function TGuardedCollection<T>.ToArray: TArray<T>;
begin
  Result := TakeSnapshot;
end;

function TGuardedCollection<T>.Query: TQuery<T>;
begin
  const Items = TakeSnapshot;
  const Comparer = EqualityComparer;
  Result := TQuery<T>.Create(Items, Comparer);
end;

function TGuardedCollection<T>.GetEnumerator: TSnapshotEnumerator<T>;
begin
  const Items = TakeSnapshot;
  Result := TSnapshotEnumerator<T>.Create(Items);
end;

function TGuardedCollection<T>.GetCount: Integer;
begin
  Lock;
  try
    Result := ItemCount;
  finally
    Unlock;
  end;
end;

function TGuardedCollection<T>.GetIsEmpty: Boolean;
begin
  Result := (GetCount = 0);
end;

function TGuardedCollection<T>.TakeSnapshot: TArray<T>;
begin
  Lock;
  try
    Result := Snapshot;
  finally
    Unlock;
  end;
end;

procedure TGuardedCollection<T>.Lock;
begin
  FLock.Enter;
end;

procedure TGuardedCollection<T>.Unlock;
begin
  FLock.Leave;
end;

function TGuardedCollection<T>.EqualityComparer: IEqualityComparer<T>;
begin
  Result := TEqualityComparer<T>.Default;
end;

end.
