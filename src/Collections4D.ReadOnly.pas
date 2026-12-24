unit Collections4D.ReadOnly;

interface

uses
  System.Generics.Defaults,
  Collections4D.Interfaces;

type
  // A live view: every call goes to the list, which stays alive as long as the view.
  TReadOnlyList<T> = class(TInterfacedObject, IReadOnlyCollection<T>, IReadOnlyList<T>)
  private
    FList: IReadOnlyList<T>;

    function GetItem(const Index: Integer): T;

  public
    constructor Create(const List: IReadOnlyList<T>);

    function Contains(const Value: T): Boolean;
    function IndexOf(const Value: T): Integer;
    function ToArray: TArray<T>;
    function Query: TQuery<T>;
    function GetEnumerator: TSnapshotEnumerator<T>;

    function GetCount: Integer;
    function GetIsEmpty: Boolean;
  end;

implementation

{ TReadOnlyList<T> }

constructor TReadOnlyList<T>.Create(const List: IReadOnlyList<T>);
begin
  inherited Create;
  FList := List;
end;

function TReadOnlyList<T>.Contains(const Value: T): Boolean;
begin
  Result := FList.Contains(Value);
end;

function TReadOnlyList<T>.IndexOf(const Value: T): Integer;
begin
  Result := FList.IndexOf(Value);
end;

function TReadOnlyList<T>.ToArray: TArray<T>;
begin
  Result := FList.ToArray;
end;

function TReadOnlyList<T>.Query: TQuery<T>;
begin
  Result := FList.Query;
end;

function TReadOnlyList<T>.GetEnumerator: TSnapshotEnumerator<T>;
begin
  Result := FList.GetEnumerator;
end;

function TReadOnlyList<T>.GetCount: Integer;
begin
  Result := FList.Count;
end;

function TReadOnlyList<T>.GetIsEmpty: Boolean;
begin
  Result := FList.IsEmpty;
end;

function TReadOnlyList<T>.GetItem(const Index: Integer): T;
begin
  Result := FList[Index];
end;

end.
