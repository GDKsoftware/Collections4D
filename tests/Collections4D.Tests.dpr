program Collections4D.Tests;

{$APPTYPE CONSOLE}
{$STRONGLINKTYPES ON}

uses
  System.SysUtils,
  Collections4D.Tests.MemoryCheck in 'Collections4D.Tests.MemoryCheck.pas',
  Collections4D.Tests.Runner in 'Collections4D.Tests.Runner.pas',
  Collections4D.Exceptions in '..\src\Collections4D.Exceptions.pas',
  Collections4D.Interfaces in '..\src\Collections4D.Interfaces.pas',
  Collections4D.Query in '..\src\Collections4D.Query.pas',
  Collections4D.Query.Tests in 'Collections4D.Query.Tests.pas';

begin
  TMemoryCheck.Install;

  ExitCode := TTestRunner.Run;
end.
