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
    FItems: TArray<TPair<K, V>>;
    FOrder: IComparer<K>;

    class function ResolveOrder(const Comparer: IComparer<K>): IComparer<K>; static;

    // Called inside the lock. Index is the position of the key, or where it belongs when absent.
    function TryFindIndex(const Key: K; out Index: Integer): Boolean;

  protected
    function TryFind(const Key: K; out Value: V): Boolean; override;
    procedure StoreNew(const Key: K; const Value: V); override;
    procedure StoreExisting(const Key: K; const Value: V); override;
    function TryDetach(const Key: K; out Pair: TPair<K, V>): Boolean; override;
    function DetachUnchanged(const Pairs: TArray<TPair<K, V>>): TArray<TPair<K, V>>; override;
    function DetachAll: TArray<TPair<K, V>>; override;

    function Snapshot: TArray<TPair<K, V>>; override;
    function ItemCount: Integer; override;

  public
    // A nil comparer means TComparer<K>.Default. Only objects can be owned.
    constructor Create(const OwnsValues: Boolean; const Comparer: IComparer<K>);
  end;

implementation

uses
  Collections4D.PairComparer;

{ TInterfacedSortedDictionary<K, V> }

class function TInterfacedSortedDictionary<K, V>.ResolveOrder(const Comparer: IComparer<K>): IComparer<K>;
begin
  Result := Comparer;
  if not Assigned(Result) then
  begin
    Result := TComparer<K>.Default;
  end;
end;

constructor TInterfacedSortedDictionary<K, V>.Create(const OwnsValues: Boolean; const Comparer: IComparer<K>);
begin
  const Order = ResolveOrder(Comparer);
  const PairComparer: IEqualityComparer<TPair<K, V>> = TPairComparer<K, V>.CreateOrdered(Order);
  inherited Create(OwnsValues, PairComparer);
  FOrder := Order;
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
  System.Insert(Pair, FItems, Index);
end;

procedure TInterfacedSortedDictionary<K, V>.StoreExisting(const Key: K; const Value: V);
begin
  var Index: Integer;
  TryFindIndex(Key, Index);
  FItems[Index].Value := Value;
end;

function TInterfacedSortedDictionary<K, V>.TryDetach(const Key: K; out Pair: TPair<K, V>): Boolean;
begin
  var Index: Integer;
  Result := TryFindIndex(Key, Index);
  if Result then
  begin
    Pair := FItems[Index];
    System.Delete(FItems, Index, 1);
  end
  else
  begin
    Pair := Default(TPair<K, V>);
  end;
end;

// Pairs is in key order, just as the items, so one pass is enough; removing them one by one would take quadratic time.
function TInterfacedSortedDictionary<K, V>.DetachUnchanged(const Pairs: TArray<TPair<K, V>>): TArray<TPair<K, V>>;
begin
  SetLength(Result, Length(Pairs));
  var DetachedCount := 0;
  var KeptCount := 0;
  var Candidate := 0;
  for var Item in FItems do
  begin
    while (Candidate < Length(Pairs)) and (FOrder.Compare(Pairs[Candidate].Key, Item.Key) < 0) do
    begin
      Inc(Candidate);
    end;

    const IsUnchanged = ((Candidate < Length(Pairs)) and
                         (FOrder.Compare(Pairs[Candidate].Key, Item.Key) = 0) and
                         FIdentity.Equals(Item.Value, Pairs[Candidate].Value));
    if IsUnchanged then
    begin
      Result[DetachedCount] := Item;
      Inc(DetachedCount);
    end
    else
    begin
      FItems[KeptCount] := Item;
      Inc(KeptCount);
    end;
  end;

  SetLength(FItems, KeptCount);
  SetLength(Result, DetachedCount);
end;

function TInterfacedSortedDictionary<K, V>.DetachAll: TArray<TPair<K, V>>;
begin
  Result := FItems;
  FItems := nil;
end;

function TInterfacedSortedDictionary<K, V>.Snapshot: TArray<TPair<K, V>>;
begin
  Result := Copy(FItems);
end;

function TInterfacedSortedDictionary<K, V>.ItemCount: Integer;
begin
  Result := Integer(Length(FItems));
end;

function TInterfacedSortedDictionary<K, V>.TryFindIndex(const Key: K; out Index: Integer): Boolean;
begin
  var Lower := 0;
  var Upper := ItemCount;
  while Lower < Upper do
  begin
    const Middle = Lower + (Upper - Lower) div 2;
    const Order = FOrder.Compare(FItems[Middle].Key, Key);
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
