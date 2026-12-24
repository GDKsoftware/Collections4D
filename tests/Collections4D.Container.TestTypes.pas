unit Collections4D.Container.TestTypes;

interface

type
  IGreeter = interface
    ['{6F1C9B52-3E0A-4C7D-9A41-2B8E5D70C613}']
    function Greet: string;
  end;

  IPoliteGreeter = interface(IGreeter)
    ['{B2A47E19-85C3-4F06-A1D9-7C3E94F20B58}']
  end;

  IWithoutGuid = interface
  end;

  TGreeter = class(TInterfacedObject, IGreeter)
  private
    class var FDestroyedCount: Integer;

  public
    class property DestroyedCount: Integer read FDestroyedCount;

    destructor Destroy; override;

    function Greet: string;
  end;

  // Gets IGreeter from its ancestor.
  TInheritedGreeter = class(TGreeter);

  // Lists only the descendant, so the class does not implement IGreeter.
  TPoliteOnlyGreeter = class(TInterfacedObject, IPoliteGreeter)
  public
    function Greet: string;
  end;

  TWithoutGuid = class(TInterfacedObject, IWithoutGuid);

  TWithoutInterface = class(TInterfacedObject);

implementation

{ TGreeter }

destructor TGreeter.Destroy;
begin
  AtomicIncrement(FDestroyedCount);
  inherited Destroy;
end;

function TGreeter.Greet: string;
begin
  Result := 'Hello';
end;

{ TPoliteOnlyGreeter }

function TPoliteOnlyGreeter.Greet: string;
begin
  Result := 'Good day';
end;

end.
