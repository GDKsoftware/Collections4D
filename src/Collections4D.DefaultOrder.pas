unit Collections4D.DefaultOrder;

interface

uses
  System.Generics.Defaults;

type
  // The sort order of the collections when the caller gives none: that of the RTL, with NaN before every number.
  TDefaultOrder<T> = class(TInterfacedObject, IComparer<T>)
  public
    // Returns Comparer, or the default order when it is nil.
    class function Resolve(const Comparer: IComparer<T>): IComparer<T>; static;

    function Compare(const Left: T; const Right: T): Integer;
  end;

implementation

uses
  Collections4D.FloatValue;

{ TDefaultOrder<T> }

class function TDefaultOrder<T>.Resolve(const Comparer: IComparer<T>): IComparer<T>;
begin
  if Assigned(Comparer) then
    Exit(Comparer);

  if TFloatValue.IsSupported<T> then
  begin
    Result := TDefaultOrder<T>.Create;
  end
  else
  begin
    Result := TComparer<T>.Default;
  end;
end;

function TDefaultOrder<T>.Compare(const Left: T; const Right: T): Integer;
begin
  const LeftFloat = TFloatValue.Read<T>(Left);
  const RightFloat = TFloatValue.Read<T>(Right);
  Result := LeftFloat.CompareTo(RightFloat);
end;

end.
