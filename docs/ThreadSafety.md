# Thread safety and limits

## Thread safety

Every collection, the container and a scope can be shared between threads. The limits:

- Every `for..in` loop, `Query`, `ToArray`, `Keys` and `Values` copies the items. The collection may change while you use the copy.
- A copy of an owning collection refers to the same objects. An object that leaves the collection is freed, also while a loop or query still refers to it.
- The same applies to an object that you read from an owning collection, for example with `Items`, `TryGetValue`, `GetOrAdd`, `AddOrUpdate`, `Peek` or `First`. Another thread can remove it, and so free it, while you use it. Do threads read and remove at the same time? Then store interfaces instead of objects: an interface stays alive as long as someone uses it.
- A [`TCollectionView<T>`](TCollectionView.md) follows the same rules: a loop in a template works on a copy that refers to the same objects.
- Two calls are not one operation. For check-then-act use the combined methods, such as `TryAdd`, `AddOrSet`, `GetOrAdd`, `AddOrUpdate`, `TryGetValue`, `TryDequeue`, `TryPop`, `RemoveAll`, `ExtractAll` and the result of `ISet<T>.Add`.
- The collection protects itself, not its elements.
- Comparers run inside the lock of the collection, and so do `Equals`, `GetHashCode` and the operators of your own types. They must not use any shared collection, including this one, and must not wait for another thread.
- A `GetOrAdd` factory runs outside the lock and can run more than once for one key. The first stored value wins.
- The function of `AddOrUpdate` runs outside the lock and can run more than once. Keep it short, and do not let it write to its own key. After 1000 attempts in which the value changed each time, `AddOrUpdate` raises `EUpdateConflict`.
- The function of `RemoveAll` runs outside the lock, on the items of that moment. Items that are added meanwhile stay, and so does the value of a key that is replaced meanwhile.
- An owning collection keeps an object alive while a function of `AddOrUpdate` or `RemoveAll` uses it.
- `Extract`, `TryExtract` and `ExtractAll` of an owning list or dictionary wait until no such function in another thread uses the object. So do not extract from a collection inside a function that the same collection calls: two threads that do this can wait for each other forever.
- Constructors and factories of singleton and scoped services run under a lock, one at a time for each container or scope. They must not wait for another thread that resolves. Services that exist already stay available meanwhile.

## Limits

- A dictionary, set or multimap does not keep insertion order.
- Inserting into a sorted dictionary or sorted list takes linear time.
- Do not change the sort order of an item while it is in a sorted list, or of a key while it is in a sorted dictionary. A comparer must always give the same answer for the same two values.
- A collection or query holds at most 2147483647 items. Adding more raises `ETooManyItems`.
- Without your own comparer, `NaN` equals itself and comes before every other number.
- An object may be in only one owning collection, and only once.
- The pairs of a dictionary or multimap, also in a query, compare values with the default comparer. For records with strings that compares memory, so equal contents can count as different. The same applies to `Remove` on a multimap.
- `Union` and `Intersect` on a query of a sorted dictionary take quadratic time.

## Data from outside

Without your own comparer, the collections use hashes that are different in each run of the program. Someone who chooses the keys, for example in a web request, cannot make them all land in the same place and so make a dictionary slow. This does not hold in these cases:

- A comparer that you pass is used as it is, with its own hash. `TIStringComparer.Ordinal` is an example. The same applies to objects and records with their own `GetHashCode`. Limit the number of keys that you accept from outside.
- A sorted dictionary or sorted list does not use hashes, but inserting takes linear time.

The collections have no maximum size of their own. Limit what you store for one user or request.
