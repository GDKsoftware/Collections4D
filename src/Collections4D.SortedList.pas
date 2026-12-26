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

    // Both are called inside the lock.
    function InsertSorted(const Value: T): Integer;
    // The first position that sorts after Value, or with it when AfterEqual is False.
    function FindBound(const Value: T; const AfterEqual: Boolean): Integer;

  protected
    function TryFindIndex(const Value: T; out Index: Integer): Boolean; override;

  public
    // A nil comparer means TComparer<T>.Default. Only objects can be owned.
    constructor Create(const OwnsObjects: Boolean; const Comparer: IComparer<T>);

    function Add(const Value: T): Integer;
    procedure AddRange(const Values: TArray<T>);
  end;

implementation

{ TInterfacedSortedList<T> }

constructor TInterfacedSortedList<T>.Create(const OwnsObjects: Boolean; const Comparer: IComparer<T>);
begin
  inherited Create(OwnsObjects);
  FOrder := Comparer;
  if not Assigned(FOrder) then
  begin
    FOrder := TComparer<T>.Default;
  end;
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
begin
  Lock;
  try
    for var Value in Values do
    begin
      InsertSorted(Value);
    end;
  finally
    Unlock;
  end;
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
