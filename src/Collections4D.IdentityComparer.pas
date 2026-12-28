unit Collections4D.IdentityComparer;

interface

uses
  System.Generics.Defaults;

type
  // Tells whether a value is still the one that was read before: objects by reference, other types by content.
  // Unlike the default comparer it ignores an overridden TObject.Equals, and NaN equals itself.
  TIdentityComparer<T> = class(TInterfacedObject, IEqualityComparer<T>)
  private
    FContent: IEqualityComparer<T>;

  public
    constructor Create;

    function Equals(const Left: T; const Right: T): Boolean; reintroduce;
    function GetHashCode(const Value: T): Integer; reintroduce;
  end;

implementation

uses
  System.SysUtils,
  System.Hash,
  Collections4D.DefaultEqualityComparer;

{ TIdentityComparer<T> }

constructor TIdentityComparer<T>.Create;
begin
  inherited Create;
  FContent := TDefaultEqualityComparer<T>.Resolve(nil);
end;

function TIdentityComparer<T>.Equals(const Left: T; const Right: T): Boolean;
begin
  const HasSameMemory = CompareMem(@Left, @Right, SizeOf(T));
  const HoldsObjects = (GetTypeKind(T) = tkClass);
  Result := HasSameMemory or (not HoldsObjects and FContent.Equals(Left, Right));
end;

function TIdentityComparer<T>.GetHashCode(const Value: T): Integer;
begin
  const HoldsObjects = (GetTypeKind(T) = tkClass);
  if HoldsObjects then
  begin
    Result := THashBobJenkins.GetHashValue(Value, SizeOf(T));
  end
  else
  begin
    Result := FContent.GetHashCode(Value);
  end;
end;

end.
