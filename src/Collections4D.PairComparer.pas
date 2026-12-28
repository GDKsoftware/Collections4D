unit Collections4D.PairComparer;

interface

uses
  System.Generics.Defaults,
  System.Generics.Collections;

type
  // Compares pairs by content: keys with the key comparer, values with the default comparer.
  // The default comparer of a record compares memory, which fails for members such as strings.
  TPairComparer<K, V> = class(TInterfacedObject, IEqualityComparer<TPair<K, V>>)
  private
    FKeys: IEqualityComparer<K>;
    FValues: IEqualityComparer<V>;

  public
    constructor Create; overload;
    // A nil comparer means the default one.
    constructor Create(const KeyComparer: IEqualityComparer<K>); overload;
    // Keys are equal when they have the same place in the sort order.
    constructor CreateOrdered(const KeyOrder: IComparer<K>);

    function Equals(const Left: TPair<K, V>; const Right: TPair<K, V>): Boolean; reintroduce;
    function GetHashCode(const Value: TPair<K, V>): Integer; reintroduce;
  end;

implementation

uses
  Collections4D.DefaultEqualityComparer,
  Collections4D.Hashing;

{ TPairComparer<K, V> }

constructor TPairComparer<K, V>.Create;
begin
  Create(nil);
end;

constructor TPairComparer<K, V>.Create(const KeyComparer: IEqualityComparer<K>);
begin
  inherited Create;
  FKeys   := TDefaultEqualityComparer<K>.Resolve(KeyComparer);
  FValues := TDefaultEqualityComparer<V>.Resolve(nil);
end;

constructor TPairComparer<K, V>.CreateOrdered(const KeyOrder: IComparer<K>);
begin
  // A sort order gives no hash that agrees with it, so every key gets the same one.
  const KeyComparer = TEqualityComparer<K>.Construct(
    function(const Left, Right: K): Boolean
    begin
      Result := (KeyOrder.Compare(Left, Right) = 0);
    end,
    function(const Value: K): Integer
    begin
      Result := 0;
    end);
  Create(KeyComparer);
end;

function TPairComparer<K, V>.Equals(const Left: TPair<K, V>; const Right: TPair<K, V>): Boolean;
begin
  Result := FKeys.Equals(Left.Key, Right.Key) and FValues.Equals(Left.Value, Right.Value);
end;

function TPairComparer<K, V>.GetHashCode(const Value: TPair<K, V>): Integer;
begin
  const KeyHash = FKeys.GetHashCode(Value.Key);
  const ValueHash = FValues.GetHashCode(Value.Value);
  Result := TKeyedHash.Combine(KeyHash, ValueHash);
end;

end.
