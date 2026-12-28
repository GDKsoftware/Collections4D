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

    procedure Push(const Value: T);

    function Pop: T;
    function TryPop(out Value: T): Boolean;

    function Peek: T;
    function TryPeek(out Value: T): Boolean;

    procedure Clear;
  end;

implementation

uses
  Collections4D.Exceptions,
  Collections4D.OwnedValues;

{ TInterfacedStack<T> }

constructor TInterfacedStack<T>.Create(const OwnsObjects: Boolean);
begin
  inherited Create;
  FItems       := TStack<T>.Create;
  FOwnsObjects := OwnsObjects;
end;

destructor TInterfacedStack<T>.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

// Runs before any destructor, and not when the constructor failed.
procedure TInterfacedStack<T>.BeforeDestruction;
begin
  inherited BeforeDestruction;
  Clear;
end;

procedure TInterfacedStack<T>.Push(const Value: T);
begin
  Lock;
  try
    GuardRoom(1);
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

procedure TInterfacedStack<T>.Clear;
begin
  const Discarded = TakeAll;
  ReleaseOwned(Discarded);
end;

procedure TInterfacedStack<T>.ReleaseOwned(const Items: TArray<T>);
begin
  if FOwnsObjects then
  begin
    TOwnedValues<T>.FreeInstances(Items);
  end;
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

function TInterfacedStack<T>.DetachAll: TArray<T>;
begin
  Result := Snapshot;
  FItems.Clear;
end;

function TInterfacedStack<T>.ItemCount: Integer;
begin
  Result := FItems.Count;
end;

end.
