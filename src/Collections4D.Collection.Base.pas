unit Collections4D.Collection.Base;

interface

uses
  System.SyncObjs,
  System.Generics.Defaults,
  Collections4D.Query,
  Collections4D.Enumerator;

type
  // Base of the thread-safe collections: owns the lock and implements all reading on top of a snapshot.
  TBaseCollection<T> = class abstract(TInterfacedObject)
  private
    FLock: TCriticalSection;

    function TakeSnapshot: TArray<T>;

  protected
    procedure Lock;
    procedure Unlock;

    // Called inside the lock, before items are added.
    procedure GuardRoom(const AddedCount: NativeInt);
    // Empties the collection without waiting for functions that still use the items.
    function TakeAll: TArray<T>;

    // These are called inside the lock. Snapshot returns a new array that the collection does not change afterwards.
    function Snapshot: TArray<T>; virtual; abstract;
    // Empties the collection and hands out what Snapshot would return, so nothing is released inside the lock.
    function DetachAll: TArray<T>; virtual; abstract;
    function ItemCount: Integer; virtual; abstract;

    function EqualityComparer: IEqualityComparer<T>; virtual;

    // False for types other than classes, which are never owned.
    class function IsSameInstance<U>(const Left: U; const Right: U): Boolean; static;

    property CriticalSection: TCriticalSection read FLock;

  public
    constructor Create;
    destructor Destroy; override;

    function Contains(const Value: T): Boolean; virtual;
    function ToArray: TArray<T>;
    function ExtractAll: TArray<T>; virtual;
    function Query: TQuery<T>;
    function GetEnumerator: TSnapshotEnumerator<T>;

    function GetCount: Integer;
    function GetIsEmpty: Boolean;
  end;

implementation

uses
  System.SysUtils,
  Collections4D.DefaultEqualityComparer,
  Collections4D.Exceptions;

{ TBaseCollection<T> }

class function TBaseCollection<T>.IsSameInstance<U>(const Left: U; const Right: U): Boolean;
begin
  // Compares only the references: another thread may have freed an object already, and TValue would read it.
  const HoldsObjects = (GetTypeKind(U) = tkClass);
  Result := HoldsObjects and CompareMem(@Left, @Right, SizeOf(U));
end;

constructor TBaseCollection<T>.Create;
begin
  inherited Create;
  FLock := TCriticalSection.Create;
end;

destructor TBaseCollection<T>.Destroy;
begin
  FLock.Free;
  inherited Destroy;
end;

function TBaseCollection<T>.Contains(const Value: T): Boolean;
begin
  // Compares inside the lock: outside it another thread could free an item while the comparer reads it.
  Lock;
  try
    const Items = TQuery<T>.Create(Snapshot, EqualityComparer);
    Result := Items.Contains(Value);
  finally
    Unlock;
  end;
end;

function TBaseCollection<T>.ToArray: TArray<T>;
begin
  Result := TakeSnapshot;
end;

function TBaseCollection<T>.ExtractAll: TArray<T>;
begin
  Result := TakeAll;
end;

function TBaseCollection<T>.TakeAll: TArray<T>;
begin
  // Assigning Result releases what the variable of the caller held, so that happens outside the lock.
  var Extracted: TArray<T>;
  Lock;
  try
    Extracted := DetachAll;
  finally
    Unlock;
  end;

  Result := Extracted;
end;

function TBaseCollection<T>.Query: TQuery<T>;
begin
  const Items = TakeSnapshot;
  const Comparer = EqualityComparer;
  Result := TQuery<T>.Create(Items, Comparer);
end;

function TBaseCollection<T>.GetEnumerator: TSnapshotEnumerator<T>;
begin
  const Items = TakeSnapshot;
  Result := TSnapshotEnumerator<T>.Create(Items);
end;

function TBaseCollection<T>.GetCount: Integer;
begin
  Lock;
  try
    Result := ItemCount;
  finally
    Unlock;
  end;
end;

function TBaseCollection<T>.GetIsEmpty: Boolean;
begin
  Result := (GetCount = 0);
end;

function TBaseCollection<T>.TakeSnapshot: TArray<T>;
begin
  Lock;
  try
    Result := Snapshot;
  finally
    Unlock;
  end;
end;

procedure TBaseCollection<T>.Lock;
begin
  FLock.Enter;
end;

procedure TBaseCollection<T>.Unlock;
begin
  FLock.Leave;
end;

procedure TBaseCollection<T>.GuardRoom(const AddedCount: NativeInt);
begin
  const HasRoom = (Int64(ItemCount) + AddedCount <= High(Integer));
  if not HasRoom then
    raise ETooManyItems.CreateFmt(TooManyItemsMessage, [High(Integer)]);
end;

function TBaseCollection<T>.EqualityComparer: IEqualityComparer<T>;
begin
  Result := TDefaultEqualityComparer<T>.Resolve(nil);
end;

end.
