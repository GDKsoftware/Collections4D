unit Collections4D.Dictionary;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Interfaces,
  Collections4D.OwnedValues,
  Collections4D.Collection.Base;

type
  // Shared by the dictionaries; the descendant decides how the pairs are stored.
  // Values are freed and managed keys and values released outside the lock: that can run code of the caller.
  // Every local that holds a removed or replaced item therefore lives until after Unlock.
  TBaseKeyedCollection<K, V> = class abstract(TBaseCollection<TPair<K, V>>, IReadOnlyCollection<TPair<K, V>>, IReadOnlyDictionary<K, V>,
                                              IDictionary<K, V>)
  private
    FOwned: TOwnedValues<V>;
    FPairComparer: IEqualityComparer<TPair<K, V>>;
    // Counts the stored values, so an update can see that nothing was stored since it read its value.
    FStoreCount: Int64;

    class function ReadValues(const Pairs: TArray<TPair<K, V>>): TArray<V>; static;

    function GetItem(const Key: K): V;
    procedure SetItem(const Key: K; const Value: V);

    // Called inside the lock.
    procedure Store(const Key: K; const Value: V; const IsPresent: Boolean);

    // Returns what the dictionary holds now: Created, or the value that was stored under the key meanwhile.
    function StoreCreated(const Key: K; const Created: V): V;
    function IsOwnedUnder(const Key: K; const Value: V): Boolean;
    // One attempt; False when another thread changed the value of the key while Update ran.
    function TryAddOrUpdate(const Key: K; const NewValue: V; const CanStoreNewValue: Boolean; const Update: TFunc<V, V>; out Stored: V): Boolean;
    // Reads the value, which the current thread then uses until it unpins it.
    function TryPin(const Key: K; out Value: V; out StoreCount: Int64): Boolean;
    function TryStoreUpdated(const Key: K; const NewValue: V; const Seen: V; const SeenStoreCount: Int64; const Updated: V): Boolean;
    // Stores Updated only when the key still is as it was read.
    function TryStoreUnchanged(const Key: K; const WasPresent: Boolean; const Seen: V; const SeenStoreCount: Int64; const Updated: V): Boolean;

    // Returns the pairs, whose values the current thread then uses until it unpins them.
    function TakePinnedSnapshot: TArray<TPair<K, V>>;
    // Returns the number of removed pairs.
    function RemoveUnchanged(const Pairs: TArray<TPair<K, V>>): Integer;

    procedure ReleaseValue(const Value: V);
    // For a value that could not be stored; the function that made it can have stored it elsewhere in the dictionary.
    procedure ReleaseUnstored(const Value: V);

  protected
    FIdentity: IEqualityComparer<V>;

    // All of these are called inside the lock. An out parameter is Default when the key is absent.
    function TryFind(const Key: K; out Value: V): Boolean; virtual; abstract;
    // The key is absent.
    procedure StoreNew(const Key: K; const Value: V); virtual; abstract;
    // The key is present; the stored key stays.
    procedure StoreExisting(const Key: K; const Value: V); virtual; abstract;
    // Hands out the stored pair, so the caller decides when the stored key is released.
    function TryDetach(const Key: K; out Pair: TPair<K, V>): Boolean; virtual; abstract;
    // Moves the pairs that still have the same value to Detached. That also holds them when a comparer raises halfway.
    procedure DetachUnchanged(const Pairs: TArray<TPair<K, V>>; const Detached: TList<TPair<K, V>>); virtual;

    function EqualityComparer: IEqualityComparer<TPair<K, V>>; override;

  public
    constructor Create(const OwnsValues: Boolean; const PairComparer: IEqualityComparer<TPair<K, V>>);
    destructor Destroy; override;
    procedure BeforeDestruction; override;

    function Contains(const Value: TPair<K, V>): Boolean; override;
    function TryGetValue(const Key: K; out Value: V): Boolean;
    function ContainsKey(const Key: K): Boolean;
    function Keys: TArray<K>;
    function Values: TArray<V>;

    procedure Add(const Key: K; const Value: V);
    function TryAdd(const Key: K; const Value: V): Boolean;
    procedure AddOrSet(const Key: K; const Value: V);
    function GetOrAdd(const Key: K; const Factory: TFunc<K, V>): V;
    function AddOrUpdate(const Key: K; const NewValue: V; const Update: TFunc<V, V>): V;

    function Remove(const Key: K): Boolean;
    function RemoveAll(const Predicate: TPredicate<TPair<K, V>>): Integer;
    function TryExtract(const Key: K; out Value: V): Boolean;
    function ExtractAll: TArray<TPair<K, V>>; override;
    procedure Clear;

    function AsReadOnly: IReadOnlyDictionary<K, V>;
  end;

  // Hashed by key.
  TInterfacedDictionary<K, V> = class(TBaseKeyedCollection<K, V>)
  private
    // Holds the pair as value, because the RTL dictionary cannot hand out the key it stored.
    FItems: TDictionary<K, TPair<K, V>>;

  protected
    function TryFind(const Key: K; out Value: V): Boolean; override;
    procedure StoreNew(const Key: K; const Value: V); override;
    procedure StoreExisting(const Key: K; const Value: V); override;
    function TryDetach(const Key: K; out Pair: TPair<K, V>): Boolean; override;
    function DetachAll: TArray<TPair<K, V>>; override;

    function Snapshot: TArray<TPair<K, V>>; override;
    function ItemCount: Integer; override;

  public
    // A nil comparer means the default one. Only objects can be owned.
    constructor Create(const OwnsValues: Boolean; const Comparer: IEqualityComparer<K>);
    destructor Destroy; override;
  end;

implementation

uses
  Collections4D.DefaultEqualityComparer,
  Collections4D.Exceptions,
  Collections4D.IdentityComparer,
  Collections4D.PairComparer,
  Collections4D.Query,
  Collections4D.ReadOnly;

{ TBaseKeyedCollection<K, V> }

class function TBaseKeyedCollection<K, V>.ReadValues(const Pairs: TArray<TPair<K, V>>): TArray<V>;
begin
  SetLength(Result, Length(Pairs));
  for var Index: Integer := 0 to High(Pairs) do
  begin
    Result[Index] := Pairs[Index].Value;
  end;
end;

constructor TBaseKeyedCollection<K, V>.Create(const OwnsValues: Boolean; const PairComparer: IEqualityComparer<TPair<K, V>>);
begin
  inherited Create;
  FOwned        := TOwnedValues<V>.Create(OwnsValues, CriticalSection);
  FPairComparer := PairComparer;
  FIdentity     := TIdentityComparer<V>.Create;
end;

destructor TBaseKeyedCollection<K, V>.Destroy;
begin
  FOwned.Free;
  inherited Destroy;
end;

// Runs before any destructor, so the storage of the descendant still exists.
procedure TBaseKeyedCollection<K, V>.BeforeDestruction;
begin
  inherited BeforeDestruction;
  Clear;
end;

function TBaseKeyedCollection<K, V>.Contains(const Value: TPair<K, V>): Boolean;
begin
  // Compares inside the lock: outside it another thread could free the stored value while the comparer reads it.
  Lock;
  try
    var Stored: V;
    if not TryFind(Value.Key, Stored) then
      Exit(False);

    // The key matches already; the pair comparer now decides on the value, as it does in a query.
    const StoredPair = TPair<K, V>.Create(Value.Key, Stored);
    Result := FPairComparer.Equals(StoredPair, Value);
  finally
    Unlock;
  end;
end;

function TBaseKeyedCollection<K, V>.TryGetValue(const Key: K; out Value: V): Boolean;
begin
  var Stored: V;
  Lock;
  try
    Result := TryFind(Key, Stored);
  finally
    Unlock;
  end;

  Value := Stored;
end;

function TBaseKeyedCollection<K, V>.ContainsKey(const Key: K): Boolean;
begin
  var Stored: V;
  Result := TryGetValue(Key, Stored);
end;

function TBaseKeyedCollection<K, V>.Keys: TArray<K>;
begin
  const Pairs = ToArray;
  SetLength(Result, Length(Pairs));
  for var Index: Integer := 0 to High(Pairs) do
  begin
    Result[Index] := Pairs[Index].Key;
  end;
end;

function TBaseKeyedCollection<K, V>.Values: TArray<V>;
begin
  const Pairs = ToArray;
  Result := ReadValues(Pairs);
end;

procedure TBaseKeyedCollection<K, V>.Add(const Key: K; const Value: V);
begin
  if not TryAdd(Key, Value) then
    raise EDuplicateKey.Create(DuplicateKeyMessage);
end;

function TBaseKeyedCollection<K, V>.TryAdd(const Key: K; const Value: V): Boolean;
begin
  var Existing: V;
  Lock;
  try
    Result := not TryFind(Key, Existing);
    if Result then
    begin
      Store(Key, Value, False);
    end;
  finally
    Unlock;
  end;
end;

procedure TBaseKeyedCollection<K, V>.AddOrSet(const Key: K; const Value: V);
begin
  var Replaced: V;
  var IsReplacing: Boolean;
  Lock;
  try
    IsReplacing := TryFind(Key, Replaced);
    Store(Key, Value, IsReplacing);
  finally
    Unlock;
  end;

  const LeavesDictionary = IsReplacing and not IsSameInstance<V>(Replaced, Value);
  if LeavesDictionary then
  begin
    ReleaseValue(Replaced);
  end;
end;

function TBaseKeyedCollection<K, V>.GetOrAdd(const Key: K; const Factory: TFunc<K, V>): V;
begin
  var Stored: V;
  if TryGetValue(Key, Stored) then
    Exit(Stored);

  const Created = Factory(Key);
  try
    Stored := StoreCreated(Key, Created);
  except
    ReleaseUnstored(Created);
    raise;
  end;

  if not IsSameInstance<V>(Stored, Created) then
  begin
    ReleaseValue(Created);
  end;
  Result := Stored;
end;

function TBaseKeyedCollection<K, V>.StoreCreated(const Key: K; const Created: V): V;
begin
  var Current: V;
  Lock;
  try
    const IsStoredMeanwhile = TryFind(Key, Current);
    if not IsStoredMeanwhile then
    begin
      Store(Key, Created, False);
      Current := Created;
    end;
  finally
    Unlock;
  end;

  Result := Current;
end;

function TBaseKeyedCollection<K, V>.AddOrUpdate(const Key: K; const NewValue: V; const Update: TFunc<V, V>): V;
const
  MaxAttemptCount = 1000;
begin
  // The caller can pass the object that is stored already. The dictionary owns it then, so it is not freed here.
  const IsOwnedAlready = IsOwnedUnder(Key, NewValue);

  var Stored := Default(V);
  try
    var AttemptCount := 1;
    while not TryAddOrUpdate(Key, NewValue, not IsOwnedAlready, Update, Stored) do
    begin
      const IsLastAttempt = (AttemptCount = MaxAttemptCount);
      if IsLastAttempt then
        raise EUpdateConflict.CreateFmt(UpdateConflictMessage, [AttemptCount]);

      Inc(AttemptCount);
    end;
  finally
    // Also reached when Update raised.
    const IsUnused = not (IsOwnedAlready or IsSameInstance<V>(NewValue, Stored));
    if IsUnused then
    begin
      ReleaseValue(NewValue);
    end;
  end;

  Result := Stored;
end;

function TBaseKeyedCollection<K, V>.IsOwnedUnder(const Key: K; const Value: V): Boolean;
begin
  const IsObject = FOwned.IsOwning and not IsSameInstance<V>(Value, Default(V));
  if not IsObject then
    Exit(False);

  var Stored: V;
  Result := TryGetValue(Key, Stored) and IsSameInstance<V>(Stored, Value);
end;

function TBaseKeyedCollection<K, V>.TryAddOrUpdate(const Key: K; const NewValue: V; const CanStoreNewValue: Boolean; const Update: TFunc<V, V>; out Stored: V): Boolean;
begin
  Stored := Default(V);

  var Seen: V;
  var SeenStoreCount: Int64;
  const WasPresent = TryPin(Key, Seen, SeenStoreCount);
  if WasPresent then
  begin
    try
      const Updated = Update(Seen);
      Result := TryStoreUpdated(Key, NewValue, Seen, SeenStoreCount, Updated);
      if Result then
      begin
        Stored := Updated;
      end;
    finally
      FOwned.Unpin([Seen]);
    end;
    Exit;
  end;

  // Whoever removed the key also freed or took over the object, so it cannot be stored again.
  if not CanStoreNewValue then
    raise EKeyNotFound.Create(KeyNotFoundMessage);

  Result := TryStoreUnchanged(Key, False, Seen, SeenStoreCount, NewValue);
  if Result then
  begin
    Stored := NewValue;
  end;
end;

function TBaseKeyedCollection<K, V>.TryPin(const Key: K; out Value: V; out StoreCount: Int64): Boolean;
begin
  Lock;
  try
    Result     := TryFind(Key, Value);
    StoreCount := FStoreCount;
    if Result then
    begin
      FOwned.Pin([Value]);
    end;
  finally
    Unlock;
  end;
end;

function TBaseKeyedCollection<K, V>.TryStoreUpdated(const Key: K; const NewValue: V; const Seen: V; const SeenStoreCount: Int64; const Updated: V): Boolean;
begin
  const IsSeen = IsSameInstance<V>(Seen, Updated);
  const IsCreated = not (IsSeen or IsSameInstance<V>(NewValue, Updated));
  try
    Result := TryStoreUnchanged(Key, True, Seen, SeenStoreCount, Updated);
  except
    if IsCreated then
    begin
      ReleaseUnstored(Updated);
    end;
    raise;
  end;

  const IsReplaced = Result and not IsSeen;
  if IsReplaced then
  begin
    ReleaseValue(Seen);
  end;

  const IsSurplus = IsCreated and not Result;
  if IsSurplus then
  begin
    ReleaseValue(Updated);
  end;
end;

function TBaseKeyedCollection<K, V>.TryStoreUnchanged(const Key: K; const WasPresent: Boolean; const Seen: V; const SeenStoreCount: Int64; const Updated: V): Boolean;
begin
  var Current: V;
  Lock;
  try
    const IsPresent = TryFind(Key, Current);
    // Comparing the value too keeps stores under other keys from causing a new attempt.
    const HasSeenValue = (FStoreCount = SeenStoreCount) or FIdentity.Equals(Current, Seen);
    Result := (IsPresent = WasPresent) and (not IsPresent or HasSeenValue);
    if Result then
    begin
      Store(Key, Updated, IsPresent);
    end;
  finally
    Unlock;
  end;
end;

procedure TBaseKeyedCollection<K, V>.Store(const Key: K; const Value: V; const IsPresent: Boolean);
begin
  Inc(FStoreCount);
  if IsPresent then
  begin
    StoreExisting(Key, Value);
  end
  else
  begin
    GuardRoom(1);
    StoreNew(Key, Value);
  end;
end;

function TBaseKeyedCollection<K, V>.Remove(const Key: K): Boolean;
begin
  var Removed: TPair<K, V>;
  Lock;
  try
    Result := TryDetach(Key, Removed);
  finally
    Unlock;
  end;

  if Result then
  begin
    ReleaseValue(Removed.Value);
  end;
end;

function TBaseKeyedCollection<K, V>.RemoveAll(const Predicate: TPredicate<TPair<K, V>>): Integer;
begin
  const Pairs = TakePinnedSnapshot;
  try
    const Candidates = TQuery<TPair<K, V>>.Create(Pairs);
    const Matches = Candidates.Where(Predicate);
    const Unwanted = Matches.ToArray;
    Result := RemoveUnchanged(Unwanted);
  finally
    const PinnedValues = ReadValues(Pairs);
    FOwned.Unpin(PinnedValues);
  end;
end;

function TBaseKeyedCollection<K, V>.TakePinnedSnapshot: TArray<TPair<K, V>>;
begin
  Lock;
  try
    Result := Snapshot;
    const Pinned = ReadValues(Result);
    FOwned.Pin(Pinned);
  finally
    Unlock;
  end;
end;

function TBaseKeyedCollection<K, V>.RemoveUnchanged(const Pairs: TArray<TPair<K, V>>): Integer;
begin
  const Removed = TList<TPair<K, V>>.Create;
  try
    try
      Lock;
      try
        DetachUnchanged(Pairs, Removed);
      finally
        Unlock;
      end;
    finally
      const RemovedValues = ReadValues(Removed.ToArray);
      FOwned.Release(RemovedValues);
    end;
    Result := Integer(Removed.Count);
  finally
    Removed.Free;
  end;
end;

procedure TBaseKeyedCollection<K, V>.DetachUnchanged(const Pairs: TArray<TPair<K, V>>; const Detached: TList<TPair<K, V>>);
begin
  for var Pair in Pairs do
  begin
    var Current: V;
    const IsUnchanged = TryFind(Pair.Key, Current) and FIdentity.Equals(Current, Pair.Value);
    if not IsUnchanged then
      Continue;

    var Removed: TPair<K, V>;
    if TryDetach(Pair.Key, Removed) then
    begin
      Detached.Add(Removed);
    end;
  end;
end;

function TBaseKeyedCollection<K, V>.TryExtract(const Key: K; out Value: V): Boolean;
begin
  var Extracted: TPair<K, V>;
  Lock;
  try
    Result := TryDetach(Key, Extracted);
  finally
    Unlock;
  end;

  if Result then
  begin
    FOwned.AwaitUnused([Extracted.Value]);
  end;
  Value := Extracted.Value;
end;

function TBaseKeyedCollection<K, V>.ExtractAll: TArray<TPair<K, V>>;
begin
  const Extracted = TakeAll;
  const ExtractedValues = ReadValues(Extracted);
  FOwned.AwaitUnused(ExtractedValues);
  Result := Extracted;
end;

procedure TBaseKeyedCollection<K, V>.Clear;
begin
  const Discarded = TakeAll;
  const DiscardedValues = ReadValues(Discarded);
  FOwned.Release(DiscardedValues);
end;

function TBaseKeyedCollection<K, V>.AsReadOnly: IReadOnlyDictionary<K, V>;
begin
  Result := TReadOnlyDictionary<K, V>.Create(Self);
end;

function TBaseKeyedCollection<K, V>.EqualityComparer: IEqualityComparer<TPair<K, V>>;
begin
  Result := FPairComparer;
end;

function TBaseKeyedCollection<K, V>.GetItem(const Key: K): V;
begin
  if not TryGetValue(Key, Result) then
    raise EKeyNotFound.Create(KeyNotFoundMessage);
end;

procedure TBaseKeyedCollection<K, V>.SetItem(const Key: K; const Value: V);
begin
  AddOrSet(Key, Value);
end;

procedure TBaseKeyedCollection<K, V>.ReleaseUnstored(const Value: V);
begin
  for var Stored in Values do
  begin
    if IsSameInstance<V>(Stored, Value) then
      Exit;
  end;

  ReleaseValue(Value);
end;

procedure TBaseKeyedCollection<K, V>.ReleaseValue(const Value: V);
begin
  FOwned.Release([Value]);
end;

{ TInterfacedDictionary<K, V> }

constructor TInterfacedDictionary<K, V>.Create(const OwnsValues: Boolean; const Comparer: IEqualityComparer<K>);
begin
  const KeyComparer = TDefaultEqualityComparer<K>.Resolve(Comparer);
  const PairComparer: IEqualityComparer<TPair<K, V>> = TPairComparer<K, V>.Create(KeyComparer);
  inherited Create(OwnsValues, PairComparer);
  FItems := TDictionary<K, TPair<K, V>>.Create(KeyComparer);
end;

destructor TInterfacedDictionary<K, V>.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TInterfacedDictionary<K, V>.TryFind(const Key: K; out Value: V): Boolean;
begin
  var Pair: TPair<K, V>;
  Result := FItems.TryGetValue(Key, Pair);
  Value  := Pair.Value;
end;

procedure TInterfacedDictionary<K, V>.StoreNew(const Key: K; const Value: V);
begin
  const Pair = TPair<K, V>.Create(Key, Value);
  FItems.Add(Key, Pair);
end;

procedure TInterfacedDictionary<K, V>.StoreExisting(const Key: K; const Value: V);
begin
  var Pair := FItems[Key];
  Pair.Value := Value;
  FItems[Key] := Pair;
end;

function TInterfacedDictionary<K, V>.TryDetach(const Key: K; out Pair: TPair<K, V>): Boolean;
begin
  Result := FItems.TryGetValue(Key, Pair);
  if Result then
  begin
    FItems.Remove(Key);
  end;
end;

function TInterfacedDictionary<K, V>.DetachAll: TArray<TPair<K, V>>;
begin
  Result := Snapshot;
  FItems.Clear;
end;

function TInterfacedDictionary<K, V>.Snapshot: TArray<TPair<K, V>>;
begin
  Result := FItems.Values.ToArray;
end;

function TInterfacedDictionary<K, V>.ItemCount: Integer;
begin
  Result := Integer(FItems.Count);
end;

end.
