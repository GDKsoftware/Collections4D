unit Collections4D.Query.Tests;

interface

uses
  DUnitX.TestFramework,
  Collections4D.Query;

type
  [TestFixture]
  [Category('Collections4D.Query')]
  TQueryTests = class
  private
    class function Numbers(const Items: array of Integer): TQuery<Integer>; static;
    class function AsText(const Query: TQuery<Integer>): string; overload; static;
    class function AsText(const Query: TQuery<string>): string; overload; static;
    class function IsEven(Value: Integer): Boolean; static;

  public
    [Test]
    procedure Where_EvenNumbers_KeepsOrder;

    [Test]
    procedure Ordered_EqualKeys_KeepsOriginalOrder;
    [Test]
    procedure Ordered_Default_SortsAscending;
    [Test]
    procedure Ordered_Comparer_IsUsed;
    [Test]
    procedure Ordered_NilComparer_SortsAscending;
    [Test]
    procedure Ordered_LeavesSourceUnchanged;

    [Test]
    [TestCase('Skip one', 'Skip;1;2,3', ';')]
    [TestCase('Skip zero', 'Skip;0;1,2,3', ';')]
    [TestCase('Skip negative', 'Skip;-1;1,2,3', ';')]
    [TestCase('Skip too many', 'Skip;5;', ';')]
    [TestCase('Take two', 'Take;2;1,2', ';')]
    [TestCase('Take zero', 'Take;0;', ';')]
    [TestCase('Take negative', 'Take;-1;', ';')]
    [TestCase('Take too many', 'Take;5;1,2,3', ';')]
    [TestCase('SkipLast one', 'SkipLast;1;1,2', ';')]
    [TestCase('SkipLast zero', 'SkipLast;0;1,2,3', ';')]
    [TestCase('SkipLast negative', 'SkipLast;-1;1,2,3', ';')]
    [TestCase('SkipLast too many', 'SkipLast;5;', ';')]
    [TestCase('TakeLast two', 'TakeLast;2;2,3', ';')]
    [TestCase('TakeLast zero', 'TakeLast;0;', ';')]
    [TestCase('TakeLast negative', 'TakeLast;-1;', ';')]
    [TestCase('TakeLast too many', 'TakeLast;5;1,2,3', ';')]
    procedure Slice_Various_ReturnsExpected(const Operation: string; const Amount: Integer; const Expected: string);

    [Test]
    procedure Concat_TwoQueries_KeepsAllItems;
    [Test]
    procedure Union_Duplicates_ReturnsUniqueInOrder;
    [Test]
    procedure Intersect_Duplicates_ReturnsUniqueInLeftOrder;
    [Test]
    procedure Union_CustomComparer_UsesLeftSide;

    [Test]
    procedure Contains_CustomComparer_IsUsed;

    [Test]
    procedure First_Empty_RaisesEmptyCollection;
    [Test]
    procedure First_NoMatch_RaisesNoMatch;
    [Test]
    procedure Last_Empty_RaisesEmptyCollection;
    [Test]
    procedure Last_NoMatch_RaisesNoMatch;
    [Test]
    procedure Single_Empty_RaisesEmptyCollection;
    [Test]
    procedure Single_NoMatch_RaisesNoMatch;
    [Test]
    procedure Single_TwoItems_RaisesMultipleMatches;

    [Test]
    procedure First_Matches_ReturnsFirstOne;
    [Test]
    procedure Last_Matches_ReturnsLastOne;
    [Test]
    procedure Single_OneMatch_ReturnsIt;
    [Test]
    procedure First_StopsAtFirstMatch;

    [Test]
    procedure TryGetFirst_Empty_ReturnsFalse;
    [Test]
    procedure FirstOrDefault_Empty_ReturnsDefault;
    [Test]
    procedure LastAndSingle_NoMatch_ReturnDefault;

    [Test]
    procedure ElementAt_ValidIndex_ReturnsItem;
    [Test]
    procedure ElementAt_OutOfRange_RaisesIndexOutOfRange;

    [Test]
    procedure AnyAll_Various_ReturnExpected;

    [Test]
    procedure Aggregate_Sum_ReturnsTotal;
    [Test]
    procedure Aggregate_Empty_RaisesEmptyCollection;

    [Test]
    procedure DefaultIfEmpty_Empty_ReturnsOneItem;
    [Test]
    procedure DefaultIfEmpty_NotEmpty_ReturnsSameItems;

    [Test]
    procedure ForEachAndForIn_VisitItemsInOrder;
    [Test]
    procedure From_SourceChanged_KeepsSnapshot;
    [Test]
    procedure ToArray_ResultChanged_KeepsQuery;

    [Test]
    procedure Range_ReturnsSequence;
    [Test]
    procedure Range_PastLargestInteger_Raises;
    [Test]
    procedure Repeated_ReturnsValueAmountTimes;
    [Test]
    procedure Repeated_NegativeAmount_Raises;

    [Test]
    procedure Zip_UnequalLengths_StopsAtShortest;
    [Test]
    procedure Select_OtherType_KeepsOrder;
    [Test]
    procedure Select_Empty_ReturnsEmpty;
    [Test]
    procedure ToList_Query_KeepsOrder;
    [Test]
    procedure ToSet_Duplicates_OccurOnce;
    [Test]
    procedure ToSet_Comparer_IsUsed;
    [Test]
    procedure ToMultiMap_Key_GroupsInOrder;
    [Test]
    procedure ToMultiMap_Comparer_IsUsed;
    [Test]
    procedure Contains_NaN_IsFound;
    [Test]
    procedure Ordered_NaN_ComesFirst;
  end;

implementation

uses
  System.SysUtils,
  System.StrUtils,
  System.Generics.Defaults,
  Collections4D.Exceptions,
  Collections4D.Query.Factory;

{ TQueryTests }

class function TQueryTests.Numbers(const Items: array of Integer): TQuery<Integer>;
begin
  var Values: TArray<Integer>;
  SetLength(Values, Length(Items));
  for var Index := 0 to High(Items) do
  begin
    Values[Index] := Items[Index];
  end;

  Result := TQuery.From<Integer>(Values);
end;

class function TQueryTests.AsText(const Query: TQuery<Integer>): string;
begin
  var Texts: TArray<string>;
  for var Element in Query do
  begin
    Texts := Texts + [Element.ToString];
  end;

  Result := string.Join(',', Texts);
end;

class function TQueryTests.AsText(const Query: TQuery<string>): string;
begin
  Result := string.Join(',', Query.ToArray);
end;

class function TQueryTests.IsEven(Value: Integer): Boolean;
begin
  Result := not Odd(Value);
end;

procedure TQueryTests.Where_EvenNumbers_KeepsOrder;
begin
  const Query = Numbers([1, 2, 3, 4]);

  const Actual = Query.Where(IsEven);

  Assert.AreEqual('2,4', AsText(Actual));
end;

procedure TQueryTests.Ordered_EqualKeys_KeepsOriginalOrder;
begin
  const Query = TQuery.From<string>(['b1', 'a1', 'b2', 'a2']);

  const Actual = Query.Ordered(
    function(const Left, Right: string): Integer
    begin
      Result := CompareStr(Left.Substring(0, 1), Right.Substring(0, 1));
    end);

  Assert.AreEqual('a1,a2,b1,b2', AsText(Actual));
end;

procedure TQueryTests.Ordered_Default_SortsAscending;
begin
  const Query = Numbers([3, 1, 2]);

  const Actual = Query.Ordered;

  Assert.AreEqual('1,2,3', AsText(Actual));
end;

procedure TQueryTests.Ordered_NilComparer_SortsAscending;
begin
  const Query = Numbers([3, 1, 2]);
  const Comparer: IComparer<Integer> = nil;

  const Actual = Query.Ordered(Comparer);

  Assert.AreEqual('1,2,3', AsText(Actual));
end;

procedure TQueryTests.Ordered_Comparer_IsUsed;
begin
  const Query = TQuery.From<string>(['b', 'C', 'a']);
  const IgnoreCase: IComparer<string> = TIStringComparer.Ordinal;

  const Actual = Query.Ordered(IgnoreCase);

  Assert.AreEqual('a,b,C', AsText(Actual));
end;

procedure TQueryTests.Ordered_LeavesSourceUnchanged;
begin
  var Source: TArray<Integer> := [3, 1, 2];
  const Query = TQuery<Integer>.Create(Source);

  Query.Ordered;

  Assert.AreEqual('3,1,2', AsText(Query));
  Assert.AreEqual(3, Source[0]);
end;

procedure TQueryTests.Slice_Various_ReturnsExpected(const Operation: string; const Amount: Integer; const Expected: string);
begin
  const Query = Numbers([1, 2, 3]);

  var Actual: TQuery<Integer>;
  case IndexStr(Operation, ['Skip', 'Take', 'SkipLast', 'TakeLast']) of
    0 : Actual := Query.Skip(Amount);
    1 : Actual := Query.Take(Amount);
    2 : Actual := Query.SkipLast(Amount);
    3 : Actual := Query.TakeLast(Amount);
  else
    Assert.Fail(Format('Unknown operation %s', [Operation]));
  end;

  Assert.AreEqual(Expected, AsText(Actual));
end;

procedure TQueryTests.Concat_TwoQueries_KeepsAllItems;
begin
  const Left = Numbers([1, 2]);
  const Right = Numbers([2, 3]);

  const Actual = Left.Concat(Right);

  Assert.AreEqual('1,2,2,3', AsText(Actual));
end;

procedure TQueryTests.Union_Duplicates_ReturnsUniqueInOrder;
begin
  const Left = Numbers([1, 2, 2]);
  const Right = Numbers([3, 2]);

  const Actual = Left.Union(Right);

  Assert.AreEqual('1,2,3', AsText(Actual));
end;

procedure TQueryTests.Intersect_Duplicates_ReturnsUniqueInLeftOrder;
begin
  const Left = Numbers([3, 1, 3, 2]);
  const Right = Numbers([2, 3]);

  const Actual = Left.Intersect(Right);

  Assert.AreEqual('3,2', AsText(Actual));
end;

procedure TQueryTests.Union_CustomComparer_UsesLeftSide;
begin
  const Left = TQuery<string>.Create(['a', 'b'], TIStringComparer.Ordinal);
  const Right = TQuery.From<string>(['A', 'c']);

  const United = Left.Union(Right);
  const Shared = Left.Intersect(Right);

  Assert.AreEqual('a,b,c', AsText(United));
  Assert.AreEqual('a', AsText(Shared));
end;

procedure TQueryTests.Contains_CustomComparer_IsUsed;
begin
  const Query = TQuery<string>.Create(['ABC'], TIStringComparer.Ordinal);

  const Filtered = Query.Where(
    function(Element: string): Boolean
    begin
      Result := True;
    end);

  Assert.IsTrue(Query.Contains('abc'));
  Assert.IsTrue(Filtered.Contains('abc'));
  Assert.IsFalse(TQuery.From<string>(['ABC']).Contains('abc'));
end;

procedure TQueryTests.First_Empty_RaisesEmptyCollection;
begin
  Assert.WillRaise(
    procedure
    begin
      Numbers([]).First;
    end,
    EEmptyCollection);
end;

procedure TQueryTests.First_NoMatch_RaisesNoMatch;
begin
  Assert.WillRaise(
    procedure
    begin
      Numbers([1]).First(IsEven);
    end,
    ENoMatch);
end;

procedure TQueryTests.Last_Empty_RaisesEmptyCollection;
begin
  Assert.WillRaise(
    procedure
    begin
      Numbers([]).Last;
    end,
    EEmptyCollection);
end;

procedure TQueryTests.Last_NoMatch_RaisesNoMatch;
begin
  Assert.WillRaise(
    procedure
    begin
      Numbers([1]).Last(IsEven);
    end,
    ENoMatch);
end;

procedure TQueryTests.Single_Empty_RaisesEmptyCollection;
begin
  Assert.WillRaise(
    procedure
    begin
      Numbers([]).Single;
    end,
    EEmptyCollection);
end;

procedure TQueryTests.Single_NoMatch_RaisesNoMatch;
begin
  Assert.WillRaise(
    procedure
    begin
      Numbers([1]).Single(IsEven);
    end,
    ENoMatch);
end;

procedure TQueryTests.Single_TwoItems_RaisesMultipleMatches;
begin
  Assert.WillRaise(
    procedure
    begin
      Numbers([2, 4]).Single;
    end,
    EMultipleMatches);
  Assert.WillRaise(
    procedure
    begin
      Numbers([2, 4]).Single(IsEven);
    end,
    EMultipleMatches);
  Assert.WillRaise(
    procedure
    begin
      var Value: Integer;
      Numbers([2, 4]).TryGetSingle(Value);
    end,
    EMultipleMatches);
  Assert.WillRaise(
    procedure
    begin
      var Value: Integer;
      Numbers([2, 4]).TryGetSingle(IsEven, Value);
    end,
    EMultipleMatches);
  Assert.WillRaise(
    procedure
    begin
      Numbers([2, 4]).SingleOrDefault(42);
    end,
    EMultipleMatches);
  Assert.WillRaise(
    procedure
    begin
      Numbers([2, 4]).SingleOrDefault(IsEven, 42);
    end,
    EMultipleMatches);
end;

procedure TQueryTests.First_Matches_ReturnsFirstOne;
begin
  const Query = Numbers([1, 2, 3, 4]);

  Assert.AreEqual(1, Query.First);
  Assert.AreEqual(2, Query.First(IsEven));
  Assert.AreEqual(2, Query.FirstOrDefault(IsEven, 42));
end;

procedure TQueryTests.Last_Matches_ReturnsLastOne;
begin
  const Query = Numbers([1, 2, 3, 4, 5]);

  Assert.AreEqual(5, Query.Last);
  Assert.AreEqual(4, Query.Last(IsEven));
  Assert.AreEqual(5, Query.LastOrDefault(42));
  Assert.AreEqual(4, Query.LastOrDefault(IsEven, 42));
end;

procedure TQueryTests.Single_OneMatch_ReturnsIt;
begin
  const Query = Numbers([1, 2, 3]);

  Assert.AreEqual(2, Query.Single(IsEven));
  Assert.AreEqual(2, Query.SingleOrDefault(IsEven, 42));
  Assert.AreEqual(7, Numbers([7]).Single);
  Assert.AreEqual(7, Numbers([7]).SingleOrDefault(42));
end;

procedure TQueryTests.First_StopsAtFirstMatch;
begin
  var Calls := 0;

  Numbers([1, 2, 3]).First(
    function(Element: Integer): Boolean
    begin
      Inc(Calls);
      Result := (Element = 2);
    end);

  Assert.AreEqual(2, Calls);
end;

procedure TQueryTests.TryGetFirst_Empty_ReturnsFalse;
begin
  var Value := 5;

  Assert.IsFalse(Numbers([]).TryGetFirst(Value));
  Assert.IsFalse(Numbers([1]).TryGetFirst(IsEven, Value));
  Assert.IsFalse(Numbers([]).TryGetLast(Value));
  Assert.IsFalse(Numbers([]).TryGetSingle(Value));
end;

procedure TQueryTests.FirstOrDefault_Empty_ReturnsDefault;
begin
  Assert.AreEqual(42, Numbers([]).FirstOrDefault(42));
  Assert.AreEqual(42, Numbers([1]).FirstOrDefault(IsEven, 42));
end;

procedure TQueryTests.LastAndSingle_NoMatch_ReturnDefault;
begin
  Assert.AreEqual(42, Numbers([]).LastOrDefault(42));
  Assert.AreEqual(42, Numbers([1]).LastOrDefault(IsEven, 42));
  Assert.AreEqual(42, Numbers([]).SingleOrDefault(42));
  Assert.AreEqual(42, Numbers([1]).SingleOrDefault(IsEven, 42));
end;

procedure TQueryTests.ElementAt_ValidIndex_ReturnsItem;
begin
  const Query = Numbers([1, 2, 3]);

  var Value: Integer;
  const Found = Query.TryGetElementAt(2, Value);

  Assert.AreEqual(2, Query.ElementAt(1));
  Assert.IsTrue(Found);
  Assert.AreEqual(3, Value);
  Assert.AreEqual(1, Query.ElementAtOrDefault(0, 42));
  Assert.AreEqual(42, Query.ElementAtOrDefault(3, 42));
  Assert.IsFalse(Query.TryGetElementAt(-1, Value));
end;

procedure TQueryTests.ElementAt_OutOfRange_RaisesIndexOutOfRange;
begin
  Assert.WillRaise(
    procedure
    begin
      Numbers([1, 2, 3]).ElementAt(-1);
    end,
    EIndexOutOfRange);
  Assert.WillRaise(
    procedure
    begin
      Numbers([1, 2, 3]).ElementAt(3);
    end,
    EIndexOutOfRange);
end;

procedure TQueryTests.AnyAll_Various_ReturnExpected;
begin
  Assert.IsTrue(Numbers([1]).Any);
  Assert.IsFalse(Numbers([]).Any);
  Assert.IsTrue(Numbers([1, 2]).Any(IsEven));
  Assert.IsFalse(Numbers([1]).Any(IsEven));
  Assert.IsTrue(Numbers([2, 4]).All(IsEven));
  Assert.IsFalse(Numbers([1, 2]).All(IsEven));
  Assert.IsTrue(Numbers([]).All(IsEven));
  Assert.IsTrue(Numbers([]).IsEmpty);
  Assert.AreEqual(2, Numbers([1, 2]).Count);
end;

procedure TQueryTests.Aggregate_Sum_ReturnsTotal;
begin
  const Query = Numbers([1, 2, 3]);

  const Actual = Query.Aggregate(
    function(Total: Integer; Element: Integer): Integer
    begin
      Result := Total + Element;
    end);

  Assert.AreEqual(6, Actual);
end;

procedure TQueryTests.Aggregate_Empty_RaisesEmptyCollection;
begin
  Assert.WillRaise(
    procedure
    begin
      Numbers([]).Aggregate(
        function(Total: Integer; Element: Integer): Integer
        begin
          Result := Total + Element;
        end);
    end,
    EEmptyCollection);
end;

procedure TQueryTests.DefaultIfEmpty_Empty_ReturnsOneItem;
begin
  const Actual = Numbers([]).DefaultIfEmpty(7);

  Assert.AreEqual('7', AsText(Actual));
end;

procedure TQueryTests.DefaultIfEmpty_NotEmpty_ReturnsSameItems;
begin
  const Actual = Numbers([1, 2]).DefaultIfEmpty(7);

  Assert.AreEqual('1,2', AsText(Actual));
end;

procedure TQueryTests.ForEachAndForIn_VisitItemsInOrder;
begin
  var Visited := '';

  Numbers([1, 2, 3]).ForEach(
    procedure(Element: Integer)
    begin
      Visited := Visited + Element.ToString;
    end);

  Assert.AreEqual('123', Visited);
  Assert.AreEqual('1,2,3', AsText(Numbers([1, 2, 3])));
end;

procedure TQueryTests.From_SourceChanged_KeepsSnapshot;
begin
  var Source: TArray<Integer> := [1, 2];
  const Query = TQuery.From<Integer>(Source);

  Source[0] := 9;

  Assert.AreEqual('1,2', AsText(Query));
end;

procedure TQueryTests.ToArray_ResultChanged_KeepsQuery;
begin
  const Query = Numbers([1, 2]);
  var Items := Query.ToArray;

  Items[0] := 9;

  Assert.AreEqual('1,2', AsText(Query));
end;

procedure TQueryTests.Range_ReturnsSequence;
begin
  Assert.AreEqual('5,6,7', AsText(TQuery.Range(5, 3)));
  Assert.AreEqual('', AsText(TQuery.Range(5, 0)));
  Assert.AreEqual(MaxInt, TQuery.Range(MaxInt - 1, 2).Last);
end;

procedure TQueryTests.Range_PastLargestInteger_Raises;
begin
  Assert.WillRaise(
    procedure
    begin
      TQuery.Range(MaxInt, 2);
    end,
    EArgumentOutOfRangeException);
end;

procedure TQueryTests.Repeated_ReturnsValueAmountTimes;
begin
  const Actual = TQuery.Repeated<string>('x', 3);

  Assert.AreEqual('x,x,x', AsText(Actual));
end;

procedure TQueryTests.Repeated_NegativeAmount_Raises;
begin
  Assert.WillRaise(
    procedure
    begin
      TQuery.Repeated<Integer>(1, -1);
    end,
    EArgumentOutOfRangeException);
  Assert.WillRaise(
    procedure
    begin
      TQuery.Range(1, -1);
    end,
    EArgumentOutOfRangeException);
end;

procedure TQueryTests.Zip_UnequalLengths_StopsAtShortest;
begin
  const Left = Numbers([1, 2, 3]);
  const Right = TQuery.From<string>(['a', 'b']);

  const Actual = TQuery.Zip<Integer, string>(Left, Right);

  Assert.AreEqual(2, Actual.Count);
  Assert.AreEqual(2, Actual.ElementAt(1).Key);
  Assert.AreEqual('b', Actual.ElementAt(1).Value);
end;

procedure TQueryTests.Select_OtherType_KeepsOrder;
begin
  const Source = Numbers([3, 1, 2]);

  const Actual = TQuery.Select<Integer, string>(Source,
    function(Number: Integer): string
    begin
      Result := Format('<%d>', [Number]);
    end);

  Assert.AreEqual(3, Actual.Count);
  Assert.AreEqual('<3>', Actual.First);
  Assert.AreEqual('<2>', Actual.Last);
end;

procedure TQueryTests.Select_Empty_ReturnsEmpty;
begin
  const Actual = TQuery.Select<Integer, string>(Numbers([]),
    function(Number: Integer): string
    begin
      Result := Number.ToString;
    end);

  Assert.IsTrue(Actual.IsEmpty);
end;

procedure TQueryTests.ToList_Query_KeepsOrder;
begin
  const Source = Numbers([3, 1, 3]);

  const Actual = TQuery.ToList<Integer>(Source);

  Assert.AreEqual(3, Actual.Count);
  Assert.AreEqual(1, Actual[1]);
end;

procedure TQueryTests.ToSet_Duplicates_OccurOnce;
begin
  const Source = Numbers([3, 1, 3]);

  const Actual = TQuery.ToSet<Integer>(Source);

  Assert.AreEqual(2, Actual.Count);
  Assert.IsTrue(Actual.Contains(3));
end;

procedure TQueryTests.ToSet_Comparer_IsUsed;
begin
  const Source = TQuery.From<string>(['bob', 'BOB']);

  const Actual = TQuery.ToSet<string>(Source, TIStringComparer.Ordinal);

  Assert.AreEqual(1, Actual.Count);
end;

procedure TQueryTests.ToMultiMap_Key_GroupsInOrder;
begin
  const Source = Numbers([1, 2, 3, 4, 5]);

  const Actual = TQuery.ToMultiMap<Boolean, Integer>(Source,
    function(Number: Integer): Boolean
    begin
      Result := Odd(Number);
    end);

  const OddNumbers = Actual[True];
  Assert.AreEqual<NativeInt>(3, Length(OddNumbers));
  Assert.AreEqual(1, OddNumbers[0]);
  Assert.AreEqual(5, OddNumbers[2]);
  Assert.AreEqual(5, Actual.Count);
end;

procedure TQueryTests.ToMultiMap_Comparer_IsUsed;
begin
  const Source = TQuery.From<string>(['bob', 'BOB']);

  const Actual = TQuery.ToMultiMap<string, string>(Source,
    function(Name: string): string
    begin
      Result := Name;
    end,
    TIStringComparer.Ordinal);

  Assert.AreEqual<NativeInt>(2, Length(Actual['Bob']));
end;

procedure TQueryTests.Contains_NaN_IsFound;
begin
  const Items = TQuery.From<Double>([1, Double.NaN]);

  Assert.IsTrue(Items.Contains(Double.NaN));
  Assert.AreEqual(2, Items.Union(Items).Count);
end;

procedure TQueryTests.Ordered_NaN_ComesFirst;
begin
  const Sorted = TQuery.From<Double>([3, Double.NaN, 1, 2]).Ordered;

  Assert.IsTrue(Sorted.First.IsNan);
  Assert.AreEqual<Double>(1, Sorted.ElementAt(1));
  Assert.AreEqual<Double>(3, Sorted.Last);
end;

end.
