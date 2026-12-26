# Security policy

## Reporting a vulnerability

Please report a security problem privately, not in a public issue:

- on GitHub: **Security → Report a vulnerability** on <https://github.com/GDKsoftware/Collections4D>, or
- through [gdksoftware.com/contact-us](https://gdksoftware.com/contact-us), with `Collections4D` in your message.

Tell us which collection or function you used, the Delphi version and the platform. A small program that shows the problem helps the most. Please give us a reasonable time to release a fix before you publish anything.

## What counts as a vulnerability

- Memory problems in the library itself, such as reading an object that the library has already freed, when you follow the [rules for threads](docs/ThreadSafety.md).
- A collection that gets damaged when several threads use it.
- A container that gives a scoped object to another scope, for example data of one web request to another request.
- Input that makes a collection use far more time or memory than you can expect from its size.

## What does not count

- Problems with the objects in a collection. The collection protects itself, not its items.
- The limits that are described in [Thread safety and limits](docs/ThreadSafety.md).

## Supported versions

Fixes go into the next release. Older versions do not get separate fixes.
