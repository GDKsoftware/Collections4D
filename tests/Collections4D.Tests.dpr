program Collections4D.Tests;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  Collections4D.Tests.MemoryCheck in 'Collections4D.Tests.MemoryCheck.pas',
  Collections4D.Tests.Runner in 'Collections4D.Tests.Runner.pas',
  Collections4D.Exceptions in '..\src\Collections4D.Exceptions.pas',
  Collections4D.Enumerator in '..\src\Collections4D.Enumerator.pas',
  Collections4D.Interfaces in '..\src\Collections4D.Interfaces.pas',
  Collections4D.Query in '..\src\Collections4D.Query.pas',
  Collections4D.Query.Factory in '..\src\Collections4D.Query.Factory.pas',
  Collections4D.Collection.Base in '..\src\Collections4D.Collection.Base.pas',
  Collections4D.Queue in '..\src\Collections4D.Queue.pas',
  Collections4D.Stack in '..\src\Collections4D.Stack.pas',
  Collections4D.List in '..\src\Collections4D.List.pas',
  Collections4D.ReadOnly in '..\src\Collections4D.ReadOnly.pas',
  Collections4D.IdentityComparer in '..\src\Collections4D.IdentityComparer.pas',
  Collections4D.PairComparer in '..\src\Collections4D.PairComparer.pas',
  Collections4D.PinnedValues in '..\src\Collections4D.PinnedValues.pas',
  Collections4D.Dictionary in '..\src\Collections4D.Dictionary.pas',
  Collections4D.SortedDictionary in '..\src\Collections4D.SortedDictionary.pas',
  Collections4D.Factory in '..\src\Collections4D.Factory.pas',
  Collections4D.TestThreads in 'Collections4D.TestThreads.pas',
  Collections4D.Collection.Base.Tests in 'Collections4D.Collection.Base.Tests.pas',
  Collections4D.Queue.Tests in 'Collections4D.Queue.Tests.pas',
  Collections4D.Stack.Tests in 'Collections4D.Stack.Tests.pas',
  Collections4D.Query.Tests in 'Collections4D.Query.Tests.pas',
  Collections4D.TestObjects in 'Collections4D.TestObjects.pas',
  Collections4D.List.Tests in 'Collections4D.List.Tests.pas',
  Collections4D.SortedList in '..\src\Collections4D.SortedList.pas',
  Collections4D.SortedList.Tests in 'Collections4D.SortedList.Tests.pas',
  Collections4D.IdentityComparer.Tests in 'Collections4D.IdentityComparer.Tests.pas',
  Collections4D.PairComparer.Tests in 'Collections4D.PairComparer.Tests.pas',
  Collections4D.Dictionary.Tests in 'Collections4D.Dictionary.Tests.pas',
  Collections4D.SortedDictionary.Tests in 'Collections4D.SortedDictionary.Tests.pas',
  Collections4D.UniqueSet in '..\src\Collections4D.UniqueSet.pas',
  Collections4D.MultiMap in '..\src\Collections4D.MultiMap.pas',
  Collections4D.UniqueSet.Tests in 'Collections4D.UniqueSet.Tests.pas',
  Collections4D.MultiMap.Tests in 'Collections4D.MultiMap.Tests.pas',
  Collections4D.Container.Exceptions in '..\src\Collections4D.Container.Exceptions.pas',
  Collections4D.Container.Interfaces in '..\src\Collections4D.Container.Interfaces.pas',
  Collections4D.Container.Identity in '..\src\Collections4D.Container.Identity.pas',
  Collections4D.Container.Registration in '..\src\Collections4D.Container.Registration.pas',
  Collections4D.Container.Validation in '..\src\Collections4D.Container.Validation.pas',
  Collections4D.Container.Resolution in '..\src\Collections4D.Container.Resolution.pas',
  Collections4D.Container in '..\src\Collections4D.Container.pas',
  Collections4D.Container.TestTypes in 'Collections4D.Container.TestTypes.pas',
  Collections4D.Container.Registration.Tests in 'Collections4D.Container.Registration.Tests.pas',
  Collections4D.Container.Validation.Tests in 'Collections4D.Container.Validation.Tests.pas',
  Collections4D.Container.Resolution.Tests in 'Collections4D.Container.Resolution.Tests.pas',
  Collections4D.Container.Scope.Tests in 'Collections4D.Container.Scope.Tests.pas';

begin
  TMemoryCheck.Install;

  ExitCode := TTestRunner.Run;
end.
