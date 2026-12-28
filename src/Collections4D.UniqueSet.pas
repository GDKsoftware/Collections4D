unit Collections4D.UniqueSet;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Interfaces,
  Collections4D.Collection.Base;

type
  // Hashed by the comparer; a value that is already present keeps the stored instance.
  // Elements are released outside the lock: that can run code of the caller.
  // The other set of an operation is read before the own lock is taken, so two sets are never locked at once.
  TInterfacedSet<T> = class(TBaseCollection<T>, IReadOnlyCollection<T>, ISet<T>)
  private
    // Holds the value as value too, because the RTL dictionary cannot hand out the key it stored.
    FItems: TDictionary<T, T>;
    FComparer: IEqualityComparer<T>;

    function CreateLookup(const Values: TArray<T>): TDictionary<T, Boolean>;

    // Called inside the lock.
    function IsCoveredBy(const Lookup: TDictionary<T, Boolean>): Boolean;

  protected
    function Snapshot: TArray<T>; override;
    function DetachAll: TArray<T>; override;
    function ItemCount: Integer; override;
    function EqualityComparer: IEqualityComparer<T>; override;

  public
    // A nil comparer means the default one.
    constructor Create(const Comparer: IEqualityComparer<T>);
    destructor Destroy; override;

    function Contains(const Value: T): Boolean; override;

    function Add(const Value: T): Boolean;
    function Remove(const Value: T): Boolean;
    function RemoveAll(const Predicate: TPredicate<T>): Integer;
    procedure Clear;

    procedure UnionWith(const Other: IReadOnlyCollection<T>);
    procedure IntersectWith(const Other: IReadOnlyCollection<T>);
    procedure ExceptWith(const Other: IReadOnlyCollection<T>);
    function IsSubsetOf(const Other: IReadOnlyCollection<T>): Boolean;
    function SetEquals(const Other: IReadOnlyCollection<T>): Boolean;

    function AsReadOnly: IReadOnlyCollection<T>;
  end;

implementation

uses
  Collections4D.DefaultEqualityComparer,
  Collections4D.IdentityComparer,
  Collections4D.ReadOnly;

{ TInterfacedSet<T> }

constructor TInterfacedSet<T>.Create(const Comparer: IEqualityComparer<T>);
begin
  inherited Create;
  FComparer := TDefaultEqualityComparer<T>.Resolve(Comparer);
  FItems    := TDictionary<T, T>.Create(FComparer);
end;

destructor TInterfacedSet<T>.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

function TInterfacedSet<T>.Contains(const Value: T): Boolean;
begin
  Lock;
  try
    Result := FItems.ContainsKey(Value);
  finally
    Unlock;
  end;
end;

function TInterfacedSet<T>.Add(const Value: T): Boolean;
begin
  Lock;
  try
    GuardRoom(1);
    Result := FItems.TryAdd(Value, Value);
  finally
    Unlock;
  end;
end;

function TInterfacedSet<T>.Remove(const Value: T): Boolean;
begin
  // Declared outside the lock, so the element is not released before the lock is left.
  var Removed: T;
  Lock;
  try
    Result := FItems.TryGetValue(Value, Removed);
    if Result then
    begin
      FItems.Remove(Value);
    end;
  finally
    Unlock;
  end;
end;

// The set may have changed since Unwanted was read; a value that was replaced by an equal one stays.
function TInterfacedSet<T>.RemoveAll(const Predicate: TPredicate<T>): Integer;
begin
  const Items = Query;
  const Unwanted = Items.Where(Predicate);
  const Identity: IEqualityComparer<T> = TIdentityComparer<T>.Create;

  Result := 0;
  // Declared outside the lock, so no element is released before the lock is left.
  var Stored: T;
  Lock;
  try
    for var Element in Unwanted do
    begin
      const IsUnchanged = FItems.TryGetValue(Element, Stored) and Identity.Equals(Stored, Element);
      if IsUnchanged then
      begin
        FItems.Remove(Element);
        Inc(Result);
      end;
    end;
  finally
    Unlock;
  end;
end;

procedure TInterfacedSet<T>.Clear;
begin
  // The local keeps the elements alive until the lock is left.
  const Discarded = ExtractAll;
end;

procedure TInterfacedSet<T>.UnionWith(const Other: IReadOnlyCollection<T>);
begin
  const Incoming = Other.ToArray;

  Lock;
  try
    for var Element in Incoming do
    begin
      GuardRoom(1);
      FItems.TryAdd(Element, Element);
    end;
  finally
    Unlock;
  end;
end;

procedure TInterfacedSet<T>.IntersectWith(const Other: IReadOnlyCollection<T>);
begin
  const Incoming = Other.ToArray;
  const Lookup = CreateLookup(Incoming);
  try
    // Keeps the removed elements alive until the lock is left.
    var Previous: TArray<T>;
    Lock;
    try
      Previous := Snapshot;
      for var Element in Previous do
      begin
        if not Lookup.ContainsKey(Element) then
        begin
          FItems.Remove(Element);
        end;
      end;
    finally
      Unlock;
    end;
  finally
    Lookup.Free;
  end;
end;

procedure TInterfacedSet<T>.ExceptWith(const Other: IReadOnlyCollection<T>);
begin
  const Incoming = Other.ToArray;

  // Keeps the removed elements alive until the lock is left.
  var Previous: TArray<T>;
  Lock;
  try
    Previous := Snapshot;
    for var Element in Incoming do
    begin
      FItems.Remove(Element);
    end;
  finally
    Unlock;
  end;
end;

function TInterfacedSet<T>.IsSubsetOf(const Other: IReadOnlyCollection<T>): Boolean;
begin
  const Incoming = Other.ToArray;
  const Lookup = CreateLookup(Incoming);
  try
    Lock;
    try
      Result := IsCoveredBy(Lookup);
    finally
      Unlock;
    end;
  finally
    Lookup.Free;
  end;
end;

function TInterfacedSet<T>.SetEquals(const Other: IReadOnlyCollection<T>): Boolean;
begin
  const Incoming = Other.ToArray;
  const Lookup = CreateLookup(Incoming);
  try
    Lock;
    try
      const HasSameCount = (Lookup.Count = FItems.Count);
      Result := HasSameCount and IsCoveredBy(Lookup);
    finally
      Unlock;
    end;
  finally
    Lookup.Free;
  end;
end;

function TInterfacedSet<T>.AsReadOnly: IReadOnlyCollection<T>;
begin
  Result := TReadOnlyCollection<T>.Create(Self);
end;

function TInterfacedSet<T>.Snapshot: TArray<T>;
begin
  Result := FItems.Values.ToArray;
end;

function TInterfacedSet<T>.DetachAll: TArray<T>;
begin
  Result := Snapshot;
  FItems.Clear;
end;

function TInterfacedSet<T>.ItemCount: Integer;
begin
  Result := Integer(FItems.Count);
end;

function TInterfacedSet<T>.EqualityComparer: IEqualityComparer<T>;
begin
  Result := FComparer;
end;

function TInterfacedSet<T>.CreateLookup(const Values: TArray<T>): TDictionary<T, Boolean>;
begin
  Result := TDictionary<T, Boolean>.Create(FComparer);
  try
    for var Element in Values do
    begin
      Result.AddOrSetValue(Element, True);
    end;
  except
    Result.Free;
    raise;
  end;
end;

function TInterfacedSet<T>.IsCoveredBy(const Lookup: TDictionary<T, Boolean>): Boolean;
begin
  for var Element in FItems.Keys do
  begin
    if not Lookup.ContainsKey(Element) then
      Exit(False);
  end;

  Result := True;
end;

end.
