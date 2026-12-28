unit Collections4D.MultiMap.Tests;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  DUnitX.TestFramework,
  Collections4D.Interfaces;

type
  [TestFixture]
  [Category('Collections4D.MultiMap')]
  TMultiMapTests = class
  private
    FDestroyedCount: Integer;

    function Describe(const Values: TArray<string>): string;
    function CreateIgnoreCaseComparer: IEqualityComparer<string>;
    // All keys count as the same key.
    function CreateSingleKey: IMultiMap<IInterface, Integer>;
    // These are separate methods, so no temporary reference of the caller keeps the object alive.
    procedure AddProbe(const Map: IMultiMap<Integer, IInterface>; const Key: Integer; const OnDestroy: TProc);
    procedure AddKeyProbe(const Map: IMultiMap<IInterface, Integer>; const OnDestroy: TProc);
    // Blocks, and so fails, when the calling thread holds the lock of the map.
    function CreateLockProbe(const Count: TFunc<Integer>): TProc;

  public
    [Setup]
    procedure Setup;

    [Test]
    procedure Items_MultipleValues_KeepsInsertionOrder;
    [Test]
    procedure Items_UnknownKey_ReturnsEmpty;
    [Test]
    procedure Items_ChangeResult_LeavesMapUnchanged;
    [Test]
    procedure Count_CountsPairs;
    [Test]
    procedure Keys_ReturnsEachKeyOnce;
    [Test]
    procedure Remove_Value_RemovesFirstEqualValue;
    [Test]
    procedure Remove_UnknownKeyOrValue_ReturnsFalse;
    [Test]
    procedure Remove_LastValue_RemovesKey;
    [Test]
    procedure RemoveKey_Key_RemovesAllValues;
    [Test]
    procedure Clear_Values_EmptiesMap;
    [Test]
    procedure ForIn_Values_StayTogetherInInsertionOrder;
    [Test]
    procedure ForIn_RemoveInsideLoop_IteratesSnapshot;
    [Test]
    procedure Contains_Pair_AgreesWithQuery;
    [Test]
    procedure Keys_CaseInsensitiveComparer_FindsOtherCase;
    [Test]
    procedure NewObjectMultiMap_Comparer_IsUsed;
    [Test]
    procedure Remove_OwnedValue_FreesIt;
    [Test]
    procedure RemoveKey_Owned_FreesAll;
    [Test]
    procedure Clear_Owned_FreesAll;
    [Test]
    procedure Destroy_Owned_FreesAll;
    [Test]
    procedure NilValue_Owned_IsHandled;
    [Test]
    procedure OwnedValuesLeaving_AreFreedOutsideLock;
    [Test]
    procedure ValuesLeaving_AreReleasedOutsideLock;
    [Test]
    procedure KeyLeaving_IsReleasedOutsideLock;
    [Test]
    procedure Add_ManyThreads_LosesNothing;
    [Test]
    procedure Extract_OwnedValue_KeepsItAlive;
    [Test]
    procedure Extract_UnknownValue_RaisesKeyNotFound;
    [Test]
    procedure ExtractKey_OwnedValues_HandsThemOver;
    [Test]
    procedure ExtractKey_UnknownKey_ReturnsEmpty;
    [Test]
    procedure ExtractAll_OwnedValues_HandsThemOver;
    [Test]
    procedure Clear_DestructorRaises_FreesOthers;
  end;

implementation

uses
  Collections4D.Exceptions,
  System.Generics.Collections,
  Collections4D.Factory,
  Collections4D.TestThreads,
  Collections4D.TestObjects;

{ TMultiMapTests }

procedure TMultiMapTests.Setup;
begin
  FDestroyedCount := 0;
end;

function TMultiMapTests.Describe(const Values: TArray<string>): string;
begin
  Result := string.Join(',', Values);
end;

function TMultiMapTests.CreateIgnoreCaseComparer: IEqualityComparer<string>;
begin
  Result := TEqualityComparer<string>.Construct(
    function(const Left, Right: string): Boolean
    begin
      Result := SameText(Left, Right);
    end,
    function(const Value: string): Integer
    begin
      Result := Length(Value);
    end);
end;

function TMultiMapTests.CreateSingleKey: IMultiMap<IInterface, Integer>;
begin
  const AllEqual = TEqualityComparer<IInterface>.Construct(
    function(const Left, Right: IInterface): Boolean
    begin
      Result := True;
    end,
    function(const Value: IInterface): Integer
    begin
      Result := 0;
    end);
  Result := TCollections.NewMultiMap<IInterface, Integer>(AllEqual);
end;

procedure TMultiMapTests.AddProbe(const Map: IMultiMap<Integer, IInterface>; const Key: Integer; const OnDestroy: TProc);
begin
  Map.Add(Key, TTrackedObject.Create(@FDestroyedCount, OnDestroy));
end;

procedure TMultiMapTests.AddKeyProbe(const Map: IMultiMap<IInterface, Integer>; const OnDestroy: TProc);
begin
  Map.Add(TTrackedObject.Create(@FDestroyedCount, OnDestroy), 1);
end;

function TMultiMapTests.CreateLockProbe(const Count: TFunc<Integer>): TProc;
begin
  Result :=
    procedure
    begin
      TTestThreads.Run(1,
        procedure(ThreadIndex: Integer)
        begin
          Count();
        end);
    end;
end;

procedure TMultiMapTests.Items_MultipleValues_KeepsInsertionOrder;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;

  Map.Add(1, 'c');
  Map.Add(2, 'x');
  Map.Add(1, 'a');
  Map.Add(1, 'c');
  Map.Add(1, 'b');

  Assert.AreEqual('c,a,c,b', Describe(Map[1]));
  Assert.AreEqual('x', Describe(Map[2]));
end;

procedure TMultiMapTests.Items_UnknownKey_ReturnsEmpty;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;

  const Values = Map[1];

  Assert.AreEqual(0, Integer(Length(Values)));
  Assert.IsFalse(Map.ContainsKey(1));
  Assert.AreEqual(0, Map.Count);
  Assert.IsTrue(Map.IsEmpty);
end;

procedure TMultiMapTests.Items_ChangeResult_LeavesMapUnchanged;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');

  var Values := Map[1];
  Values[0] := 'changed';

  Assert.AreEqual('a', Describe(Map[1]));
end;

procedure TMultiMapTests.Count_CountsPairs;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');
  Map.Add(1, 'b');
  Map.Add(2, 'c');

  Assert.AreEqual(3, Map.Count);
  Assert.IsFalse(Map.IsEmpty);
  Assert.AreEqual(3, Integer(Length(Map.ToArray)));
end;

procedure TMultiMapTests.Keys_ReturnsEachKeyOnce;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');
  Map.Add(1, 'b');
  Map.Add(2, 'c');

  const Keys = Map.Keys;

  Assert.AreEqual(2, Integer(Length(Keys)));
  Assert.AreEqual(3, Keys[0] + Keys[1]);
end;

procedure TMultiMapTests.Remove_Value_RemovesFirstEqualValue;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');
  Map.Add(1, 'b');
  Map.Add(1, 'a');

  Assert.IsTrue(Map.Remove(1, 'a'));

  Assert.AreEqual('b,a', Describe(Map[1]));
  Assert.AreEqual(2, Map.Count);
end;

procedure TMultiMapTests.Remove_UnknownKeyOrValue_ReturnsFalse;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');

  Assert.IsFalse(Map.Remove(2, 'a'));
  Assert.IsFalse(Map.Remove(1, 'b'));
  Assert.IsFalse(Map.RemoveKey(2));
  Assert.AreEqual(1, Map.Count);
end;

procedure TMultiMapTests.Remove_LastValue_RemovesKey;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');

  Assert.IsTrue(Map.Remove(1, 'a'));

  Assert.IsFalse(Map.ContainsKey(1));
  Assert.AreEqual(0, Integer(Length(Map.Keys)));
  Assert.AreEqual(0, Map.Count);
end;

procedure TMultiMapTests.RemoveKey_Key_RemovesAllValues;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');
  Map.Add(1, 'b');
  Map.Add(2, 'c');

  Assert.IsTrue(Map.RemoveKey(1));

  Assert.IsFalse(Map.ContainsKey(1));
  Assert.IsTrue(Map.ContainsKey(2));
  Assert.AreEqual(1, Map.Count);
end;

procedure TMultiMapTests.Clear_Values_EmptiesMap;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');
  Map.Add(2, 'b');

  Map.Clear;

  Assert.IsTrue(Map.IsEmpty);
  Assert.IsFalse(Map.ContainsKey(1));
  Map.Add(1, 'c');
  Assert.AreEqual(1, Map.Count);
end;

procedure TMultiMapTests.ForIn_Values_StayTogetherInInsertionOrder;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');
  Map.Add(2, 'x');
  Map.Add(1, 'b');
  Map.Add(2, 'y');
  Map.Add(1, 'c');

  var Visited := '';
  for var Pair in Map do
  begin
    Visited := Visited + Format('%d%s;', [Pair.Key, Pair.Value]);
  end;

  const IsGrouped = (Visited = '1a;1b;1c;2x;2y;') or (Visited = '2x;2y;1a;1b;1c;');
  Assert.IsTrue(IsGrouped, Visited);
end;

procedure TMultiMapTests.ForIn_RemoveInsideLoop_IteratesSnapshot;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'a');
  Map.Add(1, 'b');

  var Visits := 0;
  for var Pair in Map do
  begin
    Map.Remove(Pair.Key, Pair.Value);
    Inc(Visits);
  end;

  Assert.AreEqual(2, Visits);
  Assert.IsTrue(Map.IsEmpty);
end;

procedure TMultiMapTests.Contains_Pair_AgreesWithQuery;
begin
  const Map = TCollections.NewMultiMap<string, string>;
  Map.Add('ab', 'cd');
  Map.Add('ab', 'ef');
  Map.Add('gh', 'ij');
  var Key := 'ab';
  var Value := 'ef';
  UniqueString(Key);
  UniqueString(Value);

  const Wanted = TPair<string, string>.Create(Key, Value);
  const ValueOfOtherKey = TPair<string, string>.Create(Key, 'ij');
  const UnknownKey = TPair<string, string>.Create('xx', Value);

  Assert.IsTrue(Map.Contains(Wanted));
  Assert.IsTrue(Map.Query.Contains(Wanted));
  Assert.IsFalse(Map.Contains(ValueOfOtherKey));
  Assert.IsFalse(Map.Query.Contains(ValueOfOtherKey));
  Assert.IsFalse(Map.Contains(UnknownKey));
  Assert.IsFalse(Map.Query.Contains(UnknownKey));
end;

procedure TMultiMapTests.Keys_CaseInsensitiveComparer_FindsOtherCase;
begin
  const Map = TCollections.NewMultiMap<string, string>(CreateIgnoreCaseComparer);
  Map.Add('Alpha', 'one');
  Map.Add('ALPHA', 'two');

  const Wanted = TPair<string, string>.Create('aLPHA', 'two');
  const OtherValueCase = TPair<string, string>.Create('alpha', 'TWO');

  Assert.AreEqual(1, Integer(Length(Map.Keys)));
  Assert.AreEqual('Alpha', Map.Keys[0], False);
  Assert.AreEqual('one,two', Describe(Map['alpha']));
  Assert.IsTrue(Map.ContainsKey('alpha'));
  Assert.IsTrue(Map.Contains(Wanted));
  Assert.IsTrue(Map.Query.Contains(Wanted));
  Assert.IsFalse(Map.Contains(OtherValueCase));
  Assert.IsFalse(Map.Query.Contains(OtherValueCase));
  Assert.IsTrue(Map.Remove('ALPHA', 'one'));
  Assert.IsTrue(Map.RemoveKey('alpha'));
  Assert.IsTrue(Map.IsEmpty);
end;

procedure TMultiMapTests.NewObjectMultiMap_Comparer_IsUsed;
begin
  const Map = TCollections.NewObjectMultiMap<string, TObject>(CreateIgnoreCaseComparer);
  Map.Add('Alpha', TObject.Create);

  Assert.IsTrue(Map.ContainsKey('ALPHA'));
end;

procedure TMultiMapTests.Remove_OwnedValue_FreesIt;
begin
  const Map = TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Map.Add(1, Element);
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));

  Assert.IsTrue(Map.Remove(1, Element));

  Assert.AreEqual(1, FDestroyedCount);
  Assert.AreEqual(1, Map.Count);
end;

procedure TMultiMapTests.RemoveKey_Owned_FreesAll;
begin
  const Map = TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Map.Add(2, TTrackedObject.Create(@FDestroyedCount));

  Assert.IsTrue(Map.RemoveKey(1));

  Assert.AreEqual(2, FDestroyedCount);
  Assert.AreEqual(1, Map.Count);
end;

procedure TMultiMapTests.Clear_Owned_FreesAll;
begin
  const Map = TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Map.Add(2, TTrackedObject.Create(@FDestroyedCount));

  Map.Clear;

  Assert.AreEqual(2, FDestroyedCount);
  Assert.IsTrue(Map.IsEmpty);
end;

procedure TMultiMapTests.Destroy_Owned_FreesAll;
begin
  var Map := TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Map.Add(2, TTrackedObject.Create(@FDestroyedCount));

  Map := nil;

  Assert.AreEqual(3, FDestroyedCount);
end;

procedure TMultiMapTests.NilValue_Owned_IsHandled;
begin
  const Map = TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  Map.Add(1, nil);
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));

  Assert.IsTrue(Map.Remove(1, nil));
  Map.Clear;

  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TMultiMapTests.OwnedValuesLeaving_AreFreedOutsideLock;
begin
  const Map = TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  const Probe = CreateLockProbe(
    function: Integer
    begin
      Result := Map.Count;
    end);
  const Element = TTrackedObject.Create(@FDestroyedCount, Probe);
  Map.Add(1, Element);
  Map.Add(2, TTrackedObject.Create(@FDestroyedCount, Probe));
  Map.Add(3, TTrackedObject.Create(@FDestroyedCount, Probe));

  Map.Remove(1, Element);
  Map.RemoveKey(2);
  Map.Clear;

  Assert.AreEqual(3, FDestroyedCount);
end;

procedure TMultiMapTests.ValuesLeaving_AreReleasedOutsideLock;
begin
  const Map = TCollections.NewMultiMap<Integer, IInterface>;
  const Probe = CreateLockProbe(
    function: Integer
    begin
      Result := Map.Count;
    end);
  AddProbe(Map, 1, Probe);
  AddProbe(Map, 2, Probe);

  Map.RemoveKey(1);
  Map.Clear;

  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TMultiMapTests.KeyLeaving_IsReleasedOutsideLock;
begin
  const Map = CreateSingleKey;
  const Probe = CreateLockProbe(
    function: Integer
    begin
      Result := Map.Count;
    end);
  const OtherKey: IInterface = TInterfacedObject.Create;

  AddKeyProbe(Map, Probe);
  Map.Remove(OtherKey, 1);
  Assert.AreEqual(1, FDestroyedCount);

  AddKeyProbe(Map, Probe);
  Map.RemoveKey(OtherKey);
  Assert.AreEqual(2, FDestroyedCount);

  AddKeyProbe(Map, Probe);
  Map.Clear;
  Assert.AreEqual(3, FDestroyedCount);
end;

procedure TMultiMapTests.Add_ManyThreads_LosesNothing;
const
  ThreadCount = 8;
  ValuesPerThread = 5000;
  KeyCount = 10;
begin
  const Map = TCollections.NewMultiMap<Integer, Integer>;

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Number := 0 to ValuesPerThread - 1 do
      begin
        Map.Add(Number mod KeyCount, ThreadIndex * ValuesPerThread + Number);
      end;
    end);

  Assert.AreEqual(ThreadCount * ValuesPerThread, Map.Count);
  for var Key := 0 to KeyCount - 1 do
  begin
    Assert.AreEqual(ThreadCount * ValuesPerThread div KeyCount, Integer(Length(Map[Key])));
  end;
end;

procedure TMultiMapTests.Extract_OwnedValue_KeepsItAlive;
begin
  const Map = TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Map.Add(1, Element);

  const Extracted = Map.Extract(1, Element);

  Assert.IsTrue(Extracted = Element);
  Assert.IsFalse(Map.ContainsKey(1));
  Assert.AreEqual(0, FDestroyedCount);
  Extracted.Free;
end;

procedure TMultiMapTests.Extract_UnknownValue_RaisesKeyNotFound;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;
  Map.Add(1, 'one');

  Assert.WillRaise(
    procedure
    begin
      Map.Extract(1, 'two');
    end,
    EKeyNotFound);
  Assert.AreEqual(1, Map.Count);
end;

procedure TMultiMapTests.ExtractKey_OwnedValues_HandsThemOver;
begin
  const Map = TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Map.Add(2, TTrackedObject.Create(@FDestroyedCount));

  const Extracted = Map.ExtractKey(1);

  Assert.AreEqual<NativeInt>(2, Length(Extracted));
  Assert.AreEqual(1, Map.Count);
  Assert.AreEqual(0, FDestroyedCount);
  for var Element in Extracted do
  begin
    Element.Free;
  end;
end;

procedure TMultiMapTests.ExtractKey_UnknownKey_ReturnsEmpty;
begin
  const Map = TCollections.NewMultiMap<Integer, string>;

  const Extracted = Map.ExtractKey(1);

  Assert.AreEqual<NativeInt>(0, Length(Extracted));
end;

procedure TMultiMapTests.ExtractAll_OwnedValues_HandsThemOver;
begin
  const Map = TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  Map.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Map.Add(2, TTrackedObject.Create(@FDestroyedCount));

  const Extracted = Map.ExtractAll;

  Assert.IsTrue(Map.IsEmpty);
  Assert.IsFalse(Map.ContainsKey(1));
  Assert.AreEqual<NativeInt>(2, Length(Extracted));
  Assert.AreEqual(0, FDestroyedCount);
  for var Pair in Extracted do
  begin
    Pair.Value.Free;
  end;
end;

procedure TMultiMapTests.Clear_DestructorRaises_FreesOthers;
begin
  const Objects = TCollections.NewObjectMultiMap<Integer, TTrackedObject>;
  Objects.Add(1, TRaisingObject.Create(@FDestroyedCount));
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Objects.Add(2, TRaisingObject.Create(@FDestroyedCount));

  Assert.WillRaise(
    procedure
    begin
      Objects.Clear;
    end,
    EDestruction);

  Assert.IsTrue(Objects.IsEmpty);
  Assert.AreEqual(3, FDestroyedCount);
end;

end.
