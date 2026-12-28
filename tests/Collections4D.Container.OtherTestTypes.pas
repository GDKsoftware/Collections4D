unit Collections4D.Container.OtherTestTypes;

interface

uses
  Collections4D.Container.TestTypes;

type
  // Has the name and the GUID of the interface in Collections4D.Container.TestTypes, as after copying the unit.
  IGreeter = interface
    ['{6F1C9B52-3E0A-4C7D-9A41-2B8E5D70C613}']
    function Greet: string;
  end;

  TOtherUnitGreeter = class(TInterfacedObject, IGreeter)
  public
    function Greet: string;
  end;

  // Asked for the GUID, it delivers only one of the two.
  TDoubleGreeter = class(TInterfacedObject, IGreeter, Collections4D.Container.TestTypes.IGreeter)
  public
    function Greet: string;
  end;

implementation

{ TOtherUnitGreeter }

function TOtherUnitGreeter.Greet: string;
begin
  Result := 'other unit';
end;

{ TDoubleGreeter }

function TDoubleGreeter.Greet: string;
begin
  Result := 'double';
end;

end.
