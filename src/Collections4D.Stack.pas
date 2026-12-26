unit Collections4D.Stack;

interface

uses
  System.Generics.Collections,
  Collections4D.Interfaces,
  Collections4D.Collection.Base;

type
  TInterfacedStack<T> = class(TBaseCollection<T>, IStack<T>)
  private
    FItems: TStack<T>;

  protected
    function Snapshot: TArray<T>; override;
    function ItemCount: Integer; override;

  public
    constructor Create;
    destructor Destroy; override;

    procedure Push(const Value: T);

    function Pop: T;
    function TryPop(out Value: T): Boolean;

    function Peek: T;
    function TryPeek(out Value: T): Boolean;

    procedure Clear;
  end;

implementation

uses
  Collections4D.Exceptions;

{ TInterfacedStack<T> }

constructor TInterfacedStack<T>.Create;
begin
  inherited Create;
  FItems := TStack<T>.Create;
end;

destructor TInterfacedStack<T>.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TInterfacedStack<T>.Push(const Value: T);
begin
  Lock;
  try
    FItems.Push(Value);
  finally
    Unlock;
  end;
end;

function TInterfacedStack<T>.Pop: T;
begin
  if not TryPop(Result) then
    raise EEmptyCollection.Create(EmptyCollectionMessage);
end;

function TInterfacedStack<T>.TryPop(out Value: T): Boolean;
begin
  Lock;
  try
    Result := (FItems.Count > 0);
    if Result then
    begin
      Value := FItems.Pop;
    end
    else
    begin
      Value := Default(T);
    end;
  finally
    Unlock;
  end;
end;

function TInterfacedStack<T>.Peek: T;
begin
  if not TryPeek(Result) then
    raise EEmptyCollection.Create(EmptyCollectionMessage);
end;

function TInterfacedStack<T>.TryPeek(out Value: T): Boolean;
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
procedure TInterfacedStack<T>.Clear;
begin
  const Replacement = TStack<T>.Create;

  var Discarded: TStack<T>;
  Lock;
  try
    Discarded := FItems;
    FItems    := Replacement;
  finally
    Unlock;
  end;

  Discarded.Free;
end;

// The RTL stack enumerates from bottom to top.
function TInterfacedStack<T>.Snapshot: TArray<T>;
begin
  SetLength(Result, FItems.Count);

  var Index := High(Result);
  for var Element in FItems do
  begin
    Result[Index] := Element;
    Dec(Index);
  end;
end;

function TInterfacedStack<T>.ItemCount: Integer;
begin
  Result := FItems.Count;
end;

end.
