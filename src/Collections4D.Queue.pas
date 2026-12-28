unit Collections4D.Queue;

interface

uses
  System.Generics.Collections,
  Collections4D.Interfaces,
  Collections4D.Collection.Base;

type
  TInterfacedQueue<T> = class(TBaseCollection<T>, IQueue<T>)
  private
    FItems: TQueue<T>;
    FOwnsObjects: Boolean;

    procedure ReleaseOwned(const Items: TArray<T>);

  protected
    function Snapshot: TArray<T>; override;
    function DetachAll: TArray<T>; override;
    function ItemCount: Integer; override;

  public
    // Only objects can be owned.
    constructor Create(const OwnsObjects: Boolean);
    destructor Destroy; override;
    procedure BeforeDestruction; override;

    procedure Enqueue(const Value: T);

    function Dequeue: T;
    function TryDequeue(out Value: T): Boolean;

    function Peek: T;
    function TryPeek(out Value: T): Boolean;

    procedure Clear;
  end;

implementation

uses
  Collections4D.Exceptions,
  Collections4D.OwnedValues;

{ TInterfacedQueue<T> }

constructor TInterfacedQueue<T>.Create(const OwnsObjects: Boolean);
begin
  inherited Create;
  FItems       := TQueue<T>.Create;
  FOwnsObjects := OwnsObjects;
end;

destructor TInterfacedQueue<T>.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

// Runs before any destructor, and not when the constructor failed.
procedure TInterfacedQueue<T>.BeforeDestruction;
begin
  inherited BeforeDestruction;
  Clear;
end;

procedure TInterfacedQueue<T>.Enqueue(const Value: T);
begin
  Lock;
  try
    GuardRoom(1);
    FItems.Enqueue(Value);
  finally
    Unlock;
  end;
end;

function TInterfacedQueue<T>.Dequeue: T;
begin
  if not TryDequeue(Result) then
    raise EEmptyCollection.Create(EmptyCollectionMessage);
end;

function TInterfacedQueue<T>.TryDequeue(out Value: T): Boolean;
begin
  Lock;
  try
    Result := (FItems.Count > 0);
    if Result then
    begin
      Value := FItems.Dequeue;
    end
    else
    begin
      Value := Default(T);
    end;
  finally
    Unlock;
  end;
end;

function TInterfacedQueue<T>.Peek: T;
begin
  if not TryPeek(Result) then
    raise EEmptyCollection.Create(EmptyCollectionMessage);
end;

function TInterfacedQueue<T>.TryPeek(out Value: T): Boolean;
begin
  Lock;
  try
    Result := (FItems.Count > 0);
    if Result then
    begin
      Value := FItems.Peek;
    end
    else
    begin
      Value := Default(T);
    end;
  finally
    Unlock;
  end;
end;

procedure TInterfacedQueue<T>.Clear;
begin
  const Discarded = TakeAll;
  ReleaseOwned(Discarded);
end;

procedure TInterfacedQueue<T>.ReleaseOwned(const Items: TArray<T>);
begin
  if FOwnsObjects then
  begin
    TOwnedValues<T>.FreeInstances(Items);
  end;
end;

function TInterfacedQueue<T>.Snapshot: TArray<T>;
begin
  Result := FItems.ToArray;
end;

function TInterfacedQueue<T>.DetachAll: TArray<T>;
begin
  Result := Snapshot;
  FItems.Clear;
end;

function TInterfacedQueue<T>.ItemCount: Integer;
begin
  Result := FItems.Count;
end;

end.
