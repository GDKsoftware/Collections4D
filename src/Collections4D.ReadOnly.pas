unit Collections4D.ReadOnly;

interface

uses
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Interfaces,
  Collections4D.Query,
  Collections4D.Enumerator;

type
  // A live view: every call goes to the collection, which stays alive as long as the view.
  TReadOnlyCollection<T> = class(TInterfacedObject, IReadOnlyCollection<T>)
  private
    FCollection: IReadOnlyCollection<T>;

  public
    constructor Create(const Collection: IReadOnlyCollection<T>);

    function Contains(const Value: T): Boolean;
    function ToArray: TArray<T>;
    function Query: TQuery<T>;
    function GetEnumerator: TSnapshotEnumerator<T>;

    function GetCount: Integer;
    function GetIsEmpty: Boolean;
  end;

  // A live view on a list, like TReadOnlyCollection<T>.
  TReadOnlyList<T> = class(TReadOnlyCollection<T>, IReadOnlyCollection<T>, IReadOnlyList<T>)
  private
    FList: IReadOnlyList<T>;

    function GetItem(const Index: Integer): T;

  public
    constructor Create(const List: IReadOnlyList<T>);

    function IndexOf(const Value: T): Integer;
  end;

  // A live view on a dictionary, like TReadOnlyCollection<T>.
  TReadOnlyDictionary<K, V> = class(TReadOnlyCollection<TPair<K, V>>, IReadOnlyCollection<TPair<K, V>>, IReadOnlyDictionary<K, V>)
  private
    FDictionary: IReadOnlyDictionary<K, V>;

    function GetItem(const Key: K): V;

  public
    constructor Create(const Dictionary: IReadOnlyDictionary<K, V>);

    function TryGetValue(const Key: K; out Value: V): Boolean;
    function ContainsKey(const Key: K): Boolean;
    function Keys: TArray<K>;
    function Values: TArray<V>;
  end;

implementation

{ TReadOnlyCollection<T> }

constructor TReadOnlyCollection<T>.Create(const Collection: IReadOnlyCollection<T>);
begin
  inherited Create;
  FCollection := Collection;
end;

function TReadOnlyCollection<T>.Contains(const Value: T): Boolean;
begin
  Result := FCollection.Contains(Value);
end;

function TReadOnlyCollection<T>.ToArray: TArray<T>;
begin
  Result := FCollection.ToArray;
end;

function TReadOnlyCollection<T>.Query: TQuery<T>;
begin
  Result := FCollection.Query;
end;

function TReadOnlyCollection<T>.GetEnumerator: TSnapshotEnumerator<T>;
begin
  Result := FCollection.GetEnumerator;
end;

function TReadOnlyCollection<T>.GetCount: Integer;
begin
  Result := FCollection.Count;
end;

function TReadOnlyCollection<T>.GetIsEmpty: Boolean;
begin
  Result := FCollection.IsEmpty;
end;

{ TReadOnlyList<T> }

constructor TReadOnlyList<T>.Create(const List: IReadOnlyList<T>);
begin
  inherited Create(List);
  FList := List;
end;

function TReadOnlyList<T>.IndexOf(const Value: T): Integer;
begin
  Result := FList.IndexOf(Value);
end;

function TReadOnlyList<T>.GetItem(const Index: Integer): T;
begin
  Result := FList[Index];
end;

{ TReadOnlyDictionary<K, V> }

constructor TReadOnlyDictionary<K, V>.Create(const Dictionary: IReadOnlyDictionary<K, V>);
begin
  inherited Create(Dictionary);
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

function TReadOnlyDictionary<K, V>.GetItem(const Key: K): V;
begin
  Result := FDictionary[Key];
end;

end.
