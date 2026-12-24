unit Collections4D.ReadOnly;

interface

uses
  System.Generics.Defaults,
  System.Generics.Collections,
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

  // A live view on a dictionary, like TReadOnlyList<T>.
  TReadOnlyDictionary<K, V> = class(TInterfacedObject, IReadOnlyCollection<TPair<K, V>>, IReadOnlyDictionary<K, V>)
  private
    FDictionary: IReadOnlyDictionary<K, V>;

    function GetItem(const Key: K): V;

  public
    constructor Create(const Dictionary: IReadOnlyDictionary<K, V>);

    function TryGetValue(const Key: K; out Value: V): Boolean;
    function ContainsKey(const Key: K): Boolean;
    function Keys: TArray<K>;
    function Values: TArray<V>;

    function Contains(const Value: TPair<K, V>): Boolean;
    function ToArray: TArray<TPair<K, V>>;
    function Query: TQuery<TPair<K, V>>;
    function GetEnumerator: TSnapshotEnumerator<TPair<K, V>>;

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

{ TReadOnlyDictionary<K, V> }

constructor TReadOnlyDictionary<K, V>.Create(const Dictionary: IReadOnlyDictionary<K, V>);
begin
  inherited Create;
  FDictionary := Dictionary;
end;

function TReadOnlyDictionary<K, V>.TryGetValue(const Key: K; out Value: V): Boolean;
begin
  Result := FDictionary.TryGetValue(Key, Value);
end;

function TReadOnlyDictionary<K, V>.ContainsKey(const Key: K): Boolean;
begin
  Result := FDictionary.ContainsKey(Key);
end;

function TReadOnlyDictionary<K, V>.Keys: TArray<K>;
begin
  Result := FDictionary.Keys;
end;

function TReadOnlyDictionary<K, V>.Values: TArray<V>;
begin
  Result := FDictionary.Values;
end;

function TReadOnlyDictionary<K, V>.Contains(const Value: TPair<K, V>): Boolean;
begin
  Result := FDictionary.Contains(Value);
end;

function TReadOnlyDictionary<K, V>.ToArray: TArray<TPair<K, V>>;
begin
  Result := FDictionary.ToArray;
end;

function TReadOnlyDictionary<K, V>.Query: TQuery<TPair<K, V>>;
begin
  Result := FDictionary.Query;
end;

function TReadOnlyDictionary<K, V>.GetEnumerator: TSnapshotEnumerator<TPair<K, V>>;
begin
  Result := FDictionary.GetEnumerator;
end;

function TReadOnlyDictionary<K, V>.GetCount: Integer;
begin
  Result := FDictionary.Count;
end;

function TReadOnlyDictionary<K, V>.GetIsEmpty: Boolean;
begin
  Result := FDictionary.IsEmpty;
end;

function TReadOnlyDictionary<K, V>.GetItem(const Key: K): V;
begin
  Result := FDictionary[Key];
end;

end.
