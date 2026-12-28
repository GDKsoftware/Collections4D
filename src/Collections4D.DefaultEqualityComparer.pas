unit Collections4D.DefaultEqualityComparer;

interface

uses
  System.Generics.Defaults;

type
  // How the collections compare when the caller gives no comparer. Values are equal as in the RTL, except that
  // NaN equals itself. The hashes are keyed, so that values from outside cannot be chosen to have the same one.
  TDefaultEqualityComparer<T> = class(TInterfacedObject, IEqualityComparer<T>)
  private
    FContent: IEqualityComparer<T>;
    FIsFloat: Boolean;
    // Records without operators of their own are compared by the RTL as plain memory.
    FIsPlainRecord: Boolean;

    class function IsPlainRecord: Boolean; static;

    function HashFloat(const Value: T): Integer;
    function HashRecord(const Value: T): Integer;

  public
    // Returns Comparer, or a default one when it is nil.
    class function Resolve(const Comparer: IEqualityComparer<T>): IEqualityComparer<T>; static;

    constructor Create;

    function Equals(const Left: T; const Right: T): Boolean; reintroduce;
    function GetHashCode(const Value: T): Integer; reintroduce;
  end;

implementation

uses
  System.TypInfo,
  Collections4D.FloatValue,
  Collections4D.Hashing;

{ TDefaultEqualityComparer<T> }

class function TDefaultEqualityComparer<T>.Resolve(const Comparer: IEqualityComparer<T>): IEqualityComparer<T>;
begin
  if Assigned(Comparer) then
    Exit(Comparer);

  // References are never chosen from outside, and an object can have a GetHashCode of its own.
  const HoldsReferences = (GetTypeKind(T) in [tkClass, tkInterface, tkClassRef, tkPointer, tkMethod, tkProcedure]);
  if HoldsReferences then
  begin
    Result := TEqualityComparer<T>.Default;
  end
  else
  begin
    Result := TDefaultEqualityComparer<T>.Create;
  end;
end;

class function TDefaultEqualityComparer<T>.IsPlainRecord: Boolean;
begin
  const IsRecord = (GetTypeKind(T) in [tkRecord, tkMRecord]);
  if not IsRecord then
    Exit(False);

  const IgnoresOperators = (TypeInfo(T) = TypeInfo(TGUID)) or not Assigned(GetRecCompareAddrs);
  if IgnoresOperators then
    Exit(True);

  var EqualOperator: Pointer;
  var HashFunction: Pointer;
  GetRecCompareAddrs(TypeInfo(T), EqualOperator, HashFunction);
  Result := not (Assigned(EqualOperator) and Assigned(HashFunction));
end;

constructor TDefaultEqualityComparer<T>.Create;
begin
  inherited Create;
  FContent       := TEqualityComparer<T>.Default;
  FIsFloat       := TFloatValue.IsSupported<T>;
  FIsPlainRecord := IsPlainRecord;
end;

function TDefaultEqualityComparer<T>.Equals(const Left: T; const Right: T): Boolean;
begin
  if not FIsFloat then
    Exit(FContent.Equals(Left, Right));

  const LeftFloat = TFloatValue.Read<T>(Left);
  const RightFloat = TFloatValue.Read<T>(Right);
  Result := (LeftFloat.CompareTo(RightFloat) = 0);
end;

function TDefaultEqualityComparer<T>.GetHashCode(const Value: T): Integer;
begin
  case GetTypeKind(T) of
    tkUString  : Result := TKeyedHash.Compute(PPointer(@Value)^, Length(PUnicodeString(@Value)^) * SizeOf(Char));
    tkLString  : Result := TKeyedHash.Compute(PPointer(@Value)^, Length(PRawByteString(@Value)^));
    tkWString  : Result := TKeyedHash.Compute(PPointer(@Value)^, Length(PWideString(@Value)^) * SizeOf(WideChar));
    tkDynArray : Result := TKeyedHash.Compute(PPointer(@Value)^, DynArraySize(PPointer(@Value)^) * GetTypeData(TypeInfo(T)).elSize);
    tkFloat    : Result := HashFloat(Value);
    tkRecord,
    tkMRecord  : Result := HashRecord(Value);
    tkInteger,
    tkInt64,
    tkChar,
    tkWChar,
    tkEnumeration,
    tkSet,
    tkArray    : Result := TKeyedHash.Compute(@Value, SizeOf(T));
  else
    Result := FContent.GetHashCode(Value);
  end;
end;

function TDefaultEqualityComparer<T>.HashFloat(const Value: T): Integer;
begin
  if not FIsFloat then
    Exit(TKeyedHash.Compute(@Value, SizeOf(T)));

  // Equal values must have equal hashes, while NaN and zero can each be stored in more than one way.
  const Float = TFloatValue.Read<T>(Value);
  if Float.IsNaN then
    Exit(1);
  if Float.IsZero then
    Exit(0);

  const CanHavePadding = (SizeOf(T) > SizeOf(Double));
  if CanHavePadding then
  begin
    Result := FContent.GetHashCode(Value);
  end
  else
  begin
    Result := TKeyedHash.Compute(@Value, SizeOf(T));
  end;
end;

function TDefaultEqualityComparer<T>.HashRecord(const Value: T): Integer;
begin
  if FIsPlainRecord then
  begin
    Result := TKeyedHash.Compute(@Value, SizeOf(T));
  end
  else
  begin
    Result := FContent.GetHashCode(Value);
  end;
end;

end.
