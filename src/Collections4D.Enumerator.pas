unit Collections4D.Enumerator;

interface

type
  // Lets for..in walk the array it is created with; it keeps a reference to that array, not a copy.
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

implementation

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

end.
