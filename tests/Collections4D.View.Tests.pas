unit Collections4D.View.Tests;

interface

uses
  DUnitX.TestFramework,
  Collections4D.Interfaces,
  Collections4D.TestObjects,
  Collections4D.View;

type
  [TestFixture]
  [Category('Collections4D.View')]
  TCollectionViewTests = class
  private
    FDestroyedCount: Integer;
    FList: IList<TTrackedObject>;
    FView: TCollectionView<TTrackedObject>;

    function AddItem: TTrackedObject;

  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;

    [Test]
    procedure Create_NilCollection_RaisesArgumentNil;
    [Test]
    procedure ForIn_Items_InOrderOfCollection;
    [Test]
    procedure ForIn_EmptyCollection_HasNoItems;
    [Test]
    procedure ForIn_ChangingCollection_KeepsSnapshot;
    [Test]
    procedure ForIn_BodyRaises_FreesEnumerator;
    [Test]
    procedure ForIn_Stack_StartsAtTop;
    [Test]
    procedure ForIn_CollectionChangedByOtherThreads_SeesWholeItems;
    [Test]
    procedure Members_ChangedCollection_FollowIt;
    [Test]
    procedure Destroy_View_KeepsCollection;
    [Test]
    procedure View_LastReference_KeepsCollectionAlive;
    [Test]
    procedure Rtti_View_GivesClassEnumerator;
    [Test]
    procedure Rtti_Enumerator_WalksItems;
    [Test]
    [TestCase('Count', 'Count')]
    [TestCase('IsEmpty', 'IsEmpty')]
    procedure Rtti_Property_IsPublic(const PropertyName: string);
  end;

implementation

uses
  System.SysUtils,
  System.Rtti,
  System.TypInfo,
  Collections4D.Factory,
  Collections4D.TestThreads;

{ TCollectionViewTests }

procedure TCollectionViewTests.Setup;
begin
  FDestroyedCount := 0;
  FList           := TCollections.NewObjectList<TTrackedObject>;
  FView           := TCollectionView<TTrackedObject>.Create(FList);
end;

procedure TCollectionViewTests.TearDown;
begin
  FreeAndNil(FView);
  FList := nil;
end;

function TCollectionViewTests.AddItem: TTrackedObject;
begin
  Result := TTrackedObject.Create(@FDestroyedCount);
  FList.Add(Result);
end;

procedure TCollectionViewTests.Create_NilCollection_RaisesArgumentNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TCollectionView<TTrackedObject>.Create(nil);
    end,
    EArgumentNilException);
end;

procedure TCollectionViewTests.ForIn_Items_InOrderOfCollection;
begin
  const First = AddItem;
  const Second = AddItem;

  var Seen: TArray<TTrackedObject> := [];
  for var Item in FView do
  begin
    Seen := Seen + [Item];
  end;

  Assert.AreEqual(2, Integer(Length(Seen)));
  Assert.AreSame(First, Seen[0]);
  Assert.AreSame(Second, Seen[1]);
end;

procedure TCollectionViewTests.ForIn_EmptyCollection_HasNoItems;
begin
  var SeenCount := 0;
  for var Item in FView do
  begin
    Inc(SeenCount);
  end;

  Assert.AreEqual(0, SeenCount);
end;

procedure TCollectionViewTests.ForIn_ChangingCollection_KeepsSnapshot;
begin
  AddItem;
  AddItem;

  var SeenCount := 0;
  for var Item in FView do
  begin
    AddItem;
    Inc(SeenCount);
  end;

  Assert.AreEqual(2, SeenCount);
  Assert.AreEqual(4, FView.Count);
end;

// The runner reports the enumerator as a leak when it stays behind.
procedure TCollectionViewTests.ForIn_BodyRaises_FreesEnumerator;
begin
  AddItem;

  Assert.WillRaise(
    procedure
    begin
      for var Item in FView do
      begin
        raise EInvalidOpException.Create('The body failed');
      end;
    end,
    EInvalidOpException);
end;

procedure TCollectionViewTests.ForIn_Stack_StartsAtTop;
begin
  const Bottom = AddItem;
  const Top = AddItem;
  const Stack = TCollections.NewStack<TTrackedObject>;
  Stack.Push(Bottom);
  Stack.Push(Top);

  const StackView = TCollectionView<TTrackedObject>.Create(Stack);
  try
    var Seen: TArray<TTrackedObject> := [];
    for var Item in StackView do
    begin
      Seen := Seen + [Item];
    end;

    Assert.AreEqual(2, Integer(Length(Seen)));
    Assert.AreSame(Top, Seen[0]);
    Assert.AreSame(Bottom, Seen[1]);
  finally
    StackView.Free;
  end;
end;

procedure TCollectionViewTests.ForIn_CollectionChangedByOtherThreads_SeesWholeItems;
const
  ThreadCount = 4;
  RoundCount  = 500;
begin
  const Shared = AddItem;
  const Changing = TCollections.NewList<TTrackedObject>;
  const ChangingView = TCollectionView<TTrackedObject>.Create(Changing);
  try
    var WrongCount := 0;
    TTestThreads.Run(ThreadCount,
      procedure(Number: Integer)
      begin
        for var Round := 1 to RoundCount do
        begin
          Changing.Add(Shared);
          for var Item in ChangingView do
          begin
            if Item <> Shared then
            begin
              AtomicIncrement(WrongCount);
            end;
          end;
          Changing.Remove(Shared);
        end;
      end);

    Assert.AreEqual(0, WrongCount);
    Assert.IsTrue(ChangingView.IsEmpty);
  finally
    ChangingView.Free;
  end;
end;

procedure TCollectionViewTests.Members_ChangedCollection_FollowIt;
begin
  Assert.AreEqual(0, FView.Count);
  Assert.IsTrue(FView.IsEmpty);

  AddItem;

  Assert.AreEqual(1, FView.Count);
  Assert.IsFalse(FView.IsEmpty);
end;

procedure TCollectionViewTests.Destroy_View_KeepsCollection;
begin
  AddItem;

  FreeAndNil(FView);

  Assert.AreEqual(1, FList.Count);
  Assert.AreEqual(0, FDestroyedCount);
end;

procedure TCollectionViewTests.View_LastReference_KeepsCollectionAlive;
begin
  AddItem;

  FList := nil;
  Assert.AreEqual(1, FView.Count);
  Assert.AreEqual(0, FDestroyedCount);

  FreeAndNil(FView);
  Assert.AreEqual(1, FDestroyedCount);
end;

procedure TCollectionViewTests.Rtti_View_GivesClassEnumerator;
begin
  const Context = TRttiContext.Create;
  const ViewType = Context.GetType(FView.ClassType);

  const Method = ViewType.GetMethod('GetEnumerator');

  Assert.IsNotNull(Method);
  Assert.AreEqual(0, Integer(Length(Method.GetParameters)));
  Assert.AreEqual<TTypeKind>(tkClass, Method.ReturnType.TypeKind);
end;

procedure TCollectionViewTests.Rtti_Enumerator_WalksItems;
begin
  const Added = AddItem;
  const Context = TRttiContext.Create;

  const Enumerator = FView.GetEnumerator;
  try
    const EnumeratorType = Context.GetType(Enumerator.ClassType);
    const MoveNext = EnumeratorType.GetMethod('MoveNext');
    const Current = EnumeratorType.GetProperty('Current');
    Assert.IsNotNull(MoveNext);
    Assert.IsNotNull(Current);
    Assert.AreEqual<TTypeKind>(tkClass, Current.PropertyType.TypeKind);

    const HasFirst = MoveNext.Invoke(Enumerator, []);
    Assert.IsTrue(HasFirst.AsBoolean);
    const Item = Current.GetValue(Enumerator);
    Assert.AreSame(Added, Item.AsObject);

    const HasSecond = MoveNext.Invoke(Enumerator, []);
    Assert.IsFalse(HasSecond.AsBoolean);
  finally
    Enumerator.Free;
  end;
end;

procedure TCollectionViewTests.Rtti_Property_IsPublic(const PropertyName: string);
begin
  const Context = TRttiContext.Create;
  const ViewType = Context.GetType(FView.ClassType);

  const Member = ViewType.GetProperty(PropertyName);

  Assert.IsNotNull(Member);
  Assert.AreEqual<TMemberVisibility>(mvPublic, Member.Visibility);
end;

end.
