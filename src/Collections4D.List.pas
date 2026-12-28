unit Collections4D.List;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Interfaces,
  Collections4D.OwnedValues,
  Collections4D.Collection.Base;

type
  // Shared by the lists with positions; the descendant decides where a new item goes.
  // An owning list frees an object when it leaves the list, except through Extract.
  // Items are released outside the lock: freeing them can run code of the caller.
  TBaseIndexedList<T> = class abstract(TBaseCollection<T>, IReadOnlyCollection<T>, IReadOnlyList<T>)
  private
    FItems: TList<T>;
    FComparer: IEqualityComparer<T>;
    FOwned: TOwnedValues<T>;

    function GetItem(const Index: Integer): T;

    // Called inside the lock.
    procedure GuardIndex(const Index: Integer);

    // Returns the items, which the current thread then uses until it unpins them.
    function TakePinnedSnapshot: TArray<T>;
    // Removes every item once for each time that it occurs in Unwanted, and returns the removed items.
    function DetachUnwanted(const Unwanted: TArray<T>): TArray<T>;
    // Called inside the lock. For every item whether it has to be removed.
    function MarkUnwanted(const Quota: TDictionary<T, Integer>): TArray<Boolean>;
    // How many times each value still has to be removed.
    function CreateQuota(const Unwanted: TArray<T>): TDictionary<T, Integer>;

  protected
    // These are called inside the lock.
    function TryFindIndex(const Value: T; out Index: Integer): Boolean; virtual;
    function ItemAt(const Index: Integer): T;
    procedure InsertAt(const Index: Integer; const Value: T);
    // Replaces all items, without freeing any.
    procedure AdoptItems(const Items: TArray<T>);

    function IsEqual(const Left: T; const Right: T): Boolean;
    procedure ReleaseOwned(const Items: TArray<T>);

    function Snapshot: TArray<T>; override;
    function DetachAll: TArray<T>; override;
    function ItemCount: Integer; override;
    function EqualityComparer: IEqualityComparer<T>; override;

  public
    // Only objects can be owned.
    constructor Create(const OwnsObjects: Boolean); overload;
    // A nil comparer means the default one.
    constructor Create(const OwnsObjects: Boolean; const Comparer: IEqualityComparer<T>); overload;
    destructor Destroy; override;
    procedure BeforeDestruction; override;

    function Contains(const Value: T): Boolean; override;
    function IndexOf(const Value: T): Integer;

    function Remove(const Value: T): Boolean;
    procedure Delete(const Index: Integer);
    function RemoveAll(const Predicate: TPredicate<T>): Integer;
    function Extract(const Value: T): T;
    function ExtractAll: TArray<T>; override;
    procedure Clear;

    function AsReadOnly: IReadOnlyList<T>;
  end;

  TInterfacedList<T> = class(TBaseIndexedList<T>, IReadOnlyCollection<T>, IReadOnlyList<T>, IList<T>)
  private
    procedure SetItem(const Index: Integer; const Value: T);

  public
    function Add(const Value: T): Integer;
    procedure AddRange(const Values: TArray<T>);
    procedure Insert(const Index: Integer; const Value: T);

    procedure Sort; overload;
    procedure Sort(const Comparer: IComparer<T>); overload;
  end;

implementation

uses
  Collections4D.DefaultEqualityComparer,
  Collections4D.DefaultOrder,
  Collections4D.Exceptions,
  Collections4D.IdentityComparer,
  Collections4D.MarkedItems,
  Collections4D.Query,
  Collections4D.ReadOnly,
  Collections4D.StableSort;

{ TBaseIndexedList<T> }

constructor TBaseIndexedList<T>.Create(const OwnsObjects: Boolean);
begin
  Create(OwnsObjects, nil);
end;

constructor TBaseIndexedList<T>.Create(const OwnsObjects: Boolean; const Comparer: IEqualityComparer<T>);
begin
  inherited Create;
  FItems    := TList<T>.Create;
  FOwned    := TOwnedValues<T>.Create(OwnsObjects, CriticalSection);
  FComparer := TDefaultEqualityComparer<T>.Resolve(Comparer);
end;

destructor TBaseIndexedList<T>.Destroy;
begin
  FOwned.Free;
  FItems.Free;
  inherited Destroy;
end;

// Runs before any destructor, and not when the constructor failed.
procedure TBaseIndexedList<T>.BeforeDestruction;
begin
  inherited BeforeDestruction;
  Clear;
end;

function TBaseIndexedList<T>.Contains(const Value: T): Boolean;
begin
  Lock;
  try
    var Index: Integer;
    Result := TryFindIndex(Value, Index);
  finally
    Unlock;
  end;
end;

// -1 for an absent item is the Delphi convention for lists.
function TBaseIndexedList<T>.IndexOf(const Value: T): Integer;
begin
  Lock;
  try
    if not TryFindIndex(Value, Result) then
    begin
      Result := -1;
    end;
  finally
    Unlock;
  end;
end;

function TBaseIndexedList<T>.Remove(const Value: T): Boolean;
begin
  // Declared outside the lock, so the item is not released before the lock is left.
  var Removed: T;
  Lock;
  try
    var Index: Integer;
    Result := TryFindIndex(Value, Index);
    if Result then
    begin
      Removed := FItems[Index];
      FItems.Delete(Index);
    end;
  finally
    Unlock;
  end;

  if Result then
  begin
    ReleaseOwned([Removed]);
  end;
end;

procedure TBaseIndexedList<T>.Delete(const Index: Integer);
begin
  var Removed: T;
  Lock;
  try
    GuardIndex(Index);
    Removed := FItems[Index];
    FItems.Delete(Index);
  finally
    Unlock;
  end;

  ReleaseOwned([Removed]);
end;

function TBaseIndexedList<T>.RemoveAll(const Predicate: TPredicate<T>): Integer;
begin
  const Items = TakePinnedSnapshot;
  try
    const Candidates = TQuery<T>.Create(Items);
    const Matches = Candidates.Where(Predicate);
    if Matches.IsEmpty then
      Exit(0);

    const Unwanted = Matches.ToArray;
    const Removed = DetachUnwanted(Unwanted);
    Result := Integer(Length(Removed));
    ReleaseOwned(Removed);
  finally
    FOwned.Unpin(Items);
  end;
end;

function TBaseIndexedList<T>.TakePinnedSnapshot: TArray<T>;
begin
  Lock;
  try
    Result := Snapshot;
    FOwned.Pin(Result);
  finally
    Unlock;
  end;
end;

// The list may have changed since Unwanted was read, so the items are looked up again.
function TBaseIndexedList<T>.DetachUnwanted(const Unwanted: TArray<T>): TArray<T>;
begin
  // Holds the removed items until the lock is left.
  var Removed: TArray<T>;
  const Quota = CreateQuota(Unwanted);
  try
    Lock;
    try
      const IsUnwanted = MarkUnwanted(Quota);
      Removed := TMarkedItems<T>.Detach(FItems, IsUnwanted);
    finally
      Unlock;
    end;
  finally
    Quota.Free;
  end;

  Result := Removed;
end;

function TBaseIndexedList<T>.MarkUnwanted(const Quota: TDictionary<T, Integer>): TArray<Boolean>;
begin
  SetLength(Result, FItems.Count);
  for var Position: Integer := 0 to High(Result) do
  begin
    const Item = FItems[Position];
    var Remaining: Integer;
    const IsUnwanted = Quota.TryGetValue(Item, Remaining) and (Remaining > 0);
    if IsUnwanted then
    begin
      Quota[Item] := Remaining - 1;
      Result[Position] := True;
    end;
  end;
end;

function TBaseIndexedList<T>.CreateQuota(const Unwanted: TArray<T>): TDictionary<T, Integer>;
begin
  const Identity: IEqualityComparer<T> = TIdentityComparer<T>.Create;
  Result := TDictionary<T, Integer>.Create(Identity);
  try
    for var Item in Unwanted do
    begin
      var Amount: Integer;
      if not Result.TryGetValue(Item, Amount) then
      begin
        Amount := 0;
      end;
      Result.AddOrSetValue(Item, Amount + 1);
    end;
  except
    Result.Free;
    raise;
  end;
end;

function TBaseIndexedList<T>.Extract(const Value: T): T;
begin
  // Assigning Result releases what the variable of the caller held, so that happens outside the lock.
  var Extracted: T;
  var Found: Boolean;
  Lock;
  try
    var Index: Integer;
    Found := TryFindIndex(Value, Index);
    if Found then
    begin
      Extracted := FItems[Index];
      FItems.Delete(Index);
    end;
  finally
    Unlock;
  end;

  if not Found then
    raise EKeyNotFound.Create(ItemNotFoundMessage);

  FOwned.AwaitUnused([Extracted]);
  Result := Extracted;
end;

function TBaseIndexedList<T>.ExtractAll: TArray<T>;
begin
  const Extracted = TakeAll;
  FOwned.AwaitUnused(Extracted);
  Result := Extracted;
end;

procedure TBaseIndexedList<T>.Clear;
begin
  const Discarded = TakeAll;
  ReleaseOwned(Discarded);
end;

function TBaseIndexedList<T>.AsReadOnly: IReadOnlyList<T>;
begin
  Result := TReadOnlyList<T>.Create(Self);
end;

function TBaseIndexedList<T>.Snapshot: TArray<T>;
begin
  Result := FItems.ToArray;
end;

function TBaseIndexedList<T>.DetachAll: TArray<T>;
begin
  Result := Snapshot;
  FItems.Clear;
end;

function TBaseIndexedList<T>.ItemCount: Integer;
begin
  Result := Integer(FItems.Count);
end;

function TBaseIndexedList<T>.EqualityComparer: IEqualityComparer<T>;
begin
  Result := FComparer;
end;

function TBaseIndexedList<T>.GetItem(const Index: Integer): T;
begin
  var Item: T;
  Lock;
  try
    GuardIndex(Index);
    Item := FItems[Index];
  finally
    Unlock;
  end;

  Result := Item;
end;

procedure TBaseIndexedList<T>.GuardIndex(const Index: Integer);
begin
  const IsOutOfRange = (Index < 0) or (Index >= FItems.Count);
  if IsOutOfRange then
    raise EIndexOutOfRange.CreateFmt(IndexOutOfRangeMessage, [Index, FItems.Count]);
end;

function TBaseIndexedList<T>.TryFindIndex(const Value: T; out Index: Integer): Boolean;
begin
  for var Position := 0 to Integer(FItems.Count) - 1 do
  begin
    if FComparer.Equals(FItems[Position], Value) then
    begin
      Index := Position;
      Exit(True);
    end;
  end;

  Index  := 0;
  Result := False;
end;

procedure TBaseIndexedList<T>.ReleaseOwned(const Items: TArray<T>);
begin
  FOwned.Release(Items);
end;

function TBaseIndexedList<T>.ItemAt(const Index: Integer): T;
begin
  Result := FItems[Index];
end;

procedure TBaseIndexedList<T>.InsertAt(const Index: Integer; const Value: T);
begin
  GuardRoom(1);
  FItems.Insert(Index, Value);
end;

procedure TBaseIndexedList<T>.AdoptItems(const Items: TArray<T>);
begin
  const Adopted = TList<T>.Create;
  try
    Adopted.AddRange(Items);
  except
    Adopted.Free;
    raise;
  end;

  FItems.Free;
  FItems := Adopted;
end;

function TBaseIndexedList<T>.IsEqual(const Left: T; const Right: T): Boolean;
begin
  Result := FComparer.Equals(Left, Right);
end;

{ TInterfacedList<T> }

function TInterfacedList<T>.Add(const Value: T): Integer;
begin
  Lock;
  try
    GuardRoom(1);
    Result := Integer(FItems.Add(Value));
  finally
    Unlock;
  end;
end;

procedure TInterfacedList<T>.AddRange(const Values: TArray<T>);
begin
  Lock;
  try
    GuardRoom(Length(Values));
    FItems.AddRange(Values);
  finally
    Unlock;
  end;
end;

procedure TInterfacedList<T>.Insert(const Index: Integer; const Value: T);
begin
  Lock;
  try
    const IsAppend = (Index = FItems.Count);
    if not IsAppend then
    begin
      GuardIndex(Index);
    end;
    InsertAt(Index, Value);
  finally
    Unlock;
  end;
end;

procedure TInterfacedList<T>.Sort;
begin
  Sort(nil);
end;

procedure TInterfacedList<T>.Sort(const Comparer: IComparer<T>);
begin
  const Order = TDefaultOrder<T>.Resolve(Comparer);

  // Declared outside the lock, so nothing is released before the lock is left.
  var Sorted: TArray<T>;
  Lock;
  try
    const SortedCount = ItemCount;
    Sorted := TStableSort<T>.Sort(Snapshot, Order);

    // The lock does not keep out the comparer itself, because it runs on the same thread.
    const IsChanged = (ItemCount <> SortedCount);
    if IsChanged then
      raise ECollectionChanged.Create(ChangedWhileSortingMessage);

    AdoptItems(Sorted);
  finally
    Unlock;
  end;
end;

procedure TInterfacedList<T>.SetItem(const Index: Integer; const Value: T);
begin
  var Replaced: T;
  Lock;
  try
    GuardIndex(Index);
    Replaced      := FItems[Index];
    FItems[Index] := Value;
  finally
    Unlock;
  end;

  const LeavesList = not IsSameInstance<T>(Replaced, Value);
  if LeavesList then
  begin
    ReleaseOwned([Replaced]);
  end;
end;

end.
