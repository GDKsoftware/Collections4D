unit Collections4D.Query;

interface

uses
  System.SysUtils,
  System.Math,
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Exceptions,
  Collections4D.Interfaces,
  Collections4D.PairComparer;

type
  // Creates queries over arrays and generated values.
  TQuery = record
  private
    class procedure GuardAmount(const Amount: Integer); static;

  public
    // The query works on a copy of Items.
    class function From<T>(const Items: TArray<T>): TQuery<T>; static;
    class function Range(const Start: Integer; const Amount: Integer): TQuery<Integer>; static;
    class function Repeated<T>(const Value: T; const Amount: Integer): TQuery<T>; static;
    // The result has as many pairs as the shortest of the two sides has items.
    class function Zip<A, B>(const Left: TQuery<A>; const Right: TQuery<B>): TQuery<TPair<A, B>>; static;
  end;

implementation

{ TQuery }

class function TQuery.From<T>(const Items: TArray<T>): TQuery<T>;
begin
  const Snapshot = Copy(Items);
  Result := TQuery<T>.Create(Snapshot);
end;

class function TQuery.Range(const Start: Integer; const Amount: Integer): TQuery<Integer>;
begin
  GuardAmount(Amount);
  const ExceedsInteger = (Int64(Start) + Amount - 1 > High(Integer));
  if ExceedsInteger then
    raise EArgumentOutOfRangeException.CreateFmt(RangeTooLargeMessage, [Amount, Start]);

  var Numbers: TArray<Integer>;
  SetLength(Numbers, Amount);
  for var Index := 0 to Amount - 1 do
  begin
    Numbers[Index] := Start + Index;
  end;

  Result := TQuery<Integer>.Create(Numbers);
end;

class function TQuery.Repeated<T>(const Value: T; const Amount: Integer): TQuery<T>;
begin
  GuardAmount(Amount);

  var Values: TArray<T>;
  SetLength(Values, Amount);
  for var Index := 0 to Amount - 1 do
  begin
    Values[Index] := Value;
  end;

  Result := TQuery<T>.Create(Values);
end;

class function TQuery.Zip<A, B>(const Left: TQuery<A>; const Right: TQuery<B>): TQuery<TPair<A, B>>;
begin
  var Pairs: TArray<TPair<A, B>>;
  const PairCount = Min(Left.Count, Right.Count);
  SetLength(Pairs, PairCount);
  for var Index := 0 to PairCount - 1 do
  begin
    Pairs[Index].Key   := Left.ElementAt(Index);
    Pairs[Index].Value := Right.ElementAt(Index);
  end;

  const Comparer: IEqualityComparer<TPair<A, B>> = TPairComparer<A, B>.Create(nil);
  Result := TQuery<TPair<A, B>>.Create(Pairs, Comparer);
end;

class procedure TQuery.GuardAmount(const Amount: Integer);
begin
  const IsNegative = (Amount < 0);
  if IsNegative then
    raise EArgumentOutOfRangeException.CreateFmt(NegativeAmountMessage, [Amount]);
end;

end.
