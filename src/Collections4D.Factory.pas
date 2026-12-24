unit Collections4D.Factory;

interface

uses
  System.Generics.Defaults,
  Collections4D.Interfaces;

type
  // Creates the collections; every collection is safe to share between threads.
  TCollections = record
  public
    // A nil comparer means TEqualityComparer<T>.Default.
    class function NewList<T>(const Comparer: IEqualityComparer<T> = nil): IList<T>; static;
    class function NewObjectList<T: class>(const OwnsObjects: Boolean = True): IList<T>; static;

    // A nil comparer means TComparer<T>.Default.
    class function NewSortedList<T>(const Comparer: IComparer<T> = nil): ISortedList<T>; static;
    class function NewSortedObjectList<T: class>(const Comparer: IComparer<T>; const OwnsObjects: Boolean = True): ISortedList<T>; static;

    // A nil comparer means TEqualityComparer<K>.Default. The object variant owns the values.
    class function NewDictionary<K, V>(const Comparer: IEqualityComparer<K> = nil): IDictionary<K, V>; static;
    class function NewObjectDictionary<K; V: class>(const Comparer: IEqualityComparer<K> = nil): IDictionary<K, V>; static;

    // Ordered by key; a nil comparer means TComparer<K>.Default. The object variant owns the values.
    class function NewSortedDictionary<K, V>(const Comparer: IComparer<K> = nil): IDictionary<K, V>; static;
    class function NewSortedObjectDictionary<K; V: class>(const Comparer: IComparer<K> = nil): IDictionary<K, V>; static;

    // A nil comparer means TEqualityComparer<T>.Default.
    class function NewSet<T>(const Comparer: IEqualityComparer<T> = nil): ISet<T>; static;

    // A nil comparer means TEqualityComparer<K>.Default. The object variant owns the values.
    class function NewMultiMap<K, V>(const Comparer: IEqualityComparer<K> = nil): IMultiMap<K, V>; static;
    class function NewObjectMultiMap<K; V: class>(const Comparer: IEqualityComparer<K> = nil): IMultiMap<K, V>; static;

    class function NewQueue<T>: IQueue<T>; static;
    class function NewStack<T>: IStack<T>; static;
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

class function TCollections.NewList<T>(const Comparer: IEqualityComparer<T>): IList<T>;
begin
  Result := TGuardedList<T>.Create(False, Comparer);
end;

class function TCollections.NewObjectList<T>(const OwnsObjects: Boolean): IList<T>;
begin
  Result := TGuardedList<T>.Create(OwnsObjects, nil);
end;

class function TCollections.NewSortedList<T>(const Comparer: IComparer<T>): ISortedList<T>;
begin
  Result := TGuardedSortedList<T>.Create(False, Comparer);
end;

class function TCollections.NewSortedObjectList<T>(const Comparer: IComparer<T>; const OwnsObjects: Boolean): ISortedList<T>;
begin
  Result := TGuardedSortedList<T>.Create(OwnsObjects, Comparer);
end;

class function TCollections.NewDictionary<K, V>(const Comparer: IEqualityComparer<K>): IDictionary<K, V>;
begin
  Result := TGuardedDictionary<K, V>.Create(False, Comparer);
end;

class function TCollections.NewObjectDictionary<K, V>(const Comparer: IEqualityComparer<K>): IDictionary<K, V>;
begin
  Result := TGuardedDictionary<K, V>.Create(True, Comparer);
end;

class function TCollections.NewSortedDictionary<K, V>(const Comparer: IComparer<K>): IDictionary<K, V>;
begin
  Result := TGuardedSortedDictionary<K, V>.Create(False, Comparer);
end;

class function TCollections.NewSortedObjectDictionary<K, V>(const Comparer: IComparer<K>): IDictionary<K, V>;
begin
  Result := TGuardedSortedDictionary<K, V>.Create(True, Comparer);
end;

class function TCollections.NewSet<T>(const Comparer: IEqualityComparer<T>): ISet<T>;
begin
  Result := TGuardedSet<T>.Create(Comparer);
end;

class function TCollections.NewMultiMap<K, V>(const Comparer: IEqualityComparer<K>): IMultiMap<K, V>;
begin
  Result := TGuardedMultiMap<K, V>.Create(False, Comparer);
end;

class function TCollections.NewObjectMultiMap<K, V>(const Comparer: IEqualityComparer<K>): IMultiMap<K, V>;
begin
  Result := TGuardedMultiMap<K, V>.Create(True, Comparer);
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
