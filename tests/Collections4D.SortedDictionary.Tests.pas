unit Collections4D.SortedDictionary.Tests;

interface

uses
  System.Generics.Defaults,
  DUnitX.TestFramework,
  Collections4D.Interfaces,
  Collections4D.TestObjects,
  Collections4D.Dictionary.Tests;

type
  [TestFixture]
  [Category('Collections4D.SortedDictionary')]
  TSortedDictionaryTests = class(TDictionaryContractTests)
  private
    // The failing comparer raises from the moment that this is True.
    FIsFailing: Boolean;

    // Separate methods: a comparer made next to a closure that captures it would keep itself alive.
    function CreateContradictingOrder: IComparer<Integer>;
    function CreateFailingOrder: IComparer<Integer>;

  protected
    function CreateNumbers: IDictionary<Integer, string>; override;
    function CreateTexts: IDictionary<string, string>; override;
    function CreateIgnoreCaseTexts: IDictionary<string, string>; override;
    function CreateObjects: IDictionary<Integer, TTrackedObject>; override;
    function CreateInterfaces: IDictionary<Integer, IInterface>; override;
    function CreateCounters: IDictionary<Integer, Integer>; override;
    function CreateSingleKey: IDictionary<IInterface, Integer>; override;

  public
    [Test]
    procedure ForIn_Sorted_ReturnsKeyOrder;
    [Test]
    procedure Comparer_Descending_ReturnsReverseKeyOrder;
    [Test]
    procedure NewSortedObjectDictionary_Comparer_IsUsed;
    [Test]
    procedure Query_CaseInsensitivePairs_AreUnified;
    [Test]
    procedure Items_NaNKey_IsFound;
    [Test]
    procedure Items_ContradictingComparer_RaisesInconsistentOrder;
    [Test]
    procedure RemoveAll_ComparerRaises_KeepsEveryPair;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Collections,
  Collections4D.Factory,
  Collections4D.Exceptions;

{ TSortedDictionaryTests }

function TSortedDictionaryTests.CreateNumbers: IDictionary<Integer, string>;
begin
  Result := TCollections.NewSortedDictionary<Integer, string>;
end;

function TSortedDictionaryTests.CreateTexts: IDictionary<string, string>;
begin
  Result := TCollections.NewSortedDictionary<string, string>;
end;

function TSortedDictionaryTests.CreateIgnoreCaseTexts: IDictionary<string, string>;
begin
  const IgnoreCase = TComparer<string>.Construct(
    function(const Left, Right: string): Integer
    begin
      Result := CompareText(Left, Right);
    end);
  Result := TCollections.NewSortedDictionary<string, string>(IgnoreCase);
end;

function TSortedDictionaryTests.CreateObjects: IDictionary<Integer, TTrackedObject>;
begin
  Result := TCollections.NewSortedObjectDictionary<Integer, TTrackedObject>;
end;

function TSortedDictionaryTests.CreateInterfaces: IDictionary<Integer, IInterface>;
begin
  Result := TCollections.NewSortedDictionary<Integer, IInterface>;
end;

function TSortedDictionaryTests.CreateCounters: IDictionary<Integer, Integer>;
begin
  Result := TCollections.NewSortedDictionary<Integer, Integer>;
end;

function TSortedDictionaryTests.CreateSingleKey: IDictionary<IInterface, Integer>;
begin
  const AllEqual = TComparer<IInterface>.Construct(
    function(const Left, Right: IInterface): Integer
    begin
      Result := 0;
    end);
  Result := TCollections.NewSortedDictionary<IInterface, Integer>(AllEqual);
end;

procedure TSortedDictionaryTests.ForIn_Sorted_ReturnsKeyOrder;
begin
  const Numbers = CreateNumbers;
  Numbers.Add(3, 'c');
  Numbers.Add(1, 'a');
  Numbers.Add(2, 'b');

  var Visited := '';
  for var Pair in Numbers do
  begin
    Visited := Format('%s%d%s', [Visited, Pair.Key, Pair.Value]);
  end;

  Assert.AreEqual('1a2b3c', Visited);
  Assert.AreEqual(1, Numbers.Keys[0]);
  Assert.AreEqual('c', Numbers.Values[2]);
end;

procedure TSortedDictionaryTests.Comparer_Descending_ReturnsReverseKeyOrder;
begin
  const Descending = TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      Result := Right - Left;
    end);
  const Numbers = TCollections.NewSortedDictionary<Integer, Integer>(Descending);
  for var Key := 1 to 3 do
  begin
    Numbers.Add(Key, Key);
  end;

  const Keys = Numbers.Keys;

  Assert.AreEqual(3, Keys[0]);
  Assert.AreEqual(1, Keys[2]);
end;

procedure TSortedDictionaryTests.NewSortedObjectDictionary_Comparer_IsUsed;
begin
  const Objects = TCollections.NewSortedObjectDictionary<string, TObject>(TIStringComparer.Ordinal);
  Objects.Add('Alpha', TObject.Create);

  Assert.IsTrue(Objects.ContainsKey('ALPHA'));
end;

procedure TSortedDictionaryTests.Query_CaseInsensitivePairs_AreUnified;
begin
  const Texts = CreateIgnoreCaseTexts;
  Texts.Add('Alpha', 'one');
  const Same = TCollections.NewList<TPair<string, string>>;
  Same.Add(TPair<string, string>.Create('ALPHA', 'one'));
  Same.Add(TPair<string, string>.Create('beta', 'two'));

  const Combined = Texts.Query.Union(Same.Query);

  Assert.AreEqual(2, Combined.Count);
end;

procedure TSortedDictionaryTests.Items_NaNKey_IsFound;
begin
  const Texts = TCollections.NewSortedDictionary<Double, string>;
  Texts[2.5] := 'large';
  Texts[Double.NaN] := 'no number';
  Texts[1.5] := 'small';

  Assert.AreEqual(3, Texts.Count);
  Assert.AreEqual('small', Texts[1.5]);
  Assert.AreEqual('large', Texts[2.5]);
  Assert.AreEqual('no number', Texts[Double.NaN]);
  Assert.AreEqual('no number', Texts.Values[0]);
end;

function TSortedDictionaryTests.CreateContradictingOrder: IComparer<Integer>;
begin
  var Calls := 0;
  // Finds the key at the first comparison and no longer at the second one.
  Result := TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      Result := Calls;
      Inc(Calls);
    end);
end;

function TSortedDictionaryTests.CreateFailingOrder: IComparer<Integer>;
begin
  Result := TComparer<Integer>.Construct(
    function(const Left, Right: Integer): Integer
    begin
      const MustRaise = FIsFailing and (Right = 3);
      if MustRaise then
        raise EInvalidOpException.Create('No order');
      Result := Left - Right;
    end);
end;

procedure TSortedDictionaryTests.Items_ContradictingComparer_RaisesInconsistentOrder;
begin
  const Texts = TCollections.NewSortedDictionary<Integer, string>(CreateContradictingOrder);
  Texts[1] := 'one';

  Assert.WillRaise(
    procedure
    begin
      Texts[1] := 'two';
    end,
    EInconsistentOrder);

  Assert.AreEqual('one', Texts.Values[0]);
end;

procedure TSortedDictionaryTests.RemoveAll_ComparerRaises_KeepsEveryPair;
begin
  FIsFailing := False;
  const Texts = TCollections.NewSortedDictionary<Integer, string>(CreateFailingOrder);
  for var Key := 1 to 5 do
  begin
    Texts.Add(Key, Key.ToString);
  end;

  Assert.WillRaise(
    procedure
    begin
      Texts.RemoveAll(
        function(Pair: TPair<Integer, string>): Boolean
        begin
          FIsFailing := True;
          Result := Odd(Pair.Key);
        end);
    end,
    EInvalidOpException);

  Assert.AreEqual('1,2,3,4,5', string.Join(',', Texts.Values));
end;

end.
