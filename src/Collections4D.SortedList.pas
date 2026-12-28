unit Collections4D.SortedList;

interface

uses
  System.Generics.Defaults,
  Collections4D.Interfaces,
  Collections4D.List;

type
  TInterfacedSortedList<T> = class(TBaseIndexedList<T>, IReadOnlyCollection<T>, IReadOnlyList<T>, ISortedList<T>)
  private
    FOrder: IComparer<T>;

    // These are called inside the lock.
    procedure InsertEach(const Values: TArray<T>);
    // Copies the list once, whatever the number of values.
    procedure MergeAll(const Values: TArray<T>);
    function InsertSorted(const Value: T): Integer;
    // The first position that sorts after Value, or with it when AfterEqual is False.
    function FindBound(const Value: T; const AfterEqual: Boolean): Integer;

  protected
    function TryFindIndex(const Value: T; out Index: Integer): Boolean; override;

  public
    // A nil comparer means the default order. Only objects can be owned.
    constructor Create(const OwnsObjects: Boolean; const Comparer: IComparer<T>);

    function Add(const Value: T): Integer;
    procedure AddRange(const Values: TArray<T>);
  end;

implementation

uses
  System.Math,
  Collections4D.DefaultOrder,
  Collections4D.StableSort;

{ TInterfacedSortedList<T> }

constructor TInterfacedSortedList<T>.Create(const OwnsObjects: Boolean; const Comparer: IComparer<T>);
begin
  inherited Create(OwnsObjects);
  FOrder := TDefaultOrder<T>.Resolve(Comparer);
end;

function TInterfacedSortedList<T>.Add(const Value: T): Integer;
begin
  Lock;
  try
    Result := InsertSorted(Value);
  finally
    Unlock;
  end;
end;

procedure TInterfacedSortedList<T>.AddRange(const Values: TArray<T>);
const
  // Up to here moving the items for each value costs less than copying the list.
  MaxInsertCount = 16;
begin
  Lock;
  try
    GuardRoom(Length(Values));
    const IsSmall = (Length(Values) <= MaxInsertCount);
    if IsSmall then
    begin
      InsertEach(Values);
    end
    else
    begin
      MergeAll(Values);
    end;
  finally
    Unlock;
  end;
end;

procedure TInterfacedSortedList<T>.InsertEach(const Values: TArray<T>);
begin
  for var Value in Values do
  begin
    InsertSorted(Value);
  end;
end;

procedure TInterfacedSortedList<T>.MergeAll(const Values: TArray<T>);
begin
  const Present = Snapshot;
  const Added = TStableSort<T>.Sort(Values, FOrder);
  var Merged: TArray<T>;
  SetLength(Merged, Length(Present) + Length(Added));

  var CopiedCount := 0;
  for var Index: Integer := 0 to High(Added) do
  begin
    // An inconsistent comparer can lead to an earlier position than before, and one that changes the list to a later one.
    const Bound = FindBound(Added[Index], True);
    const Position = EnsureRange(Bound, CopiedCount, Integer(Length(Present)));
    for var PresentIndex := CopiedCount to Position - 1 do
    begin
      Merged[PresentIndex + Index] := Present[PresentIndex];
    end;
    Merged[Position + Index] := Added[Index];
    CopiedCount := Position;
  end;

  for var PresentIndex: Integer := CopiedCount to High(Present) do
  begin
    Merged[PresentIndex + Length(Added)] := Present[PresentIndex];
  end;
  AdoptItems(Merged);
end;

function TInterfacedSortedList<T>.InsertSorted(const Value: T): Integer;
begin
  Result := FindBound(Value, True);
  InsertAt(Result, Value);
end;

function TInterfacedSortedList<T>.TryFindIndex(const Value: T; out Index: Integer): Boolean;
begin
  const Start = FindBound(Value, False);
  for var Position := Start to ItemCount - 1 do
  begin
    const Item = ItemAt(Position);
    const HasSameOrder = (FOrder.Compare(Item, Value) = 0);
    if not HasSameOrder then
      Break;

    if IsEqual(Item, Value) then
    begin
      Index := Position;
      Exit(True);
    end;
  end;

  Index  := 0;
  Result := False;
end;

function TInterfacedSortedList<T>.FindBound(const Value: T; const AfterEqual: Boolean): Integer;
begin
  var Lower := 0;
  var Upper := ItemCount;
  while Lower < Upper do
  begin
    const Middle = Lower + (Upper - Lower) div 2;
    const Order = FOrder.Compare(ItemAt(Middle), Value);
    const IsBeforeBound = (Order < 0) or (AfterEqual and (Order = 0));
    if IsBeforeBound then
    begin
      Lower := Middle + 1;
    end
    else
    begin
      Upper := Middle;
    end;
  end;

  Result := Lower;
end;

end.
