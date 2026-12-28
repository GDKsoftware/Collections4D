unit Collections4D.View;

interface

uses
  Collections4D.Interfaces,
  Collections4D.Enumerator;

type
  // The enumerator of a view. The one who asks for it frees it; for..in does that itself.
  TCollectionViewEnumerator<T: class> = class
  private
    FSnapshot: TSnapshotEnumerator<T>;

    function GetCurrent: T;

  public
    constructor Create(const Snapshot: TSnapshotEnumerator<T>);

    function MoveNext: Boolean;

    property Current: T read GetCurrent;
  end;

  // Shows a collection as an object, for code that reads through RTTI and cannot use an interface or a record.
  // Such code finds the members by name: they must stay public, and the enumerator must stay a class.
  // The view follows the collection and keeps it alive, but the caller frees the view itself.
  TCollectionView<T: class> = class
  private
    FCollection: IReadOnlyCollection<T>;

    function GetCount: Integer;
    function GetIsEmpty: Boolean;

  public
    // Raises EArgumentNilException when Collection is nil.
    constructor Create(const Collection: IReadOnlyCollection<T>);

    // Goes through a copy of the items.
    function GetEnumerator: TCollectionViewEnumerator<T>;

    property Count: Integer read GetCount;
    property IsEmpty: Boolean read GetIsEmpty;
  end;

implementation

uses
  System.SysUtils,
  Collections4D.Exceptions;

{ TCollectionViewEnumerator<T> }

constructor TCollectionViewEnumerator<T>.Create(const Snapshot: TSnapshotEnumerator<T>);
begin
  inherited Create;
  FSnapshot := Snapshot;
end;

function TCollectionViewEnumerator<T>.MoveNext: Boolean;
begin
  Result := FSnapshot.MoveNext;
end;

function TCollectionViewEnumerator<T>.GetCurrent: T;
begin
  Result := FSnapshot.Current;
end;

{ TCollectionView<T> }

constructor TCollectionView<T>.Create(const Collection: IReadOnlyCollection<T>);
begin
  inherited Create;
  if not Assigned(Collection) then
    raise EArgumentNilException.Create(ViewWithoutCollectionMessage);

  FCollection := Collection;
end;

function TCollectionView<T>.GetEnumerator: TCollectionViewEnumerator<T>;
begin
  const Snapshot = FCollection.GetEnumerator;
  Result := TCollectionViewEnumerator<T>.Create(Snapshot);
end;

function TCollectionView<T>.GetCount: Integer;
begin
  Result := FCollection.Count;
end;

function TCollectionView<T>.GetIsEmpty: Boolean;
begin
  Result := FCollection.IsEmpty;
end;

end.
