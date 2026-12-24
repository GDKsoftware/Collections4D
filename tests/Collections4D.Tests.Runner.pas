unit Collections4D.Tests.Runner;

interface

uses
  DUnitX.TestFramework;

type
  // Runs all tests twice. The first run initialises the global registries of DUnitX; leaks are measured over the second.
  TTestRunner = class
  private
    class function RunOnce(const ResultsSuffix: string): Boolean; static;
    class function AllFixturesFound(const RunResults: IRunResults): Boolean; static;
    class function ContainsFixture(const RunResults: IRunResults; const FixtureName: string): Boolean; static;
    class function IsLeakReportOnly: Boolean; static;
    class function ResultsFileName(const Suffix: string): string; static;
    class function PlatformName: string; static;

  public
    // Returns the exit code of the test program.
    class function Run: Integer; static;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  DUnitX.Loggers.Console,
  DUnitX.Loggers.XML.NUnit,
  Collections4D.Tests.MemoryCheck;

const
  ExitCodeSuccess     = 0;
  ExitCodeTestsFailed = 1;
  ExitCodeMemoryLeak  = 2;

  FirstRunSuffix = '-pass1';

{ TTestRunner }

class function TTestRunner.Run: Integer;
begin
  TDUnitX.CheckCommandLine;

  const FirstRunPassed = RunOnce(FirstRunSuffix);
  const Baseline = TMemoryCheck.OutstandingBlocks;
  const SecondRunPassed = RunOnce('');
  const LeakedBlocks = TMemoryCheck.OutstandingBlocks - Baseline;

  const AllPassed = (FirstRunPassed and SecondRunPassed);
  if not AllPassed then
    Exit(ExitCodeTestsFailed);

  const HasLeak = (LeakedBlocks > 0);
  if not HasLeak then
    Exit(ExitCodeSuccess);

  const LeakReport = Format('Memory leak detected: %d blocks outstanding after the second run.', [LeakedBlocks]);
  System.Writeln(LeakReport);

  const IsReportOnly = IsLeakReportOnly;
  if IsReportOnly then
  begin
    System.Writeln('Reported only: in an optimized Linux64 build a leak does not fail the run.');
    Exit(ExitCodeSuccess);
  end;

  Result := ExitCodeMemoryLeak;
end;

class function TTestRunner.RunOnce(const ResultsSuffix: string): Boolean;
begin
  const Runner = TDUnitX.CreateRunner;
  Runner.UseRTTI := True;
  const ConsoleLogger = TDUnitXConsoleLogger.Create(True);
  Runner.AddLogger(ConsoleLogger);

  const FileName = ResultsFileName(ResultsSuffix);
  const FileLogger = TDUnitXXMLNUnitFileLogger.Create(FileName);
  Runner.AddLogger(FileLogger);

  const RunResults = Runner.Execute;
  Result := RunResults.AllPassed and AllFixturesFound(RunResults);
end;

// DUnitX reports success when a filter matches nothing, so every requested name is looked up in the results.
class function TTestRunner.AllFixturesFound(const RunResults: IRunResults): Boolean;
begin
  Result := (RunResults.TestCount > 0);
  if not Result then
  begin
    System.Writeln('No tests were run.');
  end;

  for var Filter in TDUnitX.Options.Run do
  begin
    for var FixtureName in Filter.Split([',']) do
    begin
      if not ContainsFixture(RunResults, FixtureName) then
      begin
        const Missing = Format('No test matches the fixture %s', [FixtureName]);
        System.Writeln(Missing);
        Result := False;
      end;
    end;
  end;
end;

class function TTestRunner.ContainsFixture(const RunResults: IRunResults; const FixtureName: string): Boolean;
begin
  for var TestResult in RunResults.GetAllTestResults do
  begin
    if SameText(TestResult.Test.Fixture.FullName, FixtureName) then
      Exit(True);
  end;

  Result := False;
end;

// An optimized Linux64 build omits the cleanup of managed locals in a routine that calls a method which raises.
// The blocks that stay behind are no leak in the tested code.
class function TTestRunner.IsLeakReportOnly: Boolean;
begin
  {$IFDEF LINUX64}
  {$IFOPT O+}
  Result := True;
  {$ELSE}
  Result := False;
  {$ENDIF}
  {$ELSE}
  Result := False;
  {$ENDIF}
end;

// The results are written in the tests folder, two levels above the program.
class function TTestRunner.ResultsFileName(const Suffix: string): string;
begin
  const BinaryFolder = TPath.GetDirectoryName(ParamStr(0));
  const PlatformFolder = TPath.GetDirectoryName(BinaryFolder);
  const TestsFolder = TPath.GetDirectoryName(PlatformFolder);
  const FileName = Format('results-%s%s.xml', [PlatformName, Suffix]);

  Result := TPath.Combine(TestsFolder, FileName);
end;

class function TTestRunner.PlatformName: string;
begin
  {$IF Defined(LINUX64)}
  Result := 'Linux64';
  {$ELSEIF Defined(WIN64)}
  Result := 'Win64';
  {$ELSE}
  Result := 'Win32';
  {$ENDIF}
end;

end.
