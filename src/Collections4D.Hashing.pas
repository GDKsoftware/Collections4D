unit Collections4D.Hashing;

interface

type
  // SipHash-1-3 with a random key for each run of the program. Nobody outside the program can predict
  // the hashes, so values from outside cannot be chosen to have the same one.
  TKeyedHash = class
  private
    class var FFirstKey: UInt64;
    class var FSecondKey: UInt64;

    class constructor Create;
    class function ReadRandomBytes: TGUID; static;

  public
    class function Compute(const Memory: Pointer; const Size: NativeInt): Integer; overload; static;
    class function Compute(const Memory: Pointer; const Size: NativeInt; const FirstKey: UInt64; const SecondKey: UInt64): UInt64; overload; static;
    // The order of the two hashes counts.
    class function Combine(const First: Integer; const Second: Integer): Integer; static;
  end;

implementation

uses
  {$IFDEF POSIX}
  System.Classes,
  {$ENDIF}
  System.SysUtils;

// The algorithm relies on additions that wrap around.
{$OVERFLOWCHECKS OFF}
{$RANGECHECKS OFF}

type
  TSipState = record
  private
    FFirst: UInt64;
    FSecond: UInt64;
    FThird: UInt64;
    FFourth: UInt64;

    class function RotateLeft(const Value: UInt64; const Bits: Integer): UInt64; static; inline;
    procedure Mix;

  public
    constructor Create(const FirstKey: UInt64; const SecondKey: UInt64);

    procedure Add(const Block: UInt64);
    function Finish: UInt64;
  end;

{ TSipState }

class function TSipState.RotateLeft(const Value: UInt64; const Bits: Integer): UInt64;
begin
  Result := (Value shl Bits) or (Value shr (64 - Bits));
end;

constructor TSipState.Create(const FirstKey: UInt64; const SecondKey: UInt64);
begin
  FFirst  := FirstKey xor UInt64($736F6D6570736575);
  FSecond := SecondKey xor UInt64($646F72616E646F6D);
  FThird  := FirstKey xor UInt64($6C7967656E657261);
  FFourth := SecondKey xor UInt64($7465646279746573);
end;

procedure TSipState.Add(const Block: UInt64);
begin
  FFourth := FFourth xor Block;
  Mix;
  FFirst := FFirst xor Block;
end;

function TSipState.Finish: UInt64;
begin
  FThird := FThird xor $FF;
  Mix;
  Mix;
  Mix;
  Result := FFirst xor FSecond xor FThird xor FFourth;
end;

procedure TSipState.Mix;
begin
  FFirst  := FFirst + FSecond;
  FSecond := RotateLeft(FSecond, 13) xor FFirst;
  FFirst  := RotateLeft(FFirst, 32);
  FThird  := FThird + FFourth;
  FFourth := RotateLeft(FFourth, 16) xor FThird;

  FFirst  := FFirst + FFourth;
  FFourth := RotateLeft(FFourth, 21) xor FFirst;
  FThird  := FThird + FSecond;
  FSecond := RotateLeft(FSecond, 17) xor FThird;
  FThird  := RotateLeft(FThird, 32);
end;

{ TKeyedHash }

class constructor TKeyedHash.Create;
begin
  const RandomBytes = ReadRandomBytes;
  Move(RandomBytes, FFirstKey, SizeOf(FFirstKey));
  Move(RandomBytes.D4, FSecondKey, SizeOf(FSecondKey));
end;

class function TKeyedHash.ReadRandomBytes: TGUID;
begin
  {$IFDEF POSIX}
  // A new GUID is not random here: the RTL makes it from the clock and the network address.
  const RandomSource = TFileStream.Create('/dev/urandom', fmOpenRead or fmShareDenyNone);
  try
    RandomSource.ReadBuffer(Result, SizeOf(Result));
  finally
    RandomSource.Free;
  end;
  {$ELSE}
  Result := TGUID.NewGuid;
  {$ENDIF}
end;

class function TKeyedHash.Compute(const Memory: Pointer; const Size: NativeInt): Integer;
begin
  const Hash = Compute(Memory, Size, FFirstKey, FSecondKey);
  Result := Integer(Hash xor (Hash shr 32));
end;

class function TKeyedHash.Compute(const Memory: Pointer; const Size: NativeInt; const FirstKey: UInt64; const SecondKey: UInt64): UInt64;
const
  BlockSize = SizeOf(UInt64);
begin
  var State := TSipState.Create(FirstKey, SecondKey);

  var Position := PByte(Memory);
  for var BlockNumber: NativeInt := 1 to Size div BlockSize do
  begin
    State.Add(PUInt64(Position)^);
    Inc(Position, BlockSize);
  end;

  // The last block has the bytes that are left, and the size in its highest byte.
  var LastBlock: UInt64 := 0;
  Move(Position^, LastBlock, Size mod BlockSize);
  LastBlock := LastBlock or (UInt64(Size) shl 56);
  State.Add(LastBlock);

  Result := State.Finish;
end;

class function TKeyedHash.Combine(const First: Integer; const Second: Integer): Integer;
begin
  const Hashes = (UInt64(Cardinal(First)) shl 32) or Cardinal(Second);
  Result := Compute(@Hashes, SizeOf(Hashes));
end;

end.
