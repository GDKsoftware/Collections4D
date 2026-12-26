# Contributing to Collections4D

Thanks for looking at the code. This page tells you what you need to build it, how to run the tests and how to get a change merged.

## What you need

- Delphi 13 (37.0) with DUnitX, which comes with Delphi.
- For Linux64: the Linux SDK in Delphi and Ubuntu in WSL to run the tests.

## Building and testing

Run this from the root of the repository:

```powershell
.\build.ps1 -Platform Win32
```

It builds the tests and runs them. Without `-Platform` it does this for Win32, Win64 and Linux64. Add `-Config Release` to test the release build. A hint, a warning, a failed test or a memory leak makes the build fail.

`packages\CompileD13.bat` builds the package; see [Compiling the units](docs/Compiling.md).

## Tests

- Every change needs tests. A bug fix starts with a test that fails before the fix.
- The tests of `src\Collections4D.List.pas` are in `tests\Collections4D.List.Tests.pas`, and so on.
- Name a test `Subject_Scenario_Expectation`, for example `Link_NilFactory_RaisesRegistration`.
- Give every fixture a `[Category]` with the name of the unit that it tests.

## Design rules

- The library uses only the RTL. Please open an issue before you add a dependency.
- Users work with interfaces and records. The classes behind them are details that may change.
- Every collection, the container and a scope must stay safe to share between threads. Do not call code of the user inside a lock; comparers and the constructors and factories of the container are the only exceptions.
- An interface unit has only declarations and no implementation.

## Code style

Follow the code that is already there:

- Clear names without abbreviations, and `const` for parameters.
- Overloads instead of optional parameters of a class, interface or record type.
- The `uses` clause of the interface section has only what the declarations need.
- A unit with several interfaces starts with a list of them, the most important one first.
- A comment explains why, not what.

## Pull requests

- One subject in each pull request.
- Tests included, and green on all three platforms. Tell us when you could not test a platform.
- Update the pages in `docs` when you change something that users see.

Did you find a security problem? Please read [SECURITY.md](SECURITY.md) and report it privately.
