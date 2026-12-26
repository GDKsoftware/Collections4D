unit Collections4D.Factory;

interface

uses
  System.Generics.Defaults,
  Collections4D.Interfaces;

type
  // Creates the collections; every collection is safe to share between threads.
  TCollections = record
  public
    class function NewList<T>: IList<T>; overload; static;
    // A nil comparer means TEqualityComparer<T>.Default.
    class function NewList<T>(const Comparer: IEqualityComparer<T>): IList<T>; overload; static;
    class function NewObjectList<T: class>(const OwnsObjects: Boolean = True): IList<T>; static;

    class function NewSortedList<T>: ISortedList<T>; overload; static;
    // A nil comparer means TComparer<T>.Default.
    class function NewSortedList<T>(const Comparer: IComparer<T>): ISortedList<T>; overload; static;
    class function NewSortedObjectList<T: class>(const Comparer: IComparer<T>; const OwnsObjects: Boolean = True): ISortedList<T>; static;

    // The object variant owns the values.
    class function NewDictionary<K, V>: IDictionary<K, V>; overload; static;
    // A nil comparer means TEqualityComparer<K>.Default.
    class function NewDictionary<K, V>(const Comparer: IEqualityComparer<K>): IDictionary<K, V>; overload; static;

    class function NewObjectDictionary<K; V: class>: IDictionary<K, V>; overload; static;
    // A nil comparer means TEqualityComparer<K>.Default.
    class function NewObjectDictionary<K; V: class>(const Comparer: IEqualityComparer<K>): IDictionary<K, V>; overload; static;

    // Ordered by key. The object variant owns the values.
    class function NewSortedDictionary<K, V>: IDictionary<K, V>; overload; static;
    // A nil comparer means TComparer<K>.Default.
    class function NewSortedDictionary<K, V>(const Comparer: IComparer<K>): IDictionary<K, V>; overload; static;

    class function NewSortedObjectDictionary<K; V: class>: IDictionary<K, V>; overload; static;
    // A nil comparer means TComparer<K>.Default.
    class function NewSortedObjectDictionary<K; V: class>(const Comparer: IComparer<K>): IDictionary<K, V>; overload; static;

    class function NewSet<T>: ISet<T>; overload; static;
    // A nil comparer means TEqualityComparer<T>.Default.
    class function NewSet<T>(const Comparer: IEqualityComparer<T>): ISet<T>; overload; static;

    // The object variant owns the values.
    class function NewMultiMap<K, V>: IMultiMap<K, V>; overload; static;
    // A nil comparer means TEqualityComparer<K>.Default.
    class function NewMultiMap<K, V>(const Comparer: IEqualityComparer<K>): IMultiMap<K, V>; overload; static;

    class function NewObjectMultiMap<K; V: class>: IMultiMap<K, V>; overload; static;
    // A nil comparer means TEqualityComparer<K>.Default.
    class function NewObjectMultiMap<K; V: class>(const Comparer: IEqualityComparer<K>): IMultiMap<K, V>; overload; static;

    // The object variants own the items that are still inside; an item that you take is yours.
    class function NewQueue<T>: IQueue<T>; static;
    class function NewObjectQueue<T: class>: IQueue<T>; static;

    class function NewStack<T>: IStack<T>; static;
    class function NewObjectStack<T: class>: IStack<T>; static;
  end;

implementation

uses
  Collections4D.List,
  Collections4D.SortedList,
  Collections4D.Dictionary,
  Collections4D.SortedDictionary,
  Collections4D.Queue,
  Collections4D.Stack,
  Collections4D.UniqueSet,
  Collections4D.MultiMap;

{ TCollections }

class function TCollections.NewList<T>: IList<T>;
begin
  Result := NewList<T>(TEqualityComparer<T>.Default);
end;

class function TCollections.NewList<T>(const Comparer: IEqualityComparer<T>): IList<T>;
begin
  Result := TInterfacedList<T>.Create(False, Comparer);
end;

class function TCollections.NewObjectList<T>(const OwnsObjects: Boolean): IList<T>;
begin
  Result := TInterfacedList<T>.Create(OwnsObjects);
end;

class function TCollections.NewSortedList<T>: ISortedList<T>;
begin
  Result := NewSortedList<T>(TComparer<T>.Default);
end;

class function TCollections.NewSortedList<T>(const Comparer: IComparer<T>): ISortedList<T>;
begin
  Result := TInterfacedSortedList<T>.Create(False, Comparer);
end;

class function TCollections.NewSortedObjectList<T>(const Comparer: IComparer<T>; const OwnsObjects: Boolean): ISortedList<T>;
begin
  Result := TInterfacedSortedList<T>.Create(OwnsObjects, Comparer);
end;

class function TCollections.NewDictionary<K, V>: IDictionary<K, V>;
begin
  Result := NewDictionary<K, V>(TEqualityComparer<K>.Default);
end;

class function TCollections.NewDictionary<K, V>(const Comparer: IEqualityComparer<K>): IDictionary<K, V>;
begin
  Result := TInterfacedDictionary<K, V>.Create(False, Comparer);
end;

class function TCollections.NewObjectDictionary<K, V>: IDictionary<K, V>;
begin
  Result := NewObjectDictionary<K, V>(TEqualityComparer<K>.Default);
end;

class function TCollections.NewObjectDictionary<K, V>(const Comparer: IEqualityComparer<K>): IDictionary<K, V>;
begin
  Result := TInterfacedDictionary<K, V>.Create(True, Comparer);
end;

class function TCollections.NewSortedDictionary<K, V>: IDictionary<K, V>;
begin
  Result := NewSortedDictionary<K, V>(TComparer<K>.Default);
end;

class function TCollections.NewSortedDictionary<K, V>(const Comparer: IComparer<K>): IDictionary<K, V>;
begin
  Result := TInterfacedSortedDictionary<K, V>.Create(False, Comparer);
end;

class function TCollections.NewSortedObjectDictionary<K, V>: IDictionary<K, V>;
begin
  Result := NewSortedObjectDictionary<K, V>(TComparer<K>.Default);
end;

class function TCollections.NewSortedObjectDictionary<K, V>(const Comparer: IComparer<K>): IDictionary<K, V>;
begin
  Result := TInterfacedSortedDictionary<K, V>.Create(True, Comparer);
end;

class function TCollections.NewSet<T>: ISet<T>;
begin
  Result := NewSet<T>(TEqualityComparer<T>.Default);
end;

class function TCollections.NewSet<T>(const Comparer: IEqualityComparer<T>): ISet<T>;
begin
  Result := TInterfacedSet<T>.Create(Comparer);
end;

class function TCollections.NewMultiMap<K, V>: IMultiMap<K, V>;
begin
  Result := NewMultiMap<K, V>(TEqualityComparer<K>.Default);
end;

class function TCollections.NewMultiMap<K, V>(const Comparer: IEqualityComparer<K>): IMultiMap<K, V>;
begin
  Result := TInterfacedMultiMap<K, V>.Create(False, Comparer);
end;

class function TCollections.NewObjectMultiMap<K, V>: IMultiMap<K, V>;
begin
  Result := NewObjectMultiMap<K, V>(TEqualityComparer<K>.Default);
end;

class function TCollections.NewObjectMultiMap<K, V>(const Comparer: IEqualityComparer<K>): IMultiMap<K, V>;
begin
  Result := TInterfacedMultiMap<K, V>.Create(True, Comparer);
end;

class function TCollections.NewQueue<T>: IQueue<T>;
begin
  Result := TInterfacedQueue<T>.Create(False);
end;

class function TCollections.NewObjectQueue<T>: IQueue<T>;
begin
  Result := TInterfacedQueue<T>.Create(True);
end;

class function TCollections.NewStack<T>: IStack<T>;
begin
  Result := TInterfacedStack<T>.Create(False);
end;

class function TCollections.NewObjectStack<T>: IStack<T>;
begin
  Result := TInterfacedStack<T>.Create(True);
end;

end.
