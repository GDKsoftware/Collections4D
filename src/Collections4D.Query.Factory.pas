unit Collections4D.Query.Factory;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Interfaces,
  Collections4D.Query;

type
  // Creates queries over arrays, generated values and other queries, and collections from queries.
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

    class function Select<T, U>(const Source: TQuery<T>; const Selector: TFunc<T, U>): TQuery<U>; static;

    // None of the collections below owns the items.
    class function ToList<T>(const Source: TQuery<T>): IList<T>; static;

    // Keeps the first of equal items.
    class function ToSet<T>(const Source: TQuery<T>): ISet<T>; overload; static;
    // A nil comparer means TEqualityComparer<T>.Default.
    class function ToSet<T>(const Source: TQuery<T>; const Comparer: IEqualityComparer<T>): ISet<T>; overload; static;

    // Groups the items by key; the items of one key keep their order.
    class function ToMultiMap<K, T>(const Source: TQuery<T>; const KeyOf: TFunc<T, K>): IMultiMap<K, T>; overload; static;
    // A nil comparer means TEqualityComparer<K>.Default.
    class function ToMultiMap<K, T>(const Source: TQuery<T>; const KeyOf: TFunc<T, K>; const Comparer: IEqualityComparer<K>): IMultiMap<K, T>; overload; static;

    // A duplicate key raises EDuplicateKey.
    class function ToDictionary<K, T>(const Source: TQuery<T>; const KeyOf: TFunc<T, K>): IDictionary<K, T>; overload; static;
    // A nil comparer means TEqualityComparer<K>.Default.
    class function ToDictionary<K, T>(const Source: TQuery<T>; const KeyOf: TFunc<T, K>; const Comparer: IEqualityComparer<K>): IDictionary<K, T>; overload; static;
  end;

implementation

uses
  System.Math,
  Collections4D.Exceptions,
  Collections4D.Dictionary,
  Collections4D.List,
  Collections4D.MultiMap,
  Collections4D.PairComparer,
  Collections4D.UniqueSet;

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

  const Comparer: IEqualityComparer<TPair<A, B>> = TPairComparer<A, B>.Create;
  Result := TQuery<TPair<A, B>>.Create(Pairs, Comparer);
end;

class function TQuery.Select<T, U>(const Source: TQuery<T>; const Selector: TFunc<T, U>): TQuery<U>;
begin
  var Selected: TArray<U>;
  SetLength(Selected, Source.Count);
  var Position := 0;
  for var Element in Source do
  begin
    Selected[Position] := Selector(Element);
    Inc(Position);
  end;

  Result := TQuery<U>.Create(Selected);
end;

class function TQuery.ToList<T>(const Source: TQuery<T>): IList<T>;
begin
  const List: IList<T> = TInterfacedList<T>.Create(False);
  List.AddRange(Source.ToArray);

  Result := List;
end;

class function TQuery.ToSet<T>(const Source: TQuery<T>): ISet<T>;
begin
  Result := ToSet<T>(Source, TEqualityComparer<T>.Default);
end;

class function TQuery.ToSet<T>(const Source: TQuery<T>; const Comparer: IEqualityComparer<T>): ISet<T>;
begin
  const UniqueValues: ISet<T> = TInterfacedSet<T>.Create(Comparer);
  for var Element in Source do
  begin
    UniqueValues.Add(Element);
  end;

  Result := UniqueValues;
end;

class function TQuery.ToMultiMap<K, T>(const Source: TQuery<T>; const KeyOf: TFunc<T, K>): IMultiMap<K, T>;
begin
  Result := ToMultiMap<K, T>(Source, KeyOf, TEqualityComparer<K>.Default);
end;

class function TQuery.ToMultiMap<K, T>(const Source: TQuery<T>; const KeyOf: TFunc<T, K>; const Comparer: IEqualityComparer<K>): IMultiMap<K, T>;
begin
  const Map: IMultiMap<K, T> = TInterfacedMultiMap<K, T>.Create(False, Comparer);
  for var Element in Source do
  begin
    const Key = KeyOf(Element);
    Map.Add(Key, Element);
  end;

  Result := Map;
end;

class function TQuery.ToDictionary<K, T>(const Source: TQuery<T>; const KeyOf: TFunc<T, K>): IDictionary<K, T>;
begin
  Result := ToDictionary<K, T>(Source, KeyOf, TEqualityComparer<K>.Default);
end;

class function TQuery.ToDictionary<K, T>(const Source: TQuery<T>; const KeyOf: TFunc<T, K>; const Comparer: IEqualityComparer<K>): IDictionary<K, T>;
begin
  const Dictionary: IDictionary<K, T> = TInterfacedDictionary<K, T>.Create(False, Comparer);
  for var Element in Source do
  begin
    const Key = KeyOf(Element);
    Dictionary.Add(Key, Element);
  end;

  Result := Dictionary;
end;

class procedure TQuery.GuardAmount(const Amount: Integer);
begin
  const IsNegative = (Amount < 0);
  if IsNegative then
    raise EArgumentOutOfRangeException.CreateFmt(NegativeAmountMessage, [Amount]);
end;

end.
