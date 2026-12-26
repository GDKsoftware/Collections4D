# Thread safety and limits

## Thread safety

Every collection, the container and a scope can be shared between threads. The limits:

- Every `for..in` loop, `Query`, `ToArray`, `Keys` and `Values` copies the items. The collection may change while you use the copy.
- A copy of an owning collection refers to the same objects. An object that leaves the collection is freed, also while a loop or query still refers to it.
- Two calls are not one operation. For check-then-act use the combined methods, such as `TryAdd`, `AddOrSet`, `GetOrAdd`, `AddOrUpdate`, `TryGetValue`, `TryDequeue`, `TryPop`, `RemoveAll`, `ExtractAll` and the result of `ISet<T>.Add`.
- The collection protects itself, not its elements.
- Comparers run inside the lock of the collection and must not use other shared collections.
- A `GetOrAdd` factory runs outside the lock and can run more than once for one key. The first stored value wins.
- The function of `AddOrUpdate` runs outside the lock and can run more than once. A dictionary that owns its values keeps the object alive while the function uses it.
- The function of `RemoveAll` runs outside the lock, on the items of that moment. Items that are added meanwhile stay, and so does the value of a key that is replaced meanwhile.
- Constructors and factories of singleton and scoped services run under a lock. They must not wait for another thread that resolves.

## Limits

- A dictionary, set or multimap does not keep insertion order.
- Inserting into a sorted dictionary or sorted list takes linear time.
- Do not change the sort order of an item while it is in a sorted list.
- An object may be in only one owning collection, and only once.
- The pairs of a dictionary or multimap, also in a query, compare values with the default comparer. For records with strings that compares memory, so equal contents can count as different. The same applies to `Remove` on a multimap.
- `Union` and `Intersect` on a query of a sorted dictionary take quadratic time.
