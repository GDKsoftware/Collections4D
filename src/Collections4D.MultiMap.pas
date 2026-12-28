unit Collections4D.MultiMap;

interface

uses
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Interfaces,
  Collections4D.Collection.Base;

type
  // Hashed by key; every key holds its values in the order in which they were added.
  // Values are freed and managed keys and values released outside the lock: that can run code of the caller.
  TInterfacedMultiMap<K, V> = class(TBaseCollection<TPair<K, V>>, IReadOnlyCollection<TPair<K, V>>, IMultiMap<K, V>)
  private type
    // Holds the key too, because the RTL dictionary cannot hand out the key it stored.
    TBucket = class
    private
      FKey: K;
      FValues: TList<V>;

    public
      constructor Create(const Key: K);
      destructor Destroy; override;

      property Key: K read FKey;
      property Values: TList<V> read FValues;
    end;

  private
    FBuckets: TDictionary<K, TBucket>;
    FKeyComparer: IEqualityComparer<K>;
    FValueComparer: IEqualityComparer<V>;
    FPairComparer: IEqualityComparer<TPair<K, V>>;
    FPairCount: Integer;
    FOwnsValues: Boolean;

    function GetItems(const Key: K): TArray<V>;

    // These are called inside the lock.
    procedure AddBucket(const Key: K; const Value: V);
    function TryFindValue(const Bucket: TBucket; const Value: V; out Index: Integer): Boolean;
    procedure DetachBucket(const Bucket: TBucket);

    // Both remove without freeing the values.
    function TryDetachValue(const Key: K; const Value: V; out Detached: V): Boolean;
    function TryDetachKey(const Key: K; out Values: TArray<V>): Boolean;

    procedure ReleaseOwned(const Values: TArray<V>);

  protected
    function Snapshot: TArray<TPair<K, V>>; override;
    function DetachAll: TArray<TPair<K, V>>; override;
    function ItemCount: Integer; override;
    function EqualityComparer: IEqualityComparer<TPair<K, V>>; override;

  public
    // A nil comparer means the default one. Only objects can be owned.
    constructor Create(const OwnsValues: Boolean; const Comparer: IEqualityComparer<K>);
    destructor Destroy; override;
    procedure BeforeDestruction; override;

    function Contains(const Value: TPair<K, V>): Boolean; override;
    function ContainsKey(const Key: K): Boolean;
    function Keys: TArray<K>;

    procedure Add(const Key: K; const Value: V);
    function Remove(const Key: K; const Value: V): Boolean;
    function RemoveKey(const Key: K): Boolean;
    function Extract(const Key: K; const Value: V): V;
    function ExtractKey(const Key: K): TArray<V>;
    procedure Clear;
  end;

implementation

uses
  Collections4D.DefaultEqualityComparer,
  Collections4D.Exceptions,
  Collections4D.OwnedValues,
  Collections4D.PairComparer;

{ TInterfacedMultiMap<K, V>.TBucket }

constructor TInterfacedMultiMap<K, V>.TBucket.Create(const Key: K);
begin
  inherited Create;
  FKey    := Key;
  FValues := TList<V>.Create;
end;

destructor TInterfacedMultiMap<K, V>.TBucket.Destroy;
begin
  FValues.Free;
  inherited Destroy;
end;

{ TInterfacedMultiMap<K, V> }

constructor TInterfacedMultiMap<K, V>.Create(const OwnsValues: Boolean; const Comparer: IEqualityComparer<K>);
begin
  inherited Create;
  FOwnsValues    := OwnsValues;
  FKeyComparer   := TDefaultEqualityComparer<K>.Resolve(Comparer);
  FValueComparer := TDefaultEqualityComparer<V>.Resolve(nil);
  FPairComparer  := TPairComparer<K, V>.Create(FKeyComparer);
  FBuckets       := TDictionary<K, TBucket>.Create(FKeyComparer);
end;

destructor TInterfacedMultiMap<K, V>.Destroy;
begin
  FBuckets.Free;
  inherited Destroy;
end;

// Runs before any destructor, and not when the constructor failed.
procedure TInterfacedMultiMap<K, V>.BeforeDestruction;
begin
  inherited BeforeDestruction;
  Clear;
end;

function TInterfacedMultiMap<K, V>.Contains(const Value: TPair<K, V>): Boolean;
begin
  Lock;
  try
    var Bucket: TBucket;
    var Index: Integer;
    Result := FBuckets.TryGetValue(Value.Key, Bucket) and TryFindValue(Bucket, Value.Value, Index);
  finally
    Unlock;
  end;
end;

function TInterfacedMultiMap<K, V>.ContainsKey(const Key: K): Boolean;
begin
  Lock;
  try
    Result := FBuckets.ContainsKey(Key);
  finally
    Unlock;
  end;
end;

function TInterfacedMultiMap<K, V>.Keys: TArray<K>;
begin
  var Found: TArray<K>;
  Lock;
  try
    Found := FBuckets.Keys.ToArray;
  finally
    Unlock;
  end;

  Result := Found;
end;

procedure TInterfacedMultiMap<K, V>.Add(const Key: K; const Value: V);
begin
  Lock;
  try
    GuardRoom(1);
    var Bucket: TBucket;
    if FBuckets.TryGetValue(Key, Bucket) then
    begin
      Bucket.Values.Add(Value);
    end
    else
    begin
      AddBucket(Key, Value);
    end;
    Inc(FPairCount);
  finally
    Unlock;
  end;
end;

procedure TInterfacedMultiMap<K, V>.AddBucket(const Key: K; const Value: V);
begin
  const Bucket = TBucket.Create(Key);
  try
    Bucket.Values.Add(Value);
    FBuckets.Add(Key, Bucket);
  except
    Bucket.Free;
    raise;
  end;
end;

function TInterfacedMultiMap<K, V>.Remove(const Key: K; const Value: V): Boolean;
begin
  var Removed: V;
  Result := TryDetachValue(Key, Value, Removed);
  if Result then
  begin
    ReleaseOwned([Removed]);
  end;
end;

function TInterfacedMultiMap<K, V>.RemoveKey(const Key: K): Boolean;
begin
  var Removed: TArray<V>;
  Result := TryDetachKey(Key, Removed);
  ReleaseOwned(Removed);
end;

function TInterfacedMultiMap<K, V>.Extract(const Key: K; const Value: V): V;
begin
  if not TryDetachValue(Key, Value, Result) then
    raise EKeyNotFound.Create(ItemNotFoundMessage);
end;

function TInterfacedMultiMap<K, V>.ExtractKey(const Key: K): TArray<V>;
begin
  TryDetachKey(Key, Result);
end;

procedure TInterfacedMultiMap<K, V>.Clear;
begin
  const Discarded = TakeAll;

  var Values: TArray<V>;
  SetLength(Values, Length(Discarded));
  for var Index: Integer := 0 to High(Discarded) do
  begin
    Values[Index] := Discarded[Index].Value;
  end;
  ReleaseOwned(Values);
end;

function TInterfacedMultiMap<K, V>.TryDetachValue(const Key: K; const Value: V; out Detached: V): Boolean;
begin
  // Declared outside the lock, so nothing is released before the lock is left.
  var Removed := Default(V);
  var Emptied: TBucket := nil;
  Lock;
  try
    var Bucket: TBucket;
    var Index: Integer;
    Result := FBuckets.TryGetValue(Key, Bucket) and TryFindValue(Bucket, Value, Index);
    if Result then
    begin
      Removed := Bucket.Values[Index];
      Bucket.Values.Delete(Index);
      Dec(FPairCount);

      const IsLastValue = (Bucket.Values.Count = 0);
      if IsLastValue then
      begin
        DetachBucket(Bucket);
        Emptied := Bucket;
      end;
    end;
  finally
    Unlock;
  end;

  Detached := Removed;
  Emptied.Free;
end;

function TInterfacedMultiMap<K, V>.TryDetachKey(const Key: K; out Values: TArray<V>): Boolean;
begin
  var Detached: TArray<V>;
  var Bucket: TBucket := nil;
  Lock;
  try
    Result := FBuckets.TryGetValue(Key, Bucket);
    if Result then
    begin
      Detached := Bucket.Values.ToArray;
      DetachBucket(Bucket);
      Dec(FPairCount, Integer(Length(Detached)));
    end;
  finally
    Unlock;
  end;

  Values := Detached;
  Bucket.Free;
end;

function TInterfacedMultiMap<K, V>.Snapshot: TArray<TPair<K, V>>;
begin
  SetLength(Result, FPairCount);

  var Position := 0;
  for var Bucket in FBuckets.Values do
  begin
    for var Value in Bucket.Values do
    begin
      Result[Position] := TPair<K, V>.Create(Bucket.Key, Value);
      Inc(Position);
    end;
  end;
end;

// The result refers to every key and value, so freeing the buckets releases nothing.
function TInterfacedMultiMap<K, V>.DetachAll: TArray<TPair<K, V>>;
begin
  Result := Snapshot;
  for var Bucket in FBuckets.Values do
  begin
    Bucket.Free;
  end;
  FBuckets.Clear;
  FPairCount := 0;
end;

function TInterfacedMultiMap<K, V>.ItemCount: Integer;
begin
  Result := FPairCount;
end;

function TInterfacedMultiMap<K, V>.EqualityComparer: IEqualityComparer<TPair<K, V>>;
begin
  Result := FPairComparer;
end;

function TInterfacedMultiMap<K, V>.GetItems(const Key: K): TArray<V>;
begin
  var Found: TArray<V>;
  Lock;
  try
    var Bucket: TBucket;
    if FBuckets.TryGetValue(Key, Bucket) then
    begin
      Found := Bucket.Values.ToArray;
    end;
  finally
    Unlock;
  end;

  Result := Found;
end;

function TInterfacedMultiMap<K, V>.TryFindValue(const Bucket: TBucket; const Value: V; out Index: Integer): Boolean;
begin
  for var Position := 0 to Integer(Bucket.Values.Count) - 1 do
  begin
    if FValueComparer.Equals(Bucket.Values[Position], Value) then
    begin
      Index := Position;
      Exit(True);
    end;
  end;

  Index  := 0;
  Result := False;
end;

// The bucket keeps its own reference to the key, so removing it here releases nothing.
procedure TInterfacedMultiMap<K, V>.DetachBucket(const Bucket: TBucket);
begin
  FBuckets.Remove(Bucket.Key);
end;

procedure TInterfacedMultiMap<K, V>.ReleaseOwned(const Values: TArray<V>);
begin
  if FOwnsValues then
  begin
    TOwnedValues<V>.FreeInstances(Values);
  end;
end;

end.
