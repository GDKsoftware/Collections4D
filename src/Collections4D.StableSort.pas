unit Collections4D.StableSort;

interface

uses
  System.Generics.Defaults;

type
  // A merge sort: equal items keep their order, and no order of the items makes it slow.
  // It sorts positions, so a comparer that raises or contradicts itself cannot damage the items.
  TStableSort<T> = class
  private
    FItems: TArray<T>;
    FOrder: IComparer<T>;
    FPositions: TArray<Integer>;
    FMerged: TArray<Integer>;

    constructor Create(const Items: TArray<T>; const Order: IComparer<T>);

    procedure SortPositions;
    // Merges the sorted runs from Start to Middle and from Middle to Finish; the end is not part of a run.
    procedure MergeRuns(const Start: NativeInt; const Middle: NativeInt; const Finish: NativeInt);
    function CollectItems: TArray<T>;

  public
    // Returns a new array.
    class function Sort(const Items: TArray<T>; const Order: IComparer<T>): TArray<T>; static;
  end;

implementation

uses
  System.Math;

{ TStableSort<T> }

class function TStableSort<T>.Sort(const Items: TArray<T>; const Order: IComparer<T>): TArray<T>;
begin
  const Sorter = TStableSort<T>.Create(Items, Order);
  try
    Sorter.SortPositions;
    Result := Sorter.CollectItems;
  finally
    Sorter.Free;
  end;
end;

constructor TStableSort<T>.Create(const Items: TArray<T>; const Order: IComparer<T>);
begin
  inherited Create;
  FItems := Items;
  FOrder := Order;

  SetLength(FMerged, Length(Items));
  SetLength(FPositions, Length(Items));
  for var Index: Integer := 0 to High(FPositions) do
  begin
    FPositions[Index] := Index;
  end;
end;

procedure TStableSort<T>.SortPositions;
begin
  const ItemCount: NativeInt = Length(FItems);
  var RunLength: NativeInt := 1;
  while RunLength < ItemCount do
  begin
    var Start: NativeInt := 0;
    while Start < ItemCount do
    begin
      const Middle = Min(Start + RunLength, ItemCount);
      const Finish = Min(Middle + RunLength, ItemCount);
      MergeRuns(Start, Middle, Finish);
      Start := Finish;
    end;

    const Merged = FMerged;
    FMerged    := FPositions;
    FPositions := Merged;
    RunLength  := RunLength * 2;
  end;
end;

procedure TStableSort<T>.MergeRuns(const Start: NativeInt; const Middle: NativeInt; const Finish: NativeInt);
begin
  var Left := Start;
  var Right := Middle;
  for var Target: NativeInt := Start to Finish - 1 do
  begin
    // On a tie the left item goes first, which keeps the order of equal items.
    const TakesLeft = ((Left < Middle) and
                       ((Right >= Finish) or (FOrder.Compare(FItems[FPositions[Left]], FItems[FPositions[Right]]) <= 0)));
    if TakesLeft then
    begin
      FMerged[Target] := FPositions[Left];
      Inc(Left);
    end
    else
    begin
      FMerged[Target] := FPositions[Right];
      Inc(Right);
    end;
  end;
end;

function TStableSort<T>.CollectItems: TArray<T>;
begin
  SetLength(Result, Length(FPositions));
  for var Index: Integer := 0 to High(FPositions) do
  begin
    Result[Index] := FItems[FPositions[Index]];
  end;
end;

end.
