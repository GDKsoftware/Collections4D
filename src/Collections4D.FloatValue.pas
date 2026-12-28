unit Collections4D.FloatValue;

interface

type
  // Compares floating-point values so that NaN has a place of its own: equal to itself and before every number.
  // With the comparers of the RTL a NaN sorts equal to every number, which breaks searching and sorting.
  TFloatValue = record
  private
    FNumber: Extended;
    FIsNaN: Boolean;

  public
    // False for other types, and also for Currency and Comp, which have no NaN.
    class function IsSupported<T>: Boolean; static;
    class function Read<T>(const Value: T): TFloatValue; static;

    function CompareTo(const Other: TFloatValue): Integer;
    function IsZero: Boolean;

    property IsNaN: Boolean read FIsNaN;
  end;

implementation

uses
  System.TypInfo,
  System.Math;

{ TFloatValue }

class function TFloatValue.IsSupported<T>: Boolean;
begin
  const IsFloat = (GetTypeKind(T) = tkFloat);
  if not IsFloat then
    Exit(False);

  const TypeData = GetTypeData(TypeInfo(T));
  Result := (TypeData.FloatType in [ftSingle, ftDouble, ftExtended]);
end;

class function TFloatValue.Read<T>(const Value: T): TFloatValue;
begin
  const TypeData = GetTypeData(TypeInfo(T));
  case TypeData.FloatType of
    ftSingle : Result.FNumber := PSingle(@Value)^;
    ftDouble : Result.FNumber := PDouble(@Value)^;
  else
    Result.FNumber := PExtended(@Value)^;
  end;
  Result.FIsNaN := System.Math.IsNan(Result.FNumber);
end;

function TFloatValue.CompareTo(const Other: TFloatValue): Integer;
begin
  const HasNaN = IsNaN or Other.IsNaN;
  if HasNaN then
    Exit(Ord(Other.IsNaN) - Ord(IsNaN));

  Result := Ord(FNumber > Other.FNumber) - Ord(FNumber < Other.FNumber);
end;

function TFloatValue.IsZero: Boolean;
begin
  Result := not IsNaN and (FNumber = 0);
end;

end.
