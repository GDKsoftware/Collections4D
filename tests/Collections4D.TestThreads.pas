unit Collections4D.TestThreads;

interface

uses
  System.SysUtils,
  System.Classes,
  System.SyncObjs;

type
  ETestThreadTimeout = class(Exception);

  // Runs the same work on several threads that start at the same moment.
  TTestThreads = class
  public
    // Work receives the thread index, 0 to ThreadCount - 1. Re-raises an exception from a thread.
    class procedure Run(const ThreadCount: Integer; const Work: TProc<Integer>); static;
  end;

  // Runs work on another thread while the test goes on.
  TBackgroundWork = class
  private
    FThread: TThread;
    FFinished: TEvent;
    FError: TObject;

  public
    constructor Create(const Work: TProc);
    // Waits for the work.
    destructor Destroy; override;

    // True when the work is still waiting for something after a moment.
    function IsBlocked: Boolean;
    // Waits for the work and re-raises an exception from it.
    procedure Finish;
  end;

implementation

const
  TimeoutMilliseconds = 30000;
  // Long enough for work that is not blocked to finish.
  BlockedMilliseconds = 100;

type
  TWorkerThread = class(TThread)
  private
    FIndex: Integer;
    FWork: TProc<Integer>;
    FStartSignal: TEvent;
    FFinished: TCountdownEvent;
    FError: TObject;

  protected
    procedure Execute; override;

  public
    constructor Create(const Index: Integer; const Work: TProc<Integer>; const StartSignal: TEvent; const Finished: TCountdownEvent);
    destructor Destroy; override;

    // The caller becomes the owner of the result, which is nil when the work raised nothing.
    function ExtractError: TObject;
  end;

{ TWorkerThread }

constructor TWorkerThread.Create(const Index: Integer; const Work: TProc<Integer>; const StartSignal: TEvent; const Finished: TCountdownEvent);
begin
  inherited Create(False);
  FIndex       := Index;
  FWork        := Work;
  FStartSignal := StartSignal;
  FFinished    := Finished;
end;

destructor TWorkerThread.Destroy;
begin
  inherited Destroy;
  FError.Free;
end;

procedure TWorkerThread.Execute;
begin
  try
    try
      FStartSignal.WaitFor(INFINITE);
      FWork(FIndex);
    except
      FError := AcquireExceptionObject;
    end;
  finally
    FFinished.Signal;
  end;
end;

function TWorkerThread.ExtractError: TObject;
begin
  Result := FError;
  FError := nil;
end;

{ TTestThreads }

class procedure TTestThreads.Run(const ThreadCount: Integer; const Work: TProc<Integer>);
begin
  const StartSignal = TEvent.Create(nil, True, False, '');
  const Finished = TCountdownEvent.Create(ThreadCount);

  var Workers: TArray<TWorkerThread>;
  SetLength(Workers, ThreadCount);
  for var Index := 0 to ThreadCount - 1 do
  begin
    Workers[Index] := TWorkerThread.Create(Index, Work, StartSignal, Finished);
  end;
  StartSignal.SetEvent;

  // Threads that are still running keep using the events, so nothing is freed after a timeout.
  const TimedOut = (Finished.WaitFor(TimeoutMilliseconds) <> wrSignaled);
  if TimedOut then
    raise ETestThreadTimeout.CreateFmt('The threads did not finish within %d ms', [TimeoutMilliseconds]);

  var FirstError: TObject := nil;
  for var Worker in Workers do
  begin
    Worker.WaitFor;
    if not Assigned(FirstError) then
    begin
      FirstError := Worker.ExtractError;
    end;
    Worker.Free;
  end;
  Finished.Free;
  StartSignal.Free;

  if Assigned(FirstError) then
    raise FirstError;
end;

{ TBackgroundWork }

constructor TBackgroundWork.Create(const Work: TProc);
begin
  inherited Create;
  FFinished := TEvent.Create(nil, True, False, '');
  FThread   := TThread.CreateAnonymousThread(
    procedure
    begin
      try
        Work();
      except
        FError := TObject(AcquireExceptionObject);
      end;
      FFinished.SetEvent;
    end);
  FThread.FreeOnTerminate := False;
  FThread.Start;
end;

destructor TBackgroundWork.Destroy;
begin
  FThread.Free;
  FFinished.Free;
  FError.Free;
  inherited Destroy;
end;

function TBackgroundWork.IsBlocked: Boolean;
begin
  Result := (FFinished.WaitFor(BlockedMilliseconds) = wrTimeout);
end;

procedure TBackgroundWork.Finish;
begin
  const TimedOut = (FFinished.WaitFor(TimeoutMilliseconds) <> wrSignaled);
  if TimedOut then
    raise ETestThreadTimeout.CreateFmt('The work did not finish within %d ms', [TimeoutMilliseconds]);

  if Assigned(FError) then
  begin
    const Error = FError;
    FError := nil;
    raise Error;
  end;
end;

end.
