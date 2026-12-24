unit Collections4D.Tests.MemoryCheck;

interface

type
  // Counts outstanding allocations on every platform: the Linux RTL has no GetMemoryManagerState
  // and ReportMemoryLeaksOnShutdown only exists for the Windows memory manager.
  TMemoryCheck = class
  private
    class var FOriginal: TMemoryManagerEx;
    class var FOutstandingBlocks: NativeInt;

    class function CountedGetMem(Size: NativeInt): Pointer; static;
    class function CountedFreeMem(Block: Pointer): Integer; static;
    class function CountedReallocMem(Block: Pointer; Size: NativeInt): Pointer; static;
    class function CountedAllocMem(Size: NativeInt): Pointer; static;

  public
    class procedure Install; static;
    class function OutstandingBlocks: NativeInt; static;
  end;

implementation

{ TMemoryCheck }

class procedure TMemoryCheck.Install;
begin
  GetMemoryManager(FOriginal);

  var Counting := FOriginal;
  Counting.GetMem     := CountedGetMem;
  Counting.FreeMem    := CountedFreeMem;
  Counting.ReallocMem := CountedReallocMem;
  Counting.AllocMem   := CountedAllocMem;
  SetMemoryManager(Counting);
end;

class function TMemoryCheck.OutstandingBlocks: NativeInt;
begin
  Result := FOutstandingBlocks;
end;

class function TMemoryCheck.CountedGetMem(Size: NativeInt): Pointer;
begin
  Result := FOriginal.GetMem(Size);
  AtomicIncrement(FOutstandingBlocks);
end;

class function TMemoryCheck.CountedFreeMem(Block: Pointer): Integer;
begin
  Result := FOriginal.FreeMem(Block);
  AtomicDecrement(FOutstandingBlocks);
end;

class function TMemoryCheck.CountedReallocMem(Block: Pointer; Size: NativeInt): Pointer;
begin
  const IsNewBlock = (Block = nil);
  Result := FOriginal.ReallocMem(Block, Size);
  if IsNewBlock then
  begin
    AtomicIncrement(FOutstandingBlocks);
  end;
end;

class function TMemoryCheck.CountedAllocMem(Size: NativeInt): Pointer;
begin
  Result := FOriginal.AllocMem(Size);
  AtomicIncrement(FOutstandingBlocks);
end;

end.
