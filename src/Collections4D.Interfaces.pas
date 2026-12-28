unit Collections4D.Interfaces;

interface

uses
  System.SysUtils,
  System.Generics.Defaults,
  System.Generics.Collections,
  Collections4D.Query,
  Collections4D.Enumerator;

type
  IReadOnlyCollection<T>    = interface;
  IReadOnlyList<T>          = interface;
  IList<T>                  = interface;
  ISortedList<T>            = interface;
  IReadOnlyDictionary<K, V> = interface;
  IDictionary<K, V>         = interface;
  IMultiMap<K, V>           = interface;
  ISet<T>                   = interface;
  IQueue<T>                 = interface;
  IStack<T>                 = interface;

  // Reading a collection; iterating and querying work on a snapshot taken at that moment.
  // The collection interfaces have no GUID: all instantiations of a generic interface would share it.
  IReadOnlyCollection<T> = interface
    function GetCount: Integer;
    function GetIsEmpty: Boolean;

    function Contains(const Value: T): Boolean;
    function ToArray: TArray<T>;
    function Query: TQuery<T>;
    function GetEnumerator: TSnapshotEnumerator<T>;

    property Count: Integer read GetCount;
    property IsEmpty: Boolean read GetIsEmpty;
  end;

  // Reading a collection with positions, starting at 0.
  IReadOnlyList<T> = interface(IReadOnlyCollection<T>)
    function GetItem(const Index: Integer): T;

    // -1 when the value is absent.
    function IndexOf(const Value: T): Integer;

    property Items[const Index: Integer]: T read GetItem; default;
  end;

  IList<T> = interface(IReadOnlyList<T>)
    procedure SetItem(const Index: Integer; const Value: T);

    // Returns the position of the added item.
    function Add(const Value: T): Integer;
    procedure AddRange(const Values: TArray<T>);
    procedure Insert(const Index: Integer; const Value: T);

    function Remove(const Value: T): Boolean;
    procedure Delete(const Index: Integer);
    // Returns the number of removed items. Predicate runs outside the lock; items added meanwhile stay.
    function RemoveAll(const Predicate: TPredicate<T>): Integer;
    // Removes the item and hands it to the caller without freeing it. An owning list first waits until
    // no function of RemoveAll in another thread uses the item; ExtractAll does the same.
    function Extract(const Value: T): T;
    // Empties the list in one step and hands the items to the caller without freeing them.
    function ExtractAll: TArray<T>;
    procedure Clear;

    // Items with the same sort order keep their order.
    procedure Sort; overload;
    // A nil comparer means the default order.
    procedure Sort(const Comparer: IComparer<T>); overload;

    // A view that follows the list and cannot change it.
    function AsReadOnly: IReadOnlyList<T>;

    property Items[const Index: Integer]: T read GetItem write SetItem; default;
  end;

  // Keeps its items in sort order; items with the same sort order keep the order in which they were added.
  // Do not change the sort order of an item while it is in the list: searching relies on it.
  ISortedList<T> = interface(IReadOnlyList<T>)
    // Returns the position of the added item.
    function Add(const Value: T): Integer;
    procedure AddRange(const Values: TArray<T>);

    function Remove(const Value: T): Boolean;
    procedure Delete(const Index: Integer);
    // Returns the number of removed items. Predicate runs outside the lock; items added meanwhile stay.
    function RemoveAll(const Predicate: TPredicate<T>): Integer;
    // Removes the item and hands it to the caller without freeing it. An owning list first waits until
    // no function of RemoveAll in another thread uses the item; ExtractAll does the same.
    function Extract(const Value: T): T;
    // Empties the list in one step and hands the items to the caller without freeing them.
    function ExtractAll: TArray<T>;
    procedure Clear;

    // A view that follows the list and cannot change it.
    function AsReadOnly: IReadOnlyList<T>;
  end;

  // Reading a collection of values by key.
  IReadOnlyDictionary<K, V> = interface(IReadOnlyCollection<TPair<K, V>>)
    // Raises EKeyNotFound.
    function GetItem(const Key: K): V;

    function TryGetValue(const Key: K; out Value: V): Boolean;
    function ContainsKey(const Key: K): Boolean;
    function Keys: TArray<K>;
    function Values: TArray<V>;

    property Items[const Key: K]: V read GetItem; default;
  end;

  // A dictionary that owns its values frees one when it leaves, except through TryExtract.
  IDictionary<K, V> = interface(IReadOnlyDictionary<K, V>)
    // Adds the key or replaces its value.
    procedure SetItem(const Key: K; const Value: V);

    // Raises EDuplicateKey. Add and TryAdd leave a refused value with the caller.
    procedure Add(const Key: K; const Value: V);
    function TryAdd(const Key: K; const Value: V): Boolean;
    procedure AddOrSet(const Key: K; const Value: V);
    // Factory runs outside the lock. When another value was stored meanwhile, that value is returned
    // and an owning dictionary frees the new one.
    function GetOrAdd(const Key: K; const Factory: TFunc<K, V>): V;
    // Adds NewValue, or replaces the present value by the result of Update, and returns what was stored.
    // Update runs outside the lock, and again when another thread changed the value meanwhile; it must not change its argument.
    // An owning dictionary takes over NewValue and frees it when it is not stored. It keeps the argument of Update alive
    // while Update runs, also when another thread removes or replaces that value.
    // Raises EUpdateConflict when the value keeps changing, for example because Update itself writes to the key.
    function AddOrUpdate(const Key: K; const NewValue: V; const Update: TFunc<V, V>): V;

    function Remove(const Key: K): Boolean;
    // Returns the number of removed pairs. Predicate runs outside the lock; pairs added or replaced meanwhile stay.
    function RemoveAll(const Predicate: TPredicate<TPair<K, V>>): Integer;
    // Removes the key and hands its value to the caller without freeing it. An owning dictionary first waits until
    // no function of AddOrUpdate or RemoveAll in another thread uses the value; ExtractAll does the same.
    function TryExtract(const Key: K; out Value: V): Boolean;
    // Empties the dictionary in one step and hands the pairs to the caller without freeing the values.
    function ExtractAll: TArray<TPair<K, V>>;
    procedure Clear;

    // A view that follows the dictionary and cannot change it.
    function AsReadOnly: IReadOnlyDictionary<K, V>;

    property Items[const Key: K]: V read GetItem write SetItem; default;
  end;

  // Several values per key, in the order in which they were added; duplicates are allowed.
  // Count counts the pairs, and a key without values is gone. The order of the keys is not defined.
  // A map that owns its values frees one when it leaves.
  IMultiMap<K, V> = interface(IReadOnlyCollection<TPair<K, V>>)
    function GetItems(const Key: K): TArray<V>;

    procedure Add(const Key: K; const Value: V);
    // Removes the first value of the key that equals Value.
    function Remove(const Key: K; const Value: V): Boolean;
    function RemoveKey(const Key: K): Boolean;
    // These three hand out values without freeing them. Extract raises EKeyNotFound when the pair is absent;
    // ExtractKey returns an empty array for an unknown key; ExtractAll empties the map in one step.
    function Extract(const Key: K; const Value: V): V;
    function ExtractKey(const Key: K): TArray<V>;
    function ExtractAll: TArray<TPair<K, V>>;

    function ContainsKey(const Key: K): Boolean;
    function Keys: TArray<K>;
    procedure Clear;

    // A copy of the values of the key; empty for an unknown key.
    property Items[const Key: K]: TArray<V> read GetItems; default;
  end;

  // Every value occurs once, as decided by the comparer of the set; the order is not defined.
  // The set operations compare with that comparer, also when Other has another one.
  ISet<T> = interface(IReadOnlyCollection<T>)
    // False when the value was present already; the stored value stays.
    function Add(const Value: T): Boolean;
    function Remove(const Value: T): Boolean;
    // Returns the number of removed values. Predicate runs outside the lock; values added meanwhile stay.
    function RemoveAll(const Predicate: TPredicate<T>): Integer;
    // Empties the set in one step.
    function ExtractAll: TArray<T>;
    procedure Clear;

    procedure UnionWith(const Other: IReadOnlyCollection<T>);
    procedure IntersectWith(const Other: IReadOnlyCollection<T>);
    procedure ExceptWith(const Other: IReadOnlyCollection<T>);
    function IsSubsetOf(const Other: IReadOnlyCollection<T>): Boolean;
    function SetEquals(const Other: IReadOnlyCollection<T>): Boolean;

    // A view that follows the set and cannot change it.
    function AsReadOnly: IReadOnlyCollection<T>;
  end;

  // First in, first out. Reading starts at the item that leaves first.
  // An owning queue frees the items that Clear removes or that are left at the end; an item that you take is yours.
  IQueue<T> = interface(IReadOnlyCollection<T>)
    procedure Enqueue(const Value: T);

    function Dequeue: T;
    function TryDequeue(out Value: T): Boolean;

    function Peek: T;
    function TryPeek(out Value: T): Boolean;

    // Takes all items in one step, in reading order.
    function ExtractAll: TArray<T>;
    procedure Clear;
  end;

  // Last in, first out. Reading starts at the top.
  // An owning stack frees the items that Clear removes or that are left at the end; an item that you take is yours.
  IStack<T> = interface(IReadOnlyCollection<T>)
    procedure Push(const Value: T);

    function Pop: T;
    function TryPop(out Value: T): Boolean;

    function Peek: T;
    function TryPeek(out Value: T): Boolean;

    // Takes all items in one step, in reading order.
    function ExtractAll: TArray<T>;
    procedure Clear;
  end;

implementation

end.
