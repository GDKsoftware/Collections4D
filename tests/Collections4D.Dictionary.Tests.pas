unit Collections4D.Dictionary.Tests;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  DUnitX.TestFramework,
  Collections4D.Interfaces,
  Collections4D.TestObjects;

type
  // The behavior that every dictionary shares; the descendants decide which dictionary is under test.
  TDictionaryContractTests = class abstract
  private
    FDestroyedCount: Integer;

    // A separate method, so no temporary reference of the caller keeps the object alive.
    procedure AddProbe(const Dictionary: IDictionary<Integer, IInterface>; const Key: Integer; const OnDestroy: TProc);
    procedure AddKeyProbe(const Dictionary: IDictionary<IInterface, Integer>; const OnDestroy: TProc);
    // Blocks, and so fails, when the calling thread holds the lock of the dictionary.
    function CreateLockProbe(const Count: TFunc<Integer>): TProc;

  protected
    function CreateNumbers: IDictionary<Integer, string>; virtual; abstract;
    function CreateTexts: IDictionary<string, string>; virtual; abstract;
    function CreateIgnoreCaseTexts: IDictionary<string, string>; virtual; abstract;
    function CreateObjects: IDictionary<Integer, TTrackedObject>; virtual; abstract;
    function CreateInterfaces: IDictionary<Integer, IInterface>; virtual; abstract;
    function CreateCounters: IDictionary<Integer, Integer>; virtual; abstract;
    // All keys count as the same key.
    function CreateSingleKey: IDictionary<IInterface, Integer>; virtual; abstract;

  public
    [Setup]
    procedure Setup;

    [Test]
    procedure Add_Entries_CanBeRead;
    [Test]
    procedure Add_DuplicateKey_RaisesDuplicateKey;
    [Test]
    procedure TryAdd_DuplicateKey_KeepsOldValue;
    [Test]
    procedure Add_DuplicateKeyOwned_LeavesValueWithCaller;
    [Test]
    procedure Items_UnknownKey_RaisesKeyNotFound;
    [Test]
    procedure Items_Assign_AddsAndReplaces;
    [Test]
    procedure TryGetValue_UnknownKey_ReturnsDefault;
    [Test]
    procedure Contains_PairWithBuiltString_FindsIt;
    [Test]
    procedure Keys_CaseInsensitiveComparer_FindsOtherCase;
    [Test]
    procedure KeysAndValues_ReturnContent;
    [Test]
    procedure Remove_Key_RemovesEntry;
    [Test]
    procedure Remove_OwnedValue_FreesIt;
    [Test]
    procedure TryExtract_OwnedValue_KeepsItAlive;
    [Test]
    procedure TryExtract_UnknownKey_ReturnsFalse;
    [Test]
    procedure AddOrSet_SameObject_DoesNotFree;
    [Test]
    procedure AddOrSet_OtherObject_FreesOld;
    [Test]
    procedure Clear_OwnedValues_FreesThem;
    [Test]
    procedure Destroy_OwnedValues_FreesThem;
    [Test]
    procedure NilValue_Owned_IsHandled;
    [Test]
    procedure GetOrAdd_AbsentKey_StoresFactoryResult;
    [Test]
    procedure GetOrAdd_StoredMeanwhile_FreesSurplus;
    [Test]
    procedure GetOrAdd_FactoryReturnsStored_DoesNotFree;
    [Test]
    procedure GetOrAdd_ManyThreads_OneStoredValue;
    [Test]
    procedure ValuesLeaving_AreReleasedOutsideLock;
    [Test]
    procedure KeyLeaving_IsReleasedOutsideLock;
    [Test]
    procedure AsReadOnly_LaterAdd_IsVisible;
    [Test]
    procedure AsReadOnly_Reading_DelegatesToDictionary;
    [Test]
    procedure ForIn_RemoveInsideLoop_IteratesSnapshot;
    [Test]
    procedure Mixed_ManyThreads_EndsExact;
    [Test]
    procedure AddOrUpdate_AbsentKey_StoresNewValue;
    [Test]
    procedure AddOrUpdate_PresentKey_StoresUpdate;
    [Test]
    procedure AddOrUpdate_ChangedMeanwhile_UpdatesNewestValue;
    [Test]
    procedure AddOrUpdate_RemovedMeanwhile_StoresNewValue;
    [Test]
    procedure AddOrUpdate_OtherKeyChangedMeanwhile_RunsOnce;
    [Test]
    procedure AddOrUpdate_OtherOwnedObject_FreesOldAndUnusedNew;
    [Test]
    procedure AddOrUpdate_SameOwnedObject_IsKept;
    [Test]
    procedure AddOrUpdate_RetryOwned_FreesSurplus;
    [Test]
    procedure AddOrUpdate_UpdateRaises_KeepsOldAndFreesNew;
    [Test]
    procedure AddOrUpdate_ManyThreads_CountsExactly;
    [Test]
    procedure RemoveAll_Matches_AreRemoved;
    [Test]
    procedure RemoveAll_ReplacedMeanwhile_KeepsNewValue;
    [Test]
    procedure RemoveAll_OwnedValues_FreesThem;
    [Test]
    procedure RemoveAll_Interfaces_AreReleasedOutsideLock;
    [Test]
    procedure ExtractAll_OwnedValues_HandsThemOver;
    [Test]
    procedure AddOrUpdate_RemovedMeanwhile_KeepsArgumentAlive;
    [Test]
    procedure AddOrUpdate_ManyThreadsOwned_FreesEachOnce;
    [Test]
    procedure AddOrSet_ManyThreadsOwned_FreesEachOnce;
    [Test]
    procedure GetOrAdd_FactoryStoresItself_KeepsIt;
    [Test]
    procedure AddOrUpdate_NewValueStoredAlready_FreesItOnce;
    [Test]
    procedure AddOrUpdate_NewValueStoredAlreadyAndUpdateRaises_KeepsIt;
    [Test]
    procedure AddOrUpdate_NewValueStoredAlreadyAndRemovedMeanwhile_RaisesKeyNotFound;
    [Test]
    procedure AddOrUpdate_UpdateChangesOwnKey_RaisesUpdateConflict;
    [Test]
    procedure TryExtract_ValueInUseByOtherThread_WaitsForUpdate;
    [Test]
    procedure ExtractAll_ValueInUseByOtherThread_WaitsForPredicate;
    [Test]
    procedure TryExtract_InsideOwnUpdate_HandsItOver;
    [Test]
    procedure RemoveAll_ValueRemovedMeanwhile_KeepsItAliveForPredicate;
    [Test]
    procedure Clear_DestructorRaises_FreesOthers;
    [Test]
    procedure Contains_OtherThreadRemovesPair_WaitsForComparison;
  end;

  [TestFixture]
  [Category('Collections4D.Dictionary')]
  TDictionaryTests = class(TDictionaryContractTests)
  private
    // The comparer raises from the moment that this is True.
    FIsFailing: Boolean;

    // A separate method: a comparer made next to a closure that captures it would keep itself alive.
    function CreateFailingComparer: IEqualityComparer<Integer>;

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
    procedure NewObjectDictionary_Comparer_IsUsed;
    [Test]
    procedure GetOrAdd_ComparerRaises_FreesCreatedObject;
    [Test]
    procedure AddOrUpdate_ComparerRaises_FreesUpdatedObject;
    [Test]
    procedure Items_NaNKey_IsFound;
  end;

  [TestFixture]
  [Category('Collections4D.Dictionary')]
  TToDictionaryTests = class
  private
    // A separate method: a comparer made next to a closure that captures it would keep itself alive.
    function CreateAllEqualComparer: IEqualityComparer<Integer>;

  public
    [Test]
    procedure ToDictionary_InChain_Works;
    [Test]
    procedure ToDictionary_DuplicateKey_RaisesDuplicateKey;
    [Test]
    procedure ToDictionary_Comparer_IsUsed;
    [Test]
    procedure ToDictionary_Objects_AreNotOwned;
  end;

implementation

uses
  System.Generics.Collections,
  Collections4D.Exceptions,
  Collections4D.Query.Factory,
  Collections4D.Factory,
  Collections4D.TestThreads;

{ TDictionaryContractTests }

procedure TDictionaryContractTests.Setup;
begin
  FDestroyedCount := 0;
end;

procedure TDictionaryContractTests.AddProbe(const Dictionary: IDictionary<Integer, IInterface>; const Key: Integer; const OnDestroy: TProc);
begin
  Dictionary.Add(Key, TTrackedObject.Create(@FDestroyedCount, OnDestroy));
end;

procedure TDictionaryContractTests.AddKeyProbe(const Dictionary: IDictionary<IInterface, Integer>; const OnDestroy: TProc);
begin
  Dictionary.Add(TTrackedObject.Create(@FDestroyedCount, OnDestroy), 1);
end;

function TDictionaryContractTests.CreateLockProbe(const Count: TFunc<Integer>): TProc;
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

procedure TDictionaryContractTests.Add_Entries_CanBeRead;
begin
  const Numbers = CreateNumbers;

  Numbers.Add(1, 'one');
  Numbers.Add(2, 'two');

  Assert.AreEqual(2, Numbers.Count);
  Assert.AreEqual('one', Numbers[1]);
  Assert.IsTrue(Numbers.ContainsKey(2));
  Assert.IsFalse(Numbers.ContainsKey(3));
end;

procedure TDictionaryContractTests.Add_DuplicateKey_RaisesDuplicateKey;
begin
  const Numbers = CreateNumbers;
  Numbers.Add(1, 'one');

  Assert.WillRaise(
    procedure
    begin
      Numbers.Add(1, 'other');
    end,
    EDuplicateKey);
  Assert.AreEqual('one', Numbers[1]);
end;

procedure TDictionaryContractTests.TryAdd_DuplicateKey_KeepsOldValue;
begin
  const Numbers = CreateNumbers;

  Assert.IsTrue(Numbers.TryAdd(1, 'one'));
  Assert.IsFalse(Numbers.TryAdd(1, 'other'));
  Assert.AreEqual('one', Numbers[1]);
end;

procedure TDictionaryContractTests.Add_DuplicateKeyOwned_LeavesValueWithCaller;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  const Refused = TTrackedObject.Create(@FDestroyedCount);
  try
    Assert.IsFalse(Objects.TryAdd(1, Refused));
    Assert.WillRaise(
      procedure
      begin
        Objects.Add(1, Refused);
      end,
      EDuplicateKey);
    Assert.AreEqual(0, FDestroyedCount);
  finally
    Refused.Free;
  end;
end;

procedure TDictionaryContractTests.Items_UnknownKey_RaisesKeyNotFound;
begin
  const Numbers = CreateNumbers;

  Assert.WillRaise(
    procedure
    begin
      Numbers[1];
    end,
    EKeyNotFound);
end;

procedure TDictionaryContractTests.Items_Assign_AddsAndReplaces;
begin
  const Numbers = CreateNumbers;

  Numbers[1] := 'one';
  Numbers[1] := 'uno';
  Numbers.AddOrSet(2, 'two');

  Assert.AreEqual(2, Numbers.Count);
  Assert.AreEqual('uno', Numbers[1]);
  Assert.AreEqual('two', Numbers[2]);
end;

procedure TDictionaryContractTests.TryGetValue_UnknownKey_ReturnsDefault;
begin
  const Numbers = CreateNumbers;
  Numbers.Add(1, 'one');
  var Value := 'before';

  Assert.IsTrue(Numbers.TryGetValue(1, Value));
  Assert.AreEqual('one', Value);
  Assert.IsFalse(Numbers.TryGetValue(2, Value));
  Assert.AreEqual('', Value);
end;

procedure TDictionaryContractTests.Contains_PairWithBuiltString_FindsIt;
begin
  const Texts = CreateTexts;
  Texts.Add('ab', 'cd');
  var Key := 'ab';
  var Value := 'cd';
  UniqueString(Key);
  UniqueString(Value);

  const Wanted = TPair<string, string>.Create(Key, Value);
  const OtherValue = TPair<string, string>.Create(Key, 'ce');
  const OtherKey = TPair<string, string>.Create('ac', Value);

  Assert.IsTrue(Texts.Contains(Wanted));
  Assert.IsTrue(Texts.Query.Contains(Wanted));
  Assert.IsFalse(Texts.Contains(OtherValue));
  Assert.IsFalse(Texts.Query.Contains(OtherValue));
  Assert.IsFalse(Texts.Contains(OtherKey));
  Assert.IsFalse(Texts.Query.Contains(OtherKey));
end;

procedure TDictionaryContractTests.Keys_CaseInsensitiveComparer_FindsOtherCase;
begin
  const Texts = CreateIgnoreCaseTexts;
  Texts.Add('Alpha', 'one');

  const Wanted = TPair<string, string>.Create('ALPHA', 'one');
  const OtherValueCase = TPair<string, string>.Create('ALPHA', 'ONE');

  Assert.IsTrue(Texts.ContainsKey('alpha'));
  Assert.AreEqual('one', Texts['aLPHA']);
  Assert.IsTrue(Texts.Contains(Wanted));
  Assert.IsTrue(Texts.Query.Contains(Wanted));
  Assert.IsFalse(Texts.Contains(OtherValueCase));
  Assert.IsFalse(Texts.Query.Contains(OtherValueCase));
  Assert.IsFalse(Texts.TryAdd('ALPHA', 'two'));
end;

procedure TDictionaryContractTests.KeysAndValues_ReturnContent;
begin
  const Numbers = CreateNumbers;
  Numbers.Add(1, 'one');
  Numbers.Add(2, 'two');

  var KeySum := 0;
  for var Key in Numbers.Keys do
  begin
    KeySum := KeySum + Key;
  end;
  const Texts = Numbers.Values;

  Assert.AreEqual(3, KeySum);
  Assert.AreEqual(2, Integer(Length(Texts)));
  Assert.IsTrue(TQuery.From<string>(Texts).Contains('two'));
end;

procedure TDictionaryContractTests.Remove_Key_RemovesEntry;
begin
  const Numbers = CreateNumbers;
  Numbers.Add(1, 'one');
  Numbers.Add(2, 'two');

  Assert.IsTrue(Numbers.Remove(1));
  Assert.IsFalse(Numbers.Remove(1));
  Assert.AreEqual(1, Numbers.Count);
  Assert.AreEqual('two', Numbers[2]);
end;

procedure TDictionaryContractTests.Remove_OwnedValue_FreesIt;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));

  Assert.IsTrue(Objects.Remove(1));

  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TDictionaryContractTests.TryExtract_OwnedValue_KeepsItAlive;
begin
  const Objects = CreateObjects;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(1, Element);

  var Extracted: TTrackedObject;
  Assert.IsTrue(Objects.TryExtract(1, Extracted));
  try
    Assert.IsTrue(Extracted = Element);
    Assert.IsTrue(Objects.IsEmpty);
    Assert.AreEqual(0, FDestroyedCount);
  finally
    Extracted.Free;
  end;
end;

procedure TDictionaryContractTests.TryExtract_UnknownKey_ReturnsFalse;
begin
  const Numbers = CreateNumbers;
  var Value := 'before';

  Assert.IsFalse(Numbers.TryExtract(1, Value));
  Assert.AreEqual('', Value);
end;

procedure TDictionaryContractTests.AddOrSet_SameObject_DoesNotFree;
begin
  const Objects = CreateObjects;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(1, Element);

  Objects.AddOrSet(1, Element);
  Objects[1] := Element;

  Assert.AreEqual(0, FDestroyedCount);
  Assert.IsTrue(Objects[1] = Element);
end;

procedure TDictionaryContractTests.AddOrSet_OtherObject_FreesOld;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  const Replacement = TTrackedObject.Create(@FDestroyedCount);

  Objects.AddOrSet(1, Replacement);

  Assert.AreEqual(1, FDestroyedCount);
  Assert.IsTrue(Objects[1] = Replacement);
end;

procedure TDictionaryContractTests.Clear_OwnedValues_FreesThem;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Objects.Add(2, TTrackedObject.Create(@FDestroyedCount));

  Objects.Clear;

  Assert.AreEqual(2, FDestroyedCount);
  Assert.IsTrue(Objects.IsEmpty);
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Assert.AreEqual(1, Objects.Count);
end;

procedure TDictionaryContractTests.Destroy_OwnedValues_FreesThem;
begin
  var Objects := CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Objects.Add(2, TTrackedObject.Create(@FDestroyedCount));

  Objects := nil;

  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TDictionaryContractTests.NilValue_Owned_IsHandled;
begin
  const Objects = CreateObjects;
  Objects.Add(1, nil);
  Objects.Add(2, nil);
  Objects.Add(3, nil);

  Objects[1] := nil;
  Assert.IsTrue(Objects.Remove(1));
  Assert.IsFalse(Objects.Remove(4));
  Objects[2] := TTrackedObject.Create(@FDestroyedCount);
  Objects.Clear;

  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TDictionaryContractTests.GetOrAdd_AbsentKey_StoresFactoryResult;
begin
  const Numbers = CreateNumbers;
  var Calls := 0;
  const CreateText: TFunc<Integer, string> =
    function(Key: Integer): string
    begin
      Inc(Calls);
      Result := Format('number %d', [Key]);
    end;

  Assert.AreEqual('number 7', Numbers.GetOrAdd(7, CreateText));
  Assert.AreEqual('number 7', Numbers.GetOrAdd(7, CreateText));
  Assert.AreEqual(1, Calls);
  Assert.AreEqual(1, Numbers.Count);
end;

procedure TDictionaryContractTests.GetOrAdd_StoredMeanwhile_FreesSurplus;
begin
  const Objects = CreateObjects;
  const Winner = TTrackedObject.Create(@FDestroyedCount);

  // The factory stores a value itself, which is what another thread could do at that moment.
  const Stored = Objects.GetOrAdd(1,
    function(Key: Integer): TTrackedObject
    begin
      Objects.Add(Key, Winner);
      Result := TTrackedObject.Create(@FDestroyedCount);
    end);

  Assert.IsTrue(Stored = Winner);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TDictionaryContractTests.GetOrAdd_FactoryReturnsStored_DoesNotFree;
begin
  const Objects = CreateObjects;
  const Element = TTrackedObject.Create(@FDestroyedCount);

  const Stored = Objects.GetOrAdd(1,
    function(Key: Integer): TTrackedObject
    begin
      Objects.Add(Key, Element);
      Result := Element;
    end);

  Assert.IsTrue(Stored = Element);
  Assert.AreEqual(0, FDestroyedCount);
end;

procedure TDictionaryContractTests.GetOrAdd_ManyThreads_OneStoredValue;
const
  ThreadCount = 8;
  KeyCount = 100;
begin
  const Objects = CreateObjects;
  var Destroyed := 0;
  var Created := 0;
  var Seen: TArray<TArray<TTrackedObject>>;
  SetLength(Seen, ThreadCount, KeyCount);

  // Surplus objects are freed by several threads at once, so each object counts itself separately.
  var DestroyedPerThread: TArray<Integer>;
  SetLength(DestroyedPerThread, ThreadCount);

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Key := 0 to KeyCount - 1 do
      begin
        Seen[ThreadIndex][Key] := Objects.GetOrAdd(Key,
          function(Unused: Integer): TTrackedObject
          begin
            AtomicIncrement(Created);
            Result := TTrackedObject.Create(@DestroyedPerThread[ThreadIndex]);
          end);
      end;
    end);

  for var Count in DestroyedPerThread do
  begin
    Destroyed := Destroyed + Count;
  end;
  Assert.AreEqual(KeyCount, Objects.Count);
  Assert.AreEqual(KeyCount, Created - Destroyed);
  for var ThreadIndex: Integer := 1 to ThreadCount - 1 do
  begin
    for var Key := 0 to KeyCount - 1 do
    begin
      Assert.IsTrue(Seen[0][Key] = Seen[ThreadIndex][Key]);
    end;
  end;

  // The remaining objects count into the local array, so they must be gone before it is.
  Objects.Clear;
end;

procedure TDictionaryContractTests.ValuesLeaving_AreReleasedOutsideLock;
begin
  const Interfaces = CreateInterfaces;
  const Probe = CreateLockProbe(
    function: Integer
    begin
      Result := Interfaces.Count;
    end);
  for var Key := 1 to 4 do
  begin
    AddProbe(Interfaces, Key, Probe);
  end;

  Interfaces.Remove(1);
  Interfaces[2] := nil;
  Interfaces.AddOrSet(3, nil);
  Interfaces.Clear;

  Assert.AreEqual(4, FDestroyedCount);
end;

procedure TDictionaryContractTests.KeyLeaving_IsReleasedOutsideLock;
begin
  const Single = CreateSingleKey;
  const Probe = CreateLockProbe(
    function: Integer
    begin
      Result := Single.Count;
    end);
  const OtherKey: IInterface = TInterfacedObject.Create;

  AddKeyProbe(Single, Probe);
  Single.Remove(OtherKey);
  Assert.AreEqual(1, FDestroyedCount);

  AddKeyProbe(Single, Probe);
  Single.Clear;
  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TDictionaryContractTests.AsReadOnly_LaterAdd_IsVisible;
begin
  const Numbers = CreateNumbers;
  const View = Numbers.AsReadOnly;

  Numbers.Add(1, 'one');

  Assert.AreEqual(1, View.Count);
  Assert.AreEqual('one', View[1]);
end;

procedure TDictionaryContractTests.AsReadOnly_Reading_DelegatesToDictionary;
begin
  var Numbers := CreateNumbers;
  Numbers.Add(1, 'one');
  const View = Numbers.AsReadOnly;
  const Wanted = TPair<Integer, string>.Create(1, 'one');
  Numbers := nil;

  var Value: string;
  Assert.IsFalse(View.IsEmpty);
  Assert.IsTrue(View.ContainsKey(1));
  Assert.IsTrue(View.TryGetValue(1, Value));
  Assert.AreEqual('one', Value);
  Assert.IsTrue(View.Contains(Wanted));
  Assert.AreEqual(1, View.Keys[0]);
  Assert.AreEqual('one', View.Values[0]);
  Assert.AreEqual(1, Integer(Length(View.ToArray)));
  Assert.AreEqual(1, View.Query.First.Key);
  for var Pair in View do
  begin
    Assert.AreEqual('one', Pair.Value);
  end;
end;

procedure TDictionaryContractTests.ForIn_RemoveInsideLoop_IteratesSnapshot;
begin
  const Numbers = CreateNumbers;
  Numbers.Add(1, 'one');
  Numbers.Add(2, 'two');

  var Visits := 0;
  for var Pair in Numbers do
  begin
    Numbers.Remove(Pair.Key);
    Inc(Visits);
  end;

  Assert.AreEqual(2, Visits);
  Assert.IsTrue(Numbers.IsEmpty);
end;

procedure TDictionaryContractTests.Mixed_ManyThreads_EndsExact;
const
  WriterCount = 4;
  ReaderCount = 4;
  KeysPerWriter = 5000;
  KeyCount = WriterCount * KeysPerWriter;
begin
  const Counters = CreateCounters;
  var FinishedWriters := 0;

  TTestThreads.Run(WriterCount + ReaderCount,
    procedure(ThreadIndex: Integer)
    begin
      const IsWriter = (ThreadIndex < WriterCount);
      if IsWriter then
      begin
        for var Number := 0 to KeysPerWriter - 1 do
        begin
          const Key = ThreadIndex * KeysPerWriter + Number;
          Counters.Add(Key, Key);
        end;
        AtomicIncrement(FinishedWriters);
      end
      else
      begin
        var Probe := 0;
        repeat
          var Value: Integer;
          const IsWrong = Counters.TryGetValue(Probe, Value) and (Value <> Probe);
          if IsWrong then
            raise EKeyNotFound.CreateFmt('Unexpected value %d', [Value]);

          Probe := (Probe + 1) mod KeyCount;
          Counters.ContainsKey(Probe);
          const IsSnapshotTurn = (Probe mod 1000 = 0);
          if IsSnapshotTurn then
          begin
            Counters.ToArray;
          end;
        until AtomicCmpExchange(FinishedWriters, 0, 0) = WriterCount;
      end;
    end);

  Assert.AreEqual(KeyCount, Counters.Count);
end;

procedure TDictionaryContractTests.AddOrUpdate_AbsentKey_StoresNewValue;
begin
  const Counters = CreateCounters;

  const Stored = Counters.AddOrUpdate(1, 5,
    function(Current: Integer): Integer
    begin
      Result := Current + 1;
    end);

  Assert.AreEqual(5, Stored);
  Assert.AreEqual(5, Counters[1]);
end;

procedure TDictionaryContractTests.AddOrUpdate_PresentKey_StoresUpdate;
begin
  const Counters = CreateCounters;
  Counters.Add(1, 5);

  const Stored = Counters.AddOrUpdate(1, 100,
    function(Current: Integer): Integer
    begin
      Result := Current + 1;
    end);

  Assert.AreEqual(6, Stored);
  Assert.AreEqual(6, Counters[1]);
  Assert.AreEqual(1, Counters.Count);
end;

procedure TDictionaryContractTests.AddOrUpdate_ChangedMeanwhile_UpdatesNewestValue;
begin
  const Counters = CreateCounters;
  Counters.Add(1, 5);
  var Calls := 0;

  // The update stores a value itself, which is what another thread could do at that moment.
  Counters.AddOrUpdate(1, 100,
    function(Current: Integer): Integer
    begin
      Inc(Calls);
      if Calls = 1 then
      begin
        Counters[1] := 50;
      end;
      Result := Current + 1;
    end);

  Assert.AreEqual(2, Calls);
  Assert.AreEqual(51, Counters[1]);
end;

procedure TDictionaryContractTests.AddOrUpdate_RemovedMeanwhile_StoresNewValue;
begin
  const Counters = CreateCounters;
  Counters.Add(1, 5);

  Counters.AddOrUpdate(1, 100,
    function(Current: Integer): Integer
    begin
      Counters.Remove(1);
      Result := Current + 1;
    end);

  Assert.AreEqual(100, Counters[1]);
end;

procedure TDictionaryContractTests.AddOrUpdate_OtherKeyChangedMeanwhile_RunsOnce;
begin
  const Counters = CreateCounters;
  Counters.Add(1, 5);
  var Calls := 0;

  Counters.AddOrUpdate(1, 100,
    function(Current: Integer): Integer
    begin
      Inc(Calls);
      Counters[2] := Calls;
      Result := Current + 1;
    end);

  Assert.AreEqual(1, Calls);
  Assert.AreEqual(6, Counters[1]);
end;

procedure TDictionaryContractTests.AddOrUpdate_OtherOwnedObject_FreesOldAndUnusedNew;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  const Replacement = TTrackedObject.Create(@FDestroyedCount);

  const Stored = Objects.AddOrUpdate(1, TTrackedObject.Create(@FDestroyedCount),
    function(Current: TTrackedObject): TTrackedObject
    begin
      Result := Replacement;
    end);

  Assert.IsTrue(Stored = Replacement);
  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TDictionaryContractTests.AddOrUpdate_SameOwnedObject_IsKept;
begin
  const Objects = CreateObjects;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(1, Element);

  const Stored = Objects.AddOrUpdate(1, nil,
    function(Current: TTrackedObject): TTrackedObject
    begin
      Result := Current;
    end);

  Assert.IsTrue(Stored = Element);
  Assert.AreEqual(0, FDestroyedCount);
end;

procedure TDictionaryContractTests.AddOrUpdate_RetryOwned_FreesSurplus;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  var Calls := 0;

  Objects.AddOrUpdate(1, nil,
    function(Current: TTrackedObject): TTrackedObject
    begin
      Inc(Calls);
      if Calls = 1 then
      begin
        Objects[1] := TTrackedObject.Create(@FDestroyedCount);
      end;
      Result := TTrackedObject.Create(@FDestroyedCount);
    end);

  // Four objects were made: the first, the one stored meanwhile, the surplus and the one that stays.
  Assert.AreEqual(2, Calls);
  Assert.AreEqual(3, FDestroyedCount);
end;

procedure TDictionaryContractTests.AddOrUpdate_UpdateRaises_KeepsOldAndFreesNew;
begin
  const Objects = CreateObjects;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(1, Element);

  Assert.WillRaise(
    procedure
    begin
      Objects.AddOrUpdate(1, TTrackedObject.Create(@FDestroyedCount),
        function(Current: TTrackedObject): TTrackedObject
        begin
          raise EInvalidOpException.Create('No update');
        end);
    end,
    EInvalidOpException);

  Assert.IsTrue(Objects[1] = Element);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TDictionaryContractTests.AddOrUpdate_ManyThreads_CountsExactly;
const
  ThreadCount = 8;
  RoundCount = 2000;
  KeyCount = 4;
begin
  const Counters = CreateCounters;

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Round := 0 to RoundCount - 1 do
      begin
        Counters.AddOrUpdate(Round mod KeyCount, 1,
          function(Current: Integer): Integer
          begin
            Result := Current + 1;
          end);
      end;
    end);

  Assert.AreEqual(KeyCount, Counters.Count);
  for var Pair in Counters do
  begin
    Assert.AreEqual(ThreadCount * RoundCount div KeyCount, Pair.Value);
  end;
end;

procedure TDictionaryContractTests.RemoveAll_Matches_AreRemoved;
begin
  const Counters = CreateCounters;
  for var Key := 1 to 6 do
  begin
    Counters.Add(Key, Key * 10);
  end;

  const RemovedCount = Counters.RemoveAll(
    function(Pair: TPair<Integer, Integer>): Boolean
    begin
      Result := Odd(Pair.Key) or (Pair.Value = 60);
    end);

  Assert.AreEqual(4, RemovedCount);
  Assert.AreEqual(2, Counters.Count);
  Assert.AreEqual(20, Counters[2]);
  Assert.AreEqual(40, Counters[4]);
end;

procedure TDictionaryContractTests.RemoveAll_ReplacedMeanwhile_KeepsNewValue;
begin
  const Counters = CreateCounters;
  Counters.Add(1, 10);
  Counters.Add(2, 20);

  const RemovedCount = Counters.RemoveAll(
    function(Pair: TPair<Integer, Integer>): Boolean
    begin
      Counters[1] := 11;
      Result := True;
    end);

  Assert.AreEqual(1, RemovedCount);
  Assert.AreEqual(11, Counters[1]);
end;

procedure TDictionaryContractTests.RemoveAll_OwnedValues_FreesThem;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Objects.Add(2, TTrackedObject.Create(@FDestroyedCount));

  Objects.RemoveAll(
    function(Pair: TPair<Integer, TTrackedObject>): Boolean
    begin
      Result := (Pair.Key = 1);
    end);

  Assert.AreEqual(1, FDestroyedCount);
  Assert.IsTrue(Objects.ContainsKey(2));
end;

procedure TDictionaryContractTests.RemoveAll_Interfaces_AreReleasedOutsideLock;
begin
  const Interfaces = CreateInterfaces;
  const Probe = CreateLockProbe(
    function: Integer
    begin
      Result := Interfaces.Count;
    end);
  AddProbe(Interfaces, 1, Probe);
  AddProbe(Interfaces, 2, Probe);

  Interfaces.RemoveAll(
    function(Pair: TPair<Integer, IInterface>): Boolean
    begin
      Result := True;
    end);

  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TDictionaryContractTests.ExtractAll_OwnedValues_HandsThemOver;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));

  const Extracted = Objects.ExtractAll;

  Assert.IsTrue(Objects.IsEmpty);
  Assert.AreEqual(0, FDestroyedCount);
  Assert.AreEqual<NativeInt>(1, Length(Extracted));
  Assert.AreEqual(1, Extracted[0].Key);
  Extracted[0].Value.Free;
end;

procedure TDictionaryContractTests.AddOrUpdate_RemovedMeanwhile_KeepsArgumentAlive;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  var DestroyedInside := -1;

  Objects.AddOrUpdate(1, nil,
    function(Current: TTrackedObject): TTrackedObject
    begin
      Objects.Remove(1);
      DestroyedInside := FDestroyedCount;
      Result := Current;
    end);

  Assert.AreEqual(0, DestroyedInside);
  Assert.AreEqual(1, FDestroyedCount);
  Assert.IsNull(Objects[1]);
end;

procedure TDictionaryContractTests.AddOrUpdate_ManyThreadsOwned_FreesEachOnce;
const
  ThreadCount = 8;
  RoundCount = 2000;
begin
  const Objects = CreateObjects;
  var CreatedCount := 0;
  var DestroyedCounts: TArray<Integer>;
  SetLength(DestroyedCounts, ThreadCount * RoundCount);

  // Each object counts its own destruction, so freeing one twice shows as well.
  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Round := 1 to RoundCount do
      begin
        const FirstObject = TTrackedObject.Create(@DestroyedCounts[AtomicIncrement(CreatedCount) - 1]);
        const IsRemover = (Round mod 50 = 0);
        if IsRemover then
        begin
          Objects.Remove(1);
        end;
        Objects.AddOrUpdate(1, FirstObject,
          function(Current: TTrackedObject): TTrackedObject
          begin
            Result := FirstObject;
          end);
      end;
    end);
  Objects.Clear;

  for var Index := 0 to CreatedCount - 1 do
  begin
    Assert.AreEqual(1, DestroyedCounts[Index]);
  end;
end;

procedure TDictionaryContractTests.AddOrSet_ManyThreadsOwned_FreesEachOnce;
const
  ThreadCount = 8;
  RoundCount = 5000;
begin
  const Objects = CreateObjects;
  var CreatedCount := 0;
  var DestroyedCounts: TArray<Integer>;
  SetLength(DestroyedCounts, ThreadCount * RoundCount);

  TTestThreads.Run(ThreadCount,
    procedure(ThreadIndex: Integer)
    begin
      for var Round := 1 to RoundCount do
      begin
        const Element = TTrackedObject.Create(@DestroyedCounts[AtomicIncrement(CreatedCount) - 1]);
        Objects.AddOrSet(1, Element);
      end;
    end);
  Objects.Clear;

  for var DestroyedCount in DestroyedCounts do
  begin
    Assert.AreEqual(1, DestroyedCount);
  end;
end;

procedure TDictionaryContractTests.GetOrAdd_FactoryStoresItself_KeepsIt;
begin
  const Objects = CreateObjects;

  const Stored = Objects.GetOrAdd(1,
    function(Key: Integer): TTrackedObject
    begin
      Result := TTrackedObject.Create(@FDestroyedCount);
      Objects.Add(Key, Result);
    end);

  Assert.IsTrue(Objects[1] = Stored);
  Assert.AreEqual(0, FDestroyedCount);
end;

procedure TDictionaryContractTests.AddOrUpdate_NewValueStoredAlready_FreesItOnce;
begin
  const Objects = CreateObjects;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(1, Element);
  const Replacement = TTrackedObject.Create(@FDestroyedCount);

  Objects.AddOrUpdate(1, Element,
    function(Current: TTrackedObject): TTrackedObject
    begin
      Result := Replacement;
    end);

  Assert.IsTrue(Objects[1] = Replacement);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TDictionaryContractTests.AddOrUpdate_NewValueStoredAlreadyAndUpdateRaises_KeepsIt;
begin
  const Objects = CreateObjects;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(1, Element);

  Assert.WillRaise(
    procedure
    begin
      Objects.AddOrUpdate(1, Element,
        function(Current: TTrackedObject): TTrackedObject
        begin
          raise EInvalidOpException.Create('No update');
        end);
    end,
    EInvalidOpException);

  Assert.IsTrue(Objects[1] = Element);
  Assert.AreEqual(0, FDestroyedCount);
end;

procedure TDictionaryContractTests.AddOrUpdate_NewValueStoredAlreadyAndRemovedMeanwhile_RaisesKeyNotFound;
begin
  const Objects = CreateObjects;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(1, Element);

  Assert.WillRaise(
    procedure
    begin
      Objects.AddOrUpdate(1, Element,
        function(Current: TTrackedObject): TTrackedObject
        begin
          Objects.Remove(1);
          Result := Current;
        end);
    end,
    EKeyNotFound);

  Assert.IsTrue(Objects.IsEmpty);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TDictionaryContractTests.AddOrUpdate_UpdateChangesOwnKey_RaisesUpdateConflict;
begin
  const Counters = CreateCounters;
  Counters.Add(1, 0);

  Assert.WillRaise(
    procedure
    begin
      Counters.AddOrUpdate(1, 0,
        function(Current: Integer): Integer
        begin
          Counters[1] := Current + 1;
          Result := 0;
        end);
    end,
    EUpdateConflict);

  Assert.AreEqual(1, Counters.Count);
end;

procedure TDictionaryContractTests.TryExtract_ValueInUseByOtherThread_WaitsForUpdate;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  var Extractor: TBackgroundWork := nil;
  var IsExtractorBlocked := False;
  var DestroyedInside := -1;

  Objects.AddOrUpdate(1, nil,
    function(Current: TTrackedObject): TTrackedObject
    begin
      if not Assigned(Extractor) then
      begin
        Extractor := TBackgroundWork.Create(
          procedure
          begin
            var Extracted: TTrackedObject;
            Objects.TryExtract(1, Extracted);
            Extracted.Free;
          end);
        IsExtractorBlocked := Extractor.IsBlocked;
        DestroyedInside := FDestroyedCount;
      end;
      Result := Current;
    end);
  Extractor.Free;

  Assert.IsTrue(IsExtractorBlocked);
  Assert.AreEqual(0, DestroyedInside);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TDictionaryContractTests.ExtractAll_ValueInUseByOtherThread_WaitsForPredicate;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  var Extractor: TBackgroundWork := nil;
  var IsExtractorBlocked := False;

  const RemovedCount = Objects.RemoveAll(
    function(Pair: TPair<Integer, TTrackedObject>): Boolean
    begin
      Extractor := TBackgroundWork.Create(
        procedure
        begin
          for var Extracted in Objects.ExtractAll do
          begin
            Extracted.Value.Free;
          end;
        end);
      IsExtractorBlocked := Extractor.IsBlocked;
      Result := True;
    end);
  Extractor.Free;

  Assert.IsTrue(IsExtractorBlocked);
  Assert.AreEqual(0, RemovedCount);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TDictionaryContractTests.TryExtract_InsideOwnUpdate_HandsItOver;
begin
  const Objects = CreateObjects;
  const Element = TTrackedObject.Create(@FDestroyedCount);
  Objects.Add(1, Element);
  var Extracted: TTrackedObject := nil;

  Objects.AddOrUpdate(1, nil,
    function(Current: TTrackedObject): TTrackedObject
    begin
      Objects.TryExtract(1, Extracted);
      Result := Current;
    end);

  Assert.IsTrue(Extracted = Element);
  Assert.AreEqual(0, FDestroyedCount);
  Element.Free;
end;

procedure TDictionaryContractTests.RemoveAll_ValueRemovedMeanwhile_KeepsItAliveForPredicate;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TTrackedObject.Create(@FDestroyedCount));
  Objects.Add(2, TTrackedObject.Create(@FDestroyedCount));
  var DestroyedInside := 0;

  const RemovedCount = Objects.RemoveAll(
    function(Pair: TPair<Integer, TTrackedObject>): Boolean
    begin
      Objects.Clear;
      Inc(DestroyedInside, FDestroyedCount);
      Result := True;
    end);

  Assert.AreEqual(0, RemovedCount);
  Assert.AreEqual(0, DestroyedInside);
  Assert.AreEqual(2, FDestroyedCount);
end;

procedure TDictionaryContractTests.Clear_DestructorRaises_FreesOthers;
begin
  const Objects = CreateObjects;
  Objects.Add(1, TRaisingObject.Create(@FDestroyedCount));
  Objects.Add(2, TTrackedObject.Create(@FDestroyedCount));
  Objects.Add(3, TRaisingObject.Create(@FDestroyedCount));

  Assert.WillRaise(
    procedure
    begin
      Objects.Clear;
    end,
    EDestruction);

  Assert.IsTrue(Objects.IsEmpty);
  Assert.AreEqual(3, FDestroyedCount);
end;

procedure TDictionaryContractTests.Contains_OtherThreadRemovesPair_WaitsForComparison;
begin
  const Objects = CreateObjects;
  const Element = TComparedObject.Create(@FDestroyedCount);
  Objects.Add(1, Element);
  var Remover: TBackgroundWork := nil;
  var IsRemoverBlocked := False;
  Element.OnCompare :=
    procedure
    begin
      Remover := TBackgroundWork.Create(
        procedure
        begin
          Objects.Remove(1);
        end);
      IsRemoverBlocked := Remover.IsBlocked;
    end;

  const IsFound = Objects.Contains(TPair<Integer, TTrackedObject>.Create(1, Element));
  Remover.Free;

  Assert.IsTrue(IsFound);
  Assert.IsTrue(IsRemoverBlocked);
  Assert.AreEqual(1, FDestroyedCount);
end;

{ TDictionaryTests }

function TDictionaryTests.CreateNumbers: IDictionary<Integer, string>;
begin
  Result := TCollections.NewDictionary<Integer, string>;
end;

function TDictionaryTests.CreateTexts: IDictionary<string, string>;
begin
  Result := TCollections.NewDictionary<string, string>;
end;

function TDictionaryTests.CreateIgnoreCaseTexts: IDictionary<string, string>;
begin
  const IgnoreCase = TEqualityComparer<string>.Construct(
    function(const Left, Right: string): Boolean
    begin
      Result := SameText(Left, Right);
    end,
    function(const Value: string): Integer
    begin
      Result := Length(Value);
    end);
  Result := TCollections.NewDictionary<string, string>(IgnoreCase);
end;

function TDictionaryTests.CreateObjects: IDictionary<Integer, TTrackedObject>;
begin
  Result := TCollections.NewObjectDictionary<Integer, TTrackedObject>;
end;

function TDictionaryTests.CreateInterfaces: IDictionary<Integer, IInterface>;
begin
  Result := TCollections.NewDictionary<Integer, IInterface>;
end;

function TDictionaryTests.CreateCounters: IDictionary<Integer, Integer>;
begin
  Result := TCollections.NewDictionary<Integer, Integer>;
end;

function TDictionaryTests.CreateSingleKey: IDictionary<IInterface, Integer>;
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
  Result := TCollections.NewDictionary<IInterface, Integer>(AllEqual);
end;

function TDictionaryTests.CreateFailingComparer: IEqualityComparer<Integer>;
begin
  Result := TEqualityComparer<Integer>.Construct(
    function(const Left, Right: Integer): Boolean
    begin
      Result := (Left = Right);
    end,
    function(const Value: Integer): Integer
    begin
      if FIsFailing then
        raise EInvalidOpException.Create('No hash');
      Result := Value;
    end);
end;

procedure TDictionaryTests.NewObjectDictionary_Comparer_IsUsed;
begin
  const Objects = TCollections.NewObjectDictionary<string, TObject>(TIStringComparer.Ordinal);
  Objects.Add('Alpha', TObject.Create);

  Assert.IsTrue(Objects.ContainsKey('ALPHA'));
end;

procedure TDictionaryTests.GetOrAdd_ComparerRaises_FreesCreatedObject;
begin
  FIsFailing := False;
  const Objects = TCollections.NewObjectDictionary<Integer, TTrackedObject>(CreateFailingComparer);
  var DestroyedCount := 0;

  Assert.WillRaise(
    procedure
    begin
      Objects.GetOrAdd(1,
        function(Key: Integer): TTrackedObject
        begin
          FIsFailing := True;
          Result := TTrackedObject.Create(@DestroyedCount);
        end);
    end,
    EInvalidOpException);

  Assert.AreEqual(1, DestroyedCount);
end;

procedure TDictionaryTests.AddOrUpdate_ComparerRaises_FreesUpdatedObject;
begin
  FIsFailing := False;
  const Objects = TCollections.NewObjectDictionary<Integer, TTrackedObject>(CreateFailingComparer);
  var DestroyedCount := 0;
  Objects.Add(1, TTrackedObject.Create(@DestroyedCount));

  Assert.WillRaise(
    procedure
    begin
      Objects.AddOrUpdate(1, nil,
        function(Current: TTrackedObject): TTrackedObject
        begin
          FIsFailing := True;
          Result := TTrackedObject.Create(@DestroyedCount);
        end);
    end,
    EInvalidOpException);

  Assert.AreEqual(1, DestroyedCount);
  Assert.AreEqual(1, Objects.Count);
end;

procedure TDictionaryTests.Items_NaNKey_IsFound;
begin
  const Texts = TCollections.NewDictionary<Double, string>;

  Texts[Double.NaN] := 'first';
  Texts[Double.NaN] := 'second';

  Assert.AreEqual(1, Texts.Count);
  Assert.AreEqual('second', Texts[Double.NaN]);
end;

{ TToDictionaryTests }

function TToDictionaryTests.CreateAllEqualComparer: IEqualityComparer<Integer>;
begin
  Result := TEqualityComparer<Integer>.Construct(
    function(const Left, Right: Integer): Boolean
    begin
      Result := True;
    end,
    function(const Value: Integer): Integer
    begin
      Result := 0;
    end);
end;

procedure TToDictionaryTests.ToDictionary_InChain_Works;
begin
  const Large = TQuery.Range(1, 5).Where(
    function(Number: Integer): Boolean
    begin
      Result := (Number > 2);
    end);

  const Texts = TQuery.ToDictionary<string, Integer>(Large,
    function(Number: Integer): string
    begin
      Result := IntToStr(Number);
    end);

  Assert.AreEqual(3, Texts.Count);
  Assert.AreEqual(4, Texts['4']);
end;

procedure TToDictionaryTests.ToDictionary_DuplicateKey_RaisesDuplicateKey;
begin
  Assert.WillRaise(
    procedure
    begin
      TQuery.ToDictionary<Integer, Integer>(TQuery.Range(1, 3),
        function(Number: Integer): Integer
        begin
          Result := Number mod 2;
        end);
    end,
    EDuplicateKey);
end;

procedure TToDictionaryTests.ToDictionary_Comparer_IsUsed;
begin
  const AllEqual = CreateAllEqualComparer;
  const Query = TQuery.Range(1, 2);

  Assert.WillRaise(
    procedure
    begin
      TQuery.ToDictionary<Integer, Integer>(Query,
        function(Number: Integer): Integer
        begin
          Result := Number;
        end,
        AllEqual);
    end,
    EDuplicateKey);
end;

procedure TToDictionaryTests.ToDictionary_Objects_AreNotOwned;
begin
  var DestroyedCount := 0;
  const Element = TTrackedObject.Create(@DestroyedCount);
  try
    const Elements = TQuery.From<TTrackedObject>([Element]);
    var Lookup := TQuery.ToDictionary<Integer, TTrackedObject>(Elements,
      function(Item: TTrackedObject): Integer
      begin
        Result := 1;
      end);
    Lookup.Remove(1);
    Lookup.Add(1, Element);
    Lookup := nil;

    Assert.AreEqual(0, DestroyedCount);
  finally
    Element.Free;
  end;
end;

end.
