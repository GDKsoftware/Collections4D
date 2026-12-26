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

  protected
    function Snapshot: TArray<T>; override;
    function ItemCount: Integer; override;

  public
    constructor Create;
    destructor Destroy; override;

    procedure Enqueue(const Value: T);

    function Dequeue: T;
    function TryDequeue(out Value: T): Boolean;

    function Peek: T;
    function TryPeek(out Value: T): Boolean;

    procedure Clear;
  end;

implementation

uses
  Collections4D.Exceptions;

{ TInterfacedQueue<T> }

constructor TInterfacedQueue<T>.Create;
begin
  inherited Create;
  FItems := TQueue<T>.Create;
end;

destructor TInterfacedQueue<T>.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TInterfacedQueue<T>.Enqueue(const Value: T);
begin
  Lock;
  try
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

// The items are released outside the lock: releasing an interface can run code of the caller.
procedure TInterfacedQueue<T>.Clear;
begin
  const Replacement = TQueue<T>.Create;

  var Discarded: TQueue<T>;
  Lock;
  try
    Discarded := FItems;
    FItems    := Replacement;
  finally
    Unlock;
  end;

  Discarded.Free;
end;

function TInterfacedQueue<T>.Snapshot: TArray<T>;
begin
  Result := FItems.ToArray;
end;

function TInterfacedQueue<T>.ItemCount: Integer;
begin
  Result := FItems.Count;
end;

end.
