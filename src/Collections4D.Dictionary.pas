unit Collections4D.Dictionary;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Interfaces,
  Collections4D.Collection.Base;

type
  // Shared by the dictionaries; the descendant decides how the pairs are stored.
  // Values are freed and managed keys and values released outside the lock: that can run code of the caller.
  // Every local that holds a removed or replaced item therefore lives until after Unlock.
  TGuardedKeyedCollection<K, V> = class abstract(TBaseCollection<TPair<K, V>>, IReadOnlyCollection<TPair<K, V>>, IReadOnlyDictionary<K, V>,
                                                 IDictionary<K, V>)
  private
    FOwnsValues: Boolean;
    FPairComparer: IEqualityComparer<TPair<K, V>>;

    function GetItem(const Key: K): V;
    procedure SetItem(const Key: K; const Value: V);

    procedure ReleaseValue(const Value: V);
    procedure ReleasePairs(const Pairs: TArray<TPair<K, V>>);

  protected
    // All of these are called inside the lock. An out parameter is Default when the key is absent.
    function TryFind(const Key: K; out Value: V): Boolean; virtual; abstract;
    // The key is absent.
    procedure StoreNew(const Key: K; const Value: V); virtual; abstract;
    // The key is present; the stored key stays.
    procedure StoreExisting(const Key: K; const Value: V); virtual; abstract;
    // Hands out the stored pair, so the caller decides when the stored key is released.
    function TryDetach(const Key: K; out Pair: TPair<K, V>): Boolean; virtual; abstract;
    function DetachAll: TArray<TPair<K, V>>; virtual; abstract;

    function EqualityComparer: IEqualityComparer<TPair<K, V>>; override;

  public
    constructor Create(const OwnsValues: Boolean; const PairComparer: IEqualityComparer<TPair<K, V>>);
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

    function Remove(const Key: K): Boolean;
    function TryExtract(const Key: K; out Value: V): Boolean;
    procedure Clear;

    function AsReadOnly: IReadOnlyDictionary<K, V>;
  end;

  // Hashed by key.
  TGuardedDictionary<K, V> = class(TGuardedKeyedCollection<K, V>)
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
    // A nil comparer means TEqualityComparer<K>.Default. Only objects can be owned.
    constructor Create(const OwnsValues: Boolean; const Comparer: IEqualityComparer<K>);
    destructor Destroy; override;
  end;

implementation

uses
  Collections4D.Exceptions,
  Collections4D.PairComparer,
  Collections4D.ReadOnly;

{ TGuardedKeyedCollection<K, V> }

constructor TGuardedKeyedCollection<K, V>.Create(const OwnsValues: Boolean; const PairComparer: IEqualityComparer<TPair<K, V>>);
begin
  inherited Create;
  FOwnsValues   := OwnsValues;
  FPairComparer := PairComparer;
end;

// Runs before any destructor, so the storage of the descendant still exists.
procedure TGuardedKeyedCollection<K, V>.BeforeDestruction;
begin
  inherited BeforeDestruction;
  Clear;
end;

function TGuardedKeyedCollection<K, V>.Contains(const Value: TPair<K, V>): Boolean;
begin
  var Stored: V;
  var Found: Boolean;
  Lock;
  try
    Found := TryFind(Value.Key, Stored);
  finally
    Unlock;
  end;

  if not Found then
    Exit(False);

  // The key matches already; the pair comparer now decides on the value, as it does in a query.
  const StoredPair = TPair<K, V>.Create(Value.Key, Stored);
  Result := FPairComparer.Equals(StoredPair, Value);
end;

function TGuardedKeyedCollection<K, V>.TryGetValue(const Key: K; out Value: V): Boolean;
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

function TGuardedKeyedCollection<K, V>.ContainsKey(const Key: K): Boolean;
begin
  var Stored: V;
  Result := TryGetValue(Key, Stored);
end;

function TGuardedKeyedCollection<K, V>.Keys: TArray<K>;
begin
  const Pairs = ToArray;
  SetLength(Result, Length(Pairs));
  for var Index: Integer := 0 to High(Pairs) do
  begin
    Result[Index] := Pairs[Index].Key;
  end;
end;

function TGuardedKeyedCollection<K, V>.Values: TArray<V>;
begin
  const Pairs = ToArray;
  SetLength(Result, Length(Pairs));
  for var Index: Integer := 0 to High(Pairs) do
  begin
    Result[Index] := Pairs[Index].Value;
  end;
end;

procedure TGuardedKeyedCollection<K, V>.Add(const Key: K; const Value: V);
begin
  if not TryAdd(Key, Value) then
    raise EDuplicateKey.Create(DuplicateKeyMessage);
end;

function TGuardedKeyedCollection<K, V>.TryAdd(const Key: K; const Value: V): Boolean;
begin
  var Existing: V;
  Lock;
  try
    Result := not TryFind(Key, Existing);
    if Result then
    begin
      StoreNew(Key, Value);
    end;
  finally
    Unlock;
  end;
end;

procedure TGuardedKeyedCollection<K, V>.AddOrSet(const Key: K; const Value: V);
begin
  var Replaced: V;
  var IsReplacing: Boolean;
  Lock;
  try
    IsReplacing := TryFind(Key, Replaced);
    if IsReplacing then
    begin
      StoreExisting(Key, Value);
    end
    else
    begin
      StoreNew(Key, Value);
    end;
  finally
    Unlock;
  end;

  const LeavesDictionary = IsReplacing and not IsSameInstance<V>(Replaced, Value);
  if LeavesDictionary then
  begin
    ReleaseValue(Replaced);
  end;
end;

function TGuardedKeyedCollection<K, V>.GetOrAdd(const Key: K; const Factory: TFunc<K, V>): V;
begin
  var Stored: V;
  if TryGetValue(Key, Stored) then
    Exit(Stored);

  const Created = Factory(Key);

  var IsStoredMeanwhile: Boolean;
  Lock;
  try
    IsStoredMeanwhile := TryFind(Key, Stored);
    if not IsStoredMeanwhile then
    begin
      StoreNew(Key, Created);
    end;
  finally
    Unlock;
  end;

  if not IsStoredMeanwhile then
    Exit(Created);

  if not IsSameInstance<V>(Stored, Created) then
  begin
    ReleaseValue(Created);
  end;
  Result := Stored;
end;

function TGuardedKeyedCollection<K, V>.Remove(const Key: K): Boolean;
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

function TGuardedKeyedCollection<K, V>.TryExtract(const Key: K; out Value: V): Boolean;
begin
  var Extracted: TPair<K, V>;
  Lock;
  try
    Result := TryDetach(Key, Extracted);
  finally
    Unlock;
  end;

  Value := Extracted.Value;
end;

procedure TGuardedKeyedCollection<K, V>.Clear;
begin
  var Discarded: TArray<TPair<K, V>>;
  Lock;
  try
    Discarded := DetachAll;
  finally
    Unlock;
  end;

  ReleasePairs(Discarded);
end;

function TGuardedKeyedCollection<K, V>.AsReadOnly: IReadOnlyDictionary<K, V>;
begin
  Result := TReadOnlyDictionary<K, V>.Create(Self);
end;

function TGuardedKeyedCollection<K, V>.EqualityComparer: IEqualityComparer<TPair<K, V>>;
begin
  Result := FPairComparer;
end;

function TGuardedKeyedCollection<K, V>.GetItem(const Key: K): V;
begin
  if not TryGetValue(Key, Result) then
    raise EKeyNotFound.Create(KeyNotFoundMessage);
end;

procedure TGuardedKeyedCollection<K, V>.SetItem(const Key: K; const Value: V);
begin
  AddOrSet(Key, Value);
end;

procedure TGuardedKeyedCollection<K, V>.ReleaseValue(const Value: V);
begin
  if FOwnsValues then
  begin
    ReleaseInstances<V>([Value]);
  end;
end;

procedure TGuardedKeyedCollection<K, V>.ReleasePairs(const Pairs: TArray<TPair<K, V>>);
begin
  for var Pair in Pairs do
  begin
    ReleaseValue(Pair.Value);
  end;
end;

{ TGuardedDictionary<K, V> }

constructor TGuardedDictionary<K, V>.Create(const OwnsValues: Boolean; const Comparer: IEqualityComparer<K>);
begin
  const PairComparer: IEqualityComparer<TPair<K, V>> = TPairComparer<K, V>.Create(Comparer);
  inherited Create(OwnsValues, PairComparer);
  FItems := TDictionary<K, TPair<K, V>>.Create(Comparer);
end;

destructor TGuardedDictionary<K, V>.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TGuardedDictionary<K, V>.TryFind(const Key: K; out Value: V): Boolean;
begin
  var Pair: TPair<K, V>;
  Result := FItems.TryGetValue(Key, Pair);
  Value  := Pair.Value;
end;

procedure TGuardedDictionary<K, V>.StoreNew(const Key: K; const Value: V);
begin
  const Pair = TPair<K, V>.Create(Key, Value);
  FItems.Add(Key, Pair);
end;

procedure TGuardedDictionary<K, V>.StoreExisting(const Key: K; const Value: V);
begin
  var Pair := FItems[Key];
  Pair.Value := Value;
  FItems[Key] := Pair;
end;

function TGuardedDictionary<K, V>.TryDetach(const Key: K; out Pair: TPair<K, V>): Boolean;
begin
  Result := FItems.TryGetValue(Key, Pair);
  if Result then
  begin
    FItems.Remove(Key);
  end;
end;

function TGuardedDictionary<K, V>.DetachAll: TArray<TPair<K, V>>;
begin
  Result := Snapshot;
  FItems.Clear;
end;

function TGuardedDictionary<K, V>.Snapshot: TArray<TPair<K, V>>;
begin
  Result := FItems.Values.ToArray;
end;

function TGuardedDictionary<K, V>.ItemCount: Integer;
begin
  Result := Integer(FItems.Count);
end;

end.
