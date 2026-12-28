unit Collections4D.StableSort.Tests;

interface

uses
  System.Generics.Defaults,
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Collections4D.StableSort')]
  TStableSortTests = class
  private
    // Separate methods: a comparer made next to a closure that captures it would keep itself alive.
    function CreateTensOrder: IComparer<Integer>;
    function CreateRandomOrder: IComparer<Integer>;
    function CreateNumbers(const Amount: Integer): TArray<Integer>;

  public
    [Test]
    [TestCase('Empty', '0')]
    [TestCase('One', '1')]
    [TestCase('Two', '2')]
    [TestCase('Odd', '7')]
    [TestCase('Power of two', '64')]
    [TestCase('Many', '1000')]
    procedure Sort_Amount_IsSortedAndStable(const Amount: Integer);
    [Test]
    procedure Sort_Items_LeavesSourceUnchanged;
    [Test]
    procedure Sort_ContradictingComparer_KeepsEveryItem;
  end;

implementation

uses
  Collections4D.StableSort;

{ TStableSortTests }

function TStableSortTests.CreateTensOrder: IComparer<Integer>;
begin
  Result := TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      Result := (Left mod 10) - (Right mod 10);
    end);
end;

function TStableSortTests.CreateRandomOrder: IComparer<Integer>;
begin
  Result := TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      Result := Random(3) - 1;
    end);
end;

function TStableSortTests.CreateNumbers(const Amount: Integer): TArray<Integer>;
begin
  SetLength(Result, Amount);
  for var Index := 0 to Amount - 1 do
  begin
    Result[Index] := Index;
  end;
end;

procedure TStableSortTests.Sort_Amount_IsSortedAndStable(const Amount: Integer);
begin
  const Numbers = CreateNumbers(Amount);

  const Sorted = TStableSort<Integer>.Sort(Numbers, CreateTensOrder);

  Assert.AreEqual<NativeInt>(Amount, Length(Sorted));
  for var Index: Integer := 1 to High(Sorted) do
  begin
    const PreviousUnit = Sorted[Index - 1] mod 10;
    const CurrentUnit = Sorted[Index] mod 10;
    const IsInOrder = ((PreviousUnit < CurrentUnit) or
                       ((PreviousUnit = CurrentUnit) and (Sorted[Index - 1] < Sorted[Index])));
    Assert.IsTrue(IsInOrder);
  end;
end;

procedure TStableSortTests.Sort_Items_LeavesSourceUnchanged;
begin
  const Numbers: TArray<Integer> = [3, 1, 2];

  const Sorted = TStableSort<Integer>.Sort(Numbers, TComparer<Integer>.Default);

  Assert.AreEqual(3, Numbers[0]);
  Assert.AreEqual(1, Sorted[0]);
end;

procedure TStableSortTests.Sort_ContradictingComparer_KeepsEveryItem;
begin
  const Numbers = CreateNumbers(1000);

  const Shuffled = TStableSort<Integer>.Sort(Numbers, CreateRandomOrder);
  const Restored = TStableSort<Integer>.Sort(Shuffled, TComparer<Integer>.Default);

  for var Index: Integer := 0 to High(Numbers) do
  begin
    Assert.AreEqual(Numbers[Index], Restored[Index]);
  end;
end;

end.
