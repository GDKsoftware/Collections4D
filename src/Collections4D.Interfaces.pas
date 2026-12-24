unit Collections4D.Interfaces;

interface

uses
  System.SysUtils,
  System.Math,
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Exceptions;

type
  TSnapshotEnumerator<T> = record
  private
    FItems: TArray<T>;
    FIndex: Integer;

    function GetCurrent: T;

  public
    constructor Create(const Items: TArray<T>);

    function MoveNext: Boolean;

    property Current: T read GetCurrent;
  end;

  // Declared ahead, because TQuery<T> creates dictionaries and dictionaries answer queries.
  IDictionary<K, V> = interface;

  // A sequence of values. Every step runs immediately and returns a new query; the source array is never changed.
  TQuery<T> = record
  private
    FItems: TArray<T>;
    FComparer: IEqualityComparer<T>;

    function GetCount: Integer;
    function GetIsEmpty: Boolean;
    function GetEqualityComparer: IEqualityComparer<T>;
    function Derive(const Items: TArray<T>): TQuery<T>;
    function Slice(const Start: Integer; const Amount: Integer): TQuery<T>;
    function Unique: TQuery<T>;

  public
    // A nil comparer means TEqualityComparer<T>.Default. The query keeps a reference to Items.
    constructor Create(const Items: TArray<T>; const Comparer: IEqualityComparer<T> = nil);

    function Where(const Predicate: TPredicate<T>): TQuery<T>;

    function Ordered: TQuery<T>; overload;
    function Ordered(const Comparer: IComparer<T>): TQuery<T>; overload;
    function Ordered(const Comparison: TComparison<T>): TQuery<T>; overload;

    function Skip(const Amount: Integer): TQuery<T>;
    function Take(const Amount: Integer): TQuery<T>;
    function SkipLast(const Amount: Integer): TQuery<T>;
    function TakeLast(const Amount: Integer): TQuery<T>;

    function Concat(const Other: TQuery<T>): TQuery<T>;
    function Union(const Other: TQuery<T>): TQuery<T>;
    function Intersect(const Other: TQuery<T>): TQuery<T>;
    function DefaultIfEmpty(const DefaultValue: T): TQuery<T>;

    function First: T; overload;
    function First(const Predicate: TPredicate<T>): T; overload;
    function FirstOrDefault(const DefaultValue: T): T; overload;
    function FirstOrDefault(const Predicate: TPredicate<T>; const DefaultValue: T): T; overload;
    function TryGetFirst(out Value: T): Boolean; overload;
    function TryGetFirst(const Predicate: TPredicate<T>; out Value: T): Boolean; overload;

    function Last: T; overload;
    function Last(const Predicate: TPredicate<T>): T; overload;
    function LastOrDefault(const DefaultValue: T): T; overload;
    function LastOrDefault(const Predicate: TPredicate<T>; const DefaultValue: T): T; overload;
    function TryGetLast(out Value: T): Boolean; overload;
    function TryGetLast(const Predicate: TPredicate<T>; out Value: T): Boolean; overload;

    function Single: T; overload;
    function Single(const Predicate: TPredicate<T>): T; overload;
    function SingleOrDefault(const DefaultValue: T): T; overload;
    function SingleOrDefault(const Predicate: TPredicate<T>; const DefaultValue: T): T; overload;
    function TryGetSingle(out Value: T): Boolean; overload;
    function TryGetSingle(const Predicate: TPredicate<T>; out Value: T): Boolean; overload;

    function ElementAt(const Index: Integer): T;
    function ElementAtOrDefault(const Index: Integer; const DefaultValue: T): T;
    function TryGetElementAt(const Index: Integer; out Value: T): Boolean;

    function Any: Boolean; overload;
    function Any(const Predicate: TPredicate<T>): Boolean; overload;
    function All(const Predicate: TPredicate<T>): Boolean;
    function Contains(const Value: T): Boolean;

    // The dictionary does not own the items; a duplicate key raises EDuplicateKey.
    // A nil comparer means TEqualityComparer<K>.Default.
    function ToDictionary<K>(const KeyOf: TFunc<T, K>; const Comparer: IEqualityComparer<K> = nil): IDictionary<K, T>;

    function Aggregate(const Combine: TFunc<T, T, T>): T;
    procedure ForEach(const Action: TProc<T>);
    function ToArray: TArray<T>;
    function GetEnumerator: TSnapshotEnumerator<T>;

    property Count: Integer read GetCount;
    property IsEmpty: Boolean read GetIsEmpty;
  end;

  // Reading a collection; iterating and querying work on a snapshot taken at that moment.
  // The collection interfaces have no GUID: all instantiations of a generic interface would share it.
  IReadOnlyCollection<T> = interface
    function GetCount: Integer;
    function GetIsEmpty: Boolean;

    function Contains(const Value: T): Boolean;
    function ToArray: TArray<T>;
    function Query: TQuery<T>;
    function GetEnumerator: TSnapshotEnumerator<T>;

    property Count: Integer read GetCount;
    property IsEmpty: Boolean read GetIsEmpty;
  end;

  // Reading a collection with positions, starting at 0.
  IReadOnlyList<T> = interface(IReadOnlyCollection<T>)
    function GetItem(const Index: Integer): T;

    // -1 when the value is absent.
    function IndexOf(const Value: T): Integer;

    property Items[const Index: Integer]: T read GetItem; default;
  end;

  IList<T> = interface(IReadOnlyList<T>)
    procedure SetItem(const Index: Integer; const Value: T);

    // Returns the position of the added item.
    function Add(const Value: T): Integer;
    procedure AddRange(const Values: TArray<T>);
    procedure Insert(const Index: Integer; const Value: T);

    function Remove(const Value: T): Boolean;
    procedure Delete(const Index: Integer);
    // Removes the item and hands it to the caller without freeing it.
    function Extract(const Value: T): T;
    procedure Clear;

    procedure Sort; overload;
    procedure Sort(const Comparer: IComparer<T>); overload;

    // A view that follows the list and cannot change it.
    function AsReadOnly: IReadOnlyList<T>;

    property Items[const Index: Integer]: T read GetItem write SetItem; default;
  end;

  // Keeps its items in sort order; items with the same sort order keep the order in which they were added.
  // Do not change the sort order of an item while it is in the list: searching relies on it.
  ISortedList<T> = interface(IReadOnlyList<T>)
    // Returns the position of the added item.
    function Add(const Value: T): Integer;
    procedure AddRange(const Values: TArray<T>);

    function Remove(const Value: T): Boolean;
    procedure Delete(const Index: Integer);
    // Removes the item and hands it to the caller without freeing it.
    function Extract(const Value: T): T;
    procedure Clear;

    // A view that follows the list and cannot change it.
    function AsReadOnly: IReadOnlyList<T>;
  end;

  // Reading a collection of values by key.
  IReadOnlyDictionary<K, V> = interface(IReadOnlyCollection<TPair<K, V>>)
    // Raises EKeyNotFound.
    function GetItem(const Key: K): V;

    function TryGetValue(const Key: K; out Value: V): Boolean;
    function ContainsKey(const Key: K): Boolean;
    function Keys: TArray<K>;
    function Values: TArray<V>;

    property Items[const Key: K]: V read GetItem; default;
  end;

  // A dictionary that owns its values frees one when it leaves, except through TryExtract.
  IDictionary<K, V> = interface(IReadOnlyDictionary<K, V>)
    // Adds the key or replaces its value.
    procedure SetItem(const Key: K; const Value: V);

    // Raises EDuplicateKey. Add and TryAdd leave a refused value with the caller.
    procedure Add(const Key: K; const Value: V);
    function TryAdd(const Key: K; const Value: V): Boolean;
    procedure AddOrSet(const Key: K; const Value: V);
    // Factory runs outside the lock. When another value was stored meanwhile, that value is returned
    // and an owning dictionary frees the new one.
    function GetOrAdd(const Key: K; const Factory: TFunc<K, V>): V;

    function Remove(const Key: K): Boolean;
    // Removes the key and hands its value to the caller without freeing it.
    function TryExtract(const Key: K; out Value: V): Boolean;
    procedure Clear;

    // A view that follows the dictionary and cannot change it.
    function AsReadOnly: IReadOnlyDictionary<K, V>;

    property Items[const Key: K]: V read GetItem write SetItem; default;
  end;

  // First in, first out. Reading starts at the item that leaves first.
  IQueue<T> = interface(IReadOnlyCollection<T>)
    procedure Enqueue(const Value: T);

    function Dequeue: T;
    function TryDequeue(out Value: T): Boolean;

    function Peek: T;
    function TryPeek(out Value: T): Boolean;

    procedure Clear;
  end;

  // Last in, first out. Reading starts at the top.
  IStack<T> = interface(IReadOnlyCollection<T>)
    procedure Push(const Value: T);

    function Pop: T;
    function TryPop(out Value: T): Boolean;

    function Peek: T;
    function TryPeek(out Value: T): Boolean;

    procedure Clear;
  end;

  // Every value occurs once, as decided by the comparer of the set; the order is not defined.
  // The set operations compare with that comparer, also when Other has another one.
  ISet<T> = interface(IReadOnlyCollection<T>)
    // False when the value was present already; the stored value stays.
    function Add(const Value: T): Boolean;
    function Remove(const Value: T): Boolean;
    procedure Clear;

    procedure UnionWith(const Other: IReadOnlyCollection<T>);
    procedure IntersectWith(const Other: IReadOnlyCollection<T>);
    procedure ExceptWith(const Other: IReadOnlyCollection<T>);
    function IsSubsetOf(const Other: IReadOnlyCollection<T>): Boolean;
    function SetEquals(const Other: IReadOnlyCollection<T>): Boolean;

    // A view that follows the set and cannot change it.
    function AsReadOnly: IReadOnlyCollection<T>;
  end;

  // Several values per key, in the order in which they were added; duplicates are allowed.
  // Count counts the pairs, and a key without values is gone. The order of the keys is not defined.
  // A map that owns its values frees one when it leaves.
  IMultiMap<K, V> = interface(IReadOnlyCollection<TPair<K, V>>)
    function GetItems(const Key: K): TArray<V>;

    procedure Add(const Key: K; const Value: V);
    // Removes the first value of the key that equals Value.
    function Remove(const Key: K; const Value: V): Boolean;
    function RemoveKey(const Key: K): Boolean;
    function ContainsKey(const Key: K): Boolean;
    function Keys: TArray<K>;
    procedure Clear;

    // A copy of the values of the key; empty for an unknown key.
    property Items[const Key: K]: TArray<V> read GetItems; default;
  end;

implementation

uses
  Collections4D.Dictionary;

{ TSnapshotEnumerator<T> }

constructor TSnapshotEnumerator<T>.Create(const Items: TArray<T>);
begin
  FItems := Items;
  FIndex := -1;
end;

function TSnapshotEnumerator<T>.GetCurrent: T;
begin
  Result := FItems[FIndex];
end;

function TSnapshotEnumerator<T>.MoveNext: Boolean;
begin
  Inc(FIndex);
  Result := (FIndex < Length(FItems));
end;

{ TQuery<T> }

constructor TQuery<T>.Create(const Items: TArray<T>; const Comparer: IEqualityComparer<T>);
begin
  FItems    := Items;
  FComparer := Comparer;
end;

function TQuery<T>.Where(const Predicate: TPredicate<T>): TQuery<T>;
begin
  var Matches: TArray<T>;
  SetLength(Matches, Count);

  var MatchCount := 0;
  for var Element in FItems do
  begin
    if Predicate(Element) then
    begin
      Matches[MatchCount] := Element;
      Inc(MatchCount);
    end;
  end;

  SetLength(Matches, MatchCount);
  Result := Derive(Matches);
end;

function TQuery<T>.Ordered: TQuery<T>;
begin
  Result := Ordered(TComparer<T>.Default);
end;

function TQuery<T>.Ordered(const Comparer: IComparer<T>): TQuery<T>;
begin
  // Anonymous methods in a record cannot capture Self, so the values they need are copied to locals.
  const Source = FItems;
  const ElementComparer = Comparer;

  var Positions: TArray<Integer>;
  SetLength(Positions, Count);
  for var Index := 0 to High(Positions) do
  begin
    Positions[Index] := Index;
  end;

  // The RTL sort is not stable; the original position decides between equal items.
  const PositionComparer = TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      Result := ElementComparer.Compare(Source[Left], Source[Right]);
      const IsTie = (Result = 0);
      if IsTie then
      begin
        Result := Left - Right;
      end;
    end);
  TArray.Sort<Integer>(Positions, PositionComparer);

  var Sorted: TArray<T>;
  SetLength(Sorted, Count);
  for var Index := 0 to High(Positions) do
  begin
    Sorted[Index] := Source[Positions[Index]];
  end;

  Result := Derive(Sorted);
end;

function TQuery<T>.Ordered(const Comparison: TComparison<T>): TQuery<T>;
begin
  const Comparer = TComparer<T>.Construct(Comparison);
  Result := Ordered(Comparer);
end;

function TQuery<T>.Skip(const Amount: Integer): TQuery<T>;
begin
  Result := Slice(Amount, Count);
end;

function TQuery<T>.Take(const Amount: Integer): TQuery<T>;
begin
  Result := Slice(0, Amount);
end;

function TQuery<T>.SkipLast(const Amount: Integer): TQuery<T>;
begin
  Result := Slice(0, Count - Max(Amount, 0));
end;

function TQuery<T>.TakeLast(const Amount: Integer): TQuery<T>;
begin
  Result := Slice(Count - Max(Amount, 0), Amount);
end;

function TQuery<T>.Concat(const Other: TQuery<T>): TQuery<T>;
begin
  var Combined: TArray<T>;
  SetLength(Combined, Count + Other.Count);
  for var Index := 0 to Count - 1 do
  begin
    Combined[Index] := FItems[Index];
  end;
  for var Index := 0 to Other.Count - 1 do
  begin
    Combined[Count + Index] := Other.FItems[Index];
  end;

  Result := Derive(Combined);
end;

function TQuery<T>.Union(const Other: TQuery<T>): TQuery<T>;
begin
  const Combined = Concat(Other);
  Result := Combined.Unique;
end;

function TQuery<T>.Intersect(const Other: TQuery<T>): TQuery<T>;
begin
  const OtherValues = TDictionary<T, Boolean>.Create(GetEqualityComparer);
  try
    for var Element in Other.FItems do
    begin
      OtherValues.AddOrSetValue(Element, True);
    end;

    const Shared = Where(
      function(Element: T): Boolean
      begin
        Result := OtherValues.ContainsKey(Element);
      end);
    Result := Shared.Unique;
  finally
    OtherValues.Free;
  end;
end;

function TQuery<T>.DefaultIfEmpty(const DefaultValue: T): TQuery<T>;
begin
  if IsEmpty then
  begin
    Result := Derive([DefaultValue]);
  end
  else
  begin
    Result := Self;
  end;
end;

function TQuery<T>.First: T;
begin
  if not TryGetFirst(Result) then
    raise EEmptyCollection.Create(EmptyCollectionMessage);
end;

function TQuery<T>.First(const Predicate: TPredicate<T>): T;
begin
  if not TryGetFirst(Predicate, Result) then
    raise ENoMatch.Create(NoMatchMessage);
end;

function TQuery<T>.FirstOrDefault(const DefaultValue: T): T;
begin
  if not TryGetFirst(Result) then
  begin
    Result := DefaultValue;
  end;
end;

function TQuery<T>.FirstOrDefault(const Predicate: TPredicate<T>; const DefaultValue: T): T;
begin
  if not TryGetFirst(Predicate, Result) then
  begin
    Result := DefaultValue;
  end;
end;

function TQuery<T>.TryGetFirst(out Value: T): Boolean;
begin
  Result := TryGetElementAt(0, Value);
end;

function TQuery<T>.TryGetFirst(const Predicate: TPredicate<T>; out Value: T): Boolean;
begin
  for var Element in FItems do
  begin
    if Predicate(Element) then
    begin
      Value := Element;
      Exit(True);
    end;
  end;

  Value  := Default(T);
  Result := False;
end;

function TQuery<T>.Last: T;
begin
  if not TryGetLast(Result) then
    raise EEmptyCollection.Create(EmptyCollectionMessage);
end;

function TQuery<T>.Last(const Predicate: TPredicate<T>): T;
begin
  if not TryGetLast(Predicate, Result) then
    raise ENoMatch.Create(NoMatchMessage);
end;

function TQuery<T>.LastOrDefault(const DefaultValue: T): T;
begin
  if not TryGetLast(Result) then
  begin
    Result := DefaultValue;
  end;
end;

function TQuery<T>.LastOrDefault(const Predicate: TPredicate<T>; const DefaultValue: T): T;
begin
  if not TryGetLast(Predicate, Result) then
  begin
    Result := DefaultValue;
  end;
end;

function TQuery<T>.TryGetLast(out Value: T): Boolean;
begin
  Result := TryGetElementAt(Count - 1, Value);
end;

function TQuery<T>.TryGetLast(const Predicate: TPredicate<T>; out Value: T): Boolean;
begin
  for var Index := Count - 1 downto 0 do
  begin
    if Predicate(FItems[Index]) then
    begin
      Value := FItems[Index];
      Exit(True);
    end;
  end;

  Value  := Default(T);
  Result := False;
end;

function TQuery<T>.Single: T;
begin
  if not TryGetSingle(Result) then
    raise EEmptyCollection.Create(EmptyCollectionMessage);
end;

function TQuery<T>.Single(const Predicate: TPredicate<T>): T;
begin
  if not TryGetSingle(Predicate, Result) then
    raise ENoMatch.Create(NoMatchMessage);
end;

function TQuery<T>.SingleOrDefault(const DefaultValue: T): T;
begin
  if not TryGetSingle(Result) then
  begin
    Result := DefaultValue;
  end;
end;

function TQuery<T>.SingleOrDefault(const Predicate: TPredicate<T>; const DefaultValue: T): T;
begin
  if not TryGetSingle(Predicate, Result) then
  begin
    Result := DefaultValue;
  end;
end;

function TQuery<T>.TryGetSingle(out Value: T): Boolean;
begin
  const HasMultiple = (Count > 1);
  if HasMultiple then
    raise EMultipleMatches.Create(MultipleMatchesMessage);

  Result := TryGetFirst(Value);
end;

function TQuery<T>.TryGetSingle(const Predicate: TPredicate<T>; out Value: T): Boolean;
begin
  const Matches = Where(Predicate);
  Result := Matches.TryGetSingle(Value);
end;

function TQuery<T>.ElementAt(const Index: Integer): T;
begin
  if not TryGetElementAt(Index, Result) then
    raise EIndexOutOfRange.CreateFmt(IndexOutOfRangeMessage, [Index, Count]);
end;

function TQuery<T>.ElementAtOrDefault(const Index: Integer; const DefaultValue: T): T;
begin
  if not TryGetElementAt(Index, Result) then
  begin
    Result := DefaultValue;
  end;
end;

function TQuery<T>.TryGetElementAt(const Index: Integer; out Value: T): Boolean;
begin
  Result := (Index >= 0) and (Index < Count);
  if Result then
  begin
    Value := FItems[Index];
  end
  else
  begin
    Value := Default(T);
  end;
end;

function TQuery<T>.Any: Boolean;
begin
  Result := not IsEmpty;
end;

function TQuery<T>.Any(const Predicate: TPredicate<T>): Boolean;
begin
  var Match: T;
  Result := TryGetFirst(Predicate, Match);
end;

function TQuery<T>.All(const Predicate: TPredicate<T>): Boolean;
begin
  for var Element in FItems do
  begin
    if not Predicate(Element) then
      Exit(False);
  end;

  Result := True;
end;

function TQuery<T>.Contains(const Value: T): Boolean;
begin
  const Comparer = GetEqualityComparer;
  for var Element in FItems do
  begin
    if Comparer.Equals(Element, Value) then
      Exit(True);
  end;

  Result := False;
end;

function TQuery<T>.ToDictionary<K>(const KeyOf: TFunc<T, K>; const Comparer: IEqualityComparer<K>): IDictionary<K, T>;
begin
  const Dictionary: IDictionary<K, T> = TGuardedDictionary<K, T>.Create(False, Comparer);
  for var Element in FItems do
  begin
    const Key = KeyOf(Element);
    Dictionary.Add(Key, Element);
  end;

  Result := Dictionary;
end;

function TQuery<T>.Aggregate(const Combine: TFunc<T, T, T>): T;
begin
  Result := First;
  for var Index := 1 to Count - 1 do
  begin
    Result := Combine(Result, FItems[Index]);
  end;
end;

procedure TQuery<T>.ForEach(const Action: TProc<T>);
begin
  for var Element in FItems do
  begin
    Action(Element);
  end;
end;

function TQuery<T>.ToArray: TArray<T>;
begin
  Result := Copy(FItems);
end;

function TQuery<T>.GetEnumerator: TSnapshotEnumerator<T>;
begin
  Result := TSnapshotEnumerator<T>.Create(FItems);
end;

function TQuery<T>.GetCount: Integer;
begin
  Result := Length(FItems);
end;

function TQuery<T>.GetIsEmpty: Boolean;
begin
  Result := (Count = 0);
end;

function TQuery<T>.GetEqualityComparer: IEqualityComparer<T>;
begin
  if Assigned(FComparer) then
  begin
    Result := FComparer;
  end
  else
  begin
    Result := TEqualityComparer<T>.Default;
  end;
end;

function TQuery<T>.Derive(const Items: TArray<T>): TQuery<T>;
begin
  Result := TQuery<T>.Create(Items, FComparer);
end;

// Start and Amount may fall outside the sequence; they are clipped to it.
function TQuery<T>.Slice(const Start: Integer; const Amount: Integer): TQuery<T>;
begin
  const ClippedStart = EnsureRange(Start, 0, Count);
  const ClippedAmount = EnsureRange(Amount, 0, Count - ClippedStart);

  const Part = Copy(FItems, ClippedStart, ClippedAmount);
  Result := Derive(Part);
end;

function TQuery<T>.Unique: TQuery<T>;
begin
  const Seen = TDictionary<T, Boolean>.Create(GetEqualityComparer);
  try
    var Values: TArray<T>;
    SetLength(Values, Count);

    var ValueCount := 0;
    for var Element in FItems do
    begin
      if Seen.TryAdd(Element, True) then
      begin
        Values[ValueCount] := Element;
        Inc(ValueCount);
      end;
    end;

    SetLength(Values, ValueCount);
    Result := Derive(Values);
  finally
    Seen.Free;
  end;
end;

end.
