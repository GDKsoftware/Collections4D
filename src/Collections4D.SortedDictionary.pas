unit Collections4D.SortedDictionary;

interface

uses
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Dictionary;

type
  // Pairs in key order, searched binary. Keys are equal when the sort comparer returns 0.
  TInterfacedSortedDictionary<K, V> = class(TBaseKeyedCollection<K, V>)
  private
    FItems: TList<TPair<K, V>>;
    FOrder: IComparer<K>;

    // Called inside the lock. Index is the position of the key, or where it belongs when absent.
    function TryFindIndex(const Key: K; out Index: Integer): Boolean;
    // For every item whether it is one of Pairs and still has the same value.
    function MarkUnchanged(const Pairs: TArray<TPair<K, V>>): TArray<Boolean>;

  protected
    function TryFind(const Key: K; out Value: V): Boolean; override;
    procedure StoreNew(const Key: K; const Value: V); override;
    procedure StoreExisting(const Key: K; const Value: V); override;
    function TryDetach(const Key: K; out Pair: TPair<K, V>): Boolean; override;
    procedure DetachUnchanged(const Pairs: TArray<TPair<K, V>>; const Detached: TList<TPair<K, V>>); override;
    function DetachAll: TArray<TPair<K, V>>; override;

    function Snapshot: TArray<TPair<K, V>>; override;
    function ItemCount: Integer; override;

  public
    // A nil comparer means the default order. Only objects can be owned.
    constructor Create(const OwnsValues: Boolean; const Comparer: IComparer<K>);
    destructor Destroy; override;
  end;

implementation

uses
  Collections4D.DefaultOrder,
  Collections4D.Exceptions,
  Collections4D.MarkedItems,
  Collections4D.PairComparer;

{ TInterfacedSortedDictionary<K, V> }

constructor TInterfacedSortedDictionary<K, V>.Create(const OwnsValues: Boolean; const Comparer: IComparer<K>);
begin
  const Order = TDefaultOrder<K>.Resolve(Comparer);
  const PairComparer: IEqualityComparer<TPair<K, V>> = TPairComparer<K, V>.CreateOrdered(Order);
  inherited Create(OwnsValues, PairComparer);
  FOrder := Order;
  FItems := TList<TPair<K, V>>.Create;
end;

destructor TInterfacedSortedDictionary<K, V>.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TInterfacedSortedDictionary<K, V>.TryFind(const Key: K; out Value: V): Boolean;
begin
  var Index: Integer;
  Result := TryFindIndex(Key, Index);
  if Result then
  begin
    Value := FItems[Index].Value;
  end
  else
  begin
    Value := Default(V);
  end;
end;

procedure TInterfacedSortedDictionary<K, V>.StoreNew(const Key: K; const Value: V);
begin
  var Index: Integer;
  TryFindIndex(Key, Index);
  const Pair = TPair<K, V>.Create(Key, Value);
  FItems.Insert(Index, Pair);
end;

procedure TInterfacedSortedDictionary<K, V>.StoreExisting(const Key: K; const Value: V);
begin
  var Index: Integer;
  if not TryFindIndex(Key, Index) then
    raise EInconsistentOrder.Create(InconsistentOrderMessage);

  var Pair := FItems[Index];
  Pair.Value := Value;
  FItems[Index] := Pair;
end;

function TInterfacedSortedDictionary<K, V>.TryDetach(const Key: K; out Pair: TPair<K, V>): Boolean;
begin
  var Index: Integer;
  Result := TryFindIndex(Key, Index);
  if Result then
  begin
    Pair := FItems[Index];
    FItems.Delete(Index);
  end
  else
  begin
    Pair := Default(TPair<K, V>);
  end;
end;

procedure TInterfacedSortedDictionary<K, V>.DetachUnchanged(const Pairs: TArray<TPair<K, V>>; const Detached: TList<TPair<K, V>>);
begin
  const IsUnchanged = MarkUnchanged(Pairs);
  const Removed = TMarkedItems<TPair<K, V>>.Detach(FItems, IsUnchanged);
  Detached.AddRange(Removed);
end;

// Pairs is in key order, just as the items, so one pass is enough.
function TInterfacedSortedDictionary<K, V>.MarkUnchanged(const Pairs: TArray<TPair<K, V>>): TArray<Boolean>;
begin
  SetLength(Result, FItems.Count);
  var Candidate := 0;
  for var Index: Integer := 0 to High(Result) do
  begin
    const Item = FItems[Index];
    while (Candidate < Length(Pairs)) and (FOrder.Compare(Pairs[Candidate].Key, Item.Key) < 0) do
    begin
      Inc(Candidate);
    end;

    const HasPair = (Candidate < Length(Pairs)) and (FOrder.Compare(Pairs[Candidate].Key, Item.Key) = 0);
    if HasPair then
    begin
      Result[Index] := FIdentity.Equals(Item.Value, Pairs[Candidate].Value);
      Inc(Candidate);
    end;
  end;
end;

function TInterfacedSortedDictionary<K, V>.DetachAll: TArray<TPair<K, V>>;
begin
  Result := Snapshot;
  FItems.Clear;
end;

function TInterfacedSortedDictionary<K, V>.Snapshot: TArray<TPair<K, V>>;
begin
  Result := FItems.ToArray;
end;

function TInterfacedSortedDictionary<K, V>.ItemCount: Integer;
begin
  Result := Integer(FItems.Count);
end;

function TInterfacedSortedDictionary<K, V>.TryFindIndex(const Key: K; out Index: Integer): Boolean;
begin
  var Lower := 0;
  var Upper := ItemCount;
  while Lower < Upper do
  begin
    const Middle = Lower + (Upper - Lower) div 2;
    const Order = FOrder.Compare(FItems.List[Middle].Key, Key);
    const IsMatch = (Order = 0);
    if IsMatch then
    begin
      Index := Middle;
      Exit(True);
    end;

    const IsBeforeKey = (Order < 0);
    if IsBeforeKey then
    begin
      Lower := Middle + 1;
    end
    else
    begin
      Upper := Middle;
    end;
  end;

  Index  := Lower;
  Result := False;
end;

end.
