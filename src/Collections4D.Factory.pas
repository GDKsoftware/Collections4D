unit Collections4D.Factory;

interface

uses
  System.Generics.Defaults,
  Collections4D.Interfaces,
  Collections4D.List,
  Collections4D.Queue,
  Collections4D.Stack;

type
  // Creates the collections; every collection is safe to share between threads.
  TCollections = record
  public
    // A nil comparer means TEqualityComparer<T>.Default.
    class function NewList<T>(const Comparer: IEqualityComparer<T> = nil): IList<T>; static;
    class function NewObjectList<T: class>(const OwnsObjects: Boolean = True): IList<T>; static;

    class function NewQueue<T>: IQueue<T>; static;
    class function NewStack<T>: IStack<T>; static;
  end;

implementation

{ TCollections }

class function TCollections.NewList<T>(const Comparer: IEqualityComparer<T>): IList<T>;
begin
  Result := TGuardedList<T>.Create(False, Comparer);
end;

class function TCollections.NewObjectList<T>(const OwnsObjects: Boolean): IList<T>;
begin
  Result := TGuardedList<T>.Create(OwnsObjects, nil);
end;

class function TCollections.NewQueue<T>: IQueue<T>;
begin
  Result := TGuardedQueue<T>.Create;
end;

class function TCollections.NewStack<T>: IStack<T>;
begin
  Result := TGuardedStack<T>.Create;
end;

end.
