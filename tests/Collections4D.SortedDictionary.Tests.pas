unit Collections4D.SortedDictionary.Tests;

interface

uses
  DUnitX.TestFramework,
  Collections4D.Interfaces,
  Collections4D.TestObjects,
  Collections4D.Dictionary.Tests;

type
  [TestFixture]
  [Category('Collections4D.SortedDictionary')]
  TSortedDictionaryTests = class(TDictionaryContractTests)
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
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Factory;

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

end.
