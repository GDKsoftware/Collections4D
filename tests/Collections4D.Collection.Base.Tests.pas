unit Collections4D.Collection.Base.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Collections4D.Collection.Base')]
  TBaseCollectionTests = class
  public
    [Test]
    [TestCase('Fits', '1,True')]
    [TestCase('One too many', '2,False')]
    [TestCase('Largest amount', '2147483647,False')]
    procedure GuardRoom_AlmostFull_AcceptsWhatFits(const AddedCount: Integer; const IsAccepted: Boolean);
  end;

implementation

uses
  Collections4D.Collection.Base,
  Collections4D.Exceptions;

type
  // Says that it has room for one more item, without using the memory for the others.
  TAlmostFullCollection = class(TBaseCollection<Byte>)
  protected
    function Snapshot: TArray<Byte>; override;
    function DetachAll: TArray<Byte>; override;
    function ItemCount: Integer; override;

  public
    function Accepts(const AddedCount: Integer): Boolean;
  end;

{ TAlmostFullCollection }

function TAlmostFullCollection.Snapshot: TArray<Byte>;
begin
  Result := nil;
end;

function TAlmostFullCollection.DetachAll: TArray<Byte>;
begin
  Result := nil;
end;

function TAlmostFullCollection.ItemCount: Integer;
begin
  Result := High(Integer) - 1;
end;

function TAlmostFullCollection.Accepts(const AddedCount: Integer): Boolean;
begin
  Result := True;
  try
    GuardRoom(AddedCount);
  except
    on ETooManyItems do
    begin
      Result := False;
    end;
  end;
end;

{ TBaseCollectionTests }

procedure TBaseCollectionTests.GuardRoom_AlmostFull_AcceptsWhatFits(const AddedCount: Integer; const IsAccepted: Boolean);
begin
  const Collection = TAlmostFullCollection.Create;
  try
    Assert.AreEqual(IsAccepted, Collection.Accepts(AddedCount));
  finally
    Collection.Free;
  end;
end;

end.
