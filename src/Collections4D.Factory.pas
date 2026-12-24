unit Collections4D.Factory;

interface

uses
  Collections4D.Interfaces,
  Collections4D.Queue,
  Collections4D.Stack;

type
  // Creates the collections; every collection is safe to share between threads.
  TCollections = record
  public
    class function NewQueue<T>: IQueue<T>; static;
    class function NewStack<T>: IStack<T>; static;
  end;

implementation

{ TCollections }

class function TCollections.NewQueue<T>: IQueue<T>;
begin
  Result := TGuardedQueue<T>.Create;
end;

class function TCollections.NewStack<T>: IStack<T>;
begin
  Result := TGuardedStack<T>.Create;
end;

end.
