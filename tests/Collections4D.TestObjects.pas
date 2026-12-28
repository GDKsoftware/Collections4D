unit Collections4D.TestObjects;

interface

uses
  System.SysUtils;

type
  // Counts its destruction. Usable as an owned object and as an interface element.
  TTrackedObject = class(TInterfacedObject)
  private
    FDestroyedCount: PInteger;
    FOnDestroy: TProc;

  public
    constructor Create(const DestroyedCount: PInteger); overload;
    // OnDestroy runs inside the destructor.
    constructor Create(const DestroyedCount: PInteger; const OnDestroy: TProc); overload;
    destructor Destroy; override;
  end;

  EDestruction = class(Exception);

  // Raises after its memory is freed, so that a test with it has no leak.
  TRaisingObject = class(TTrackedObject)
  public
    procedure FreeInstance; override;
  end;

  // Calls OnCompare while a collection compares it, and equals only itself.
  TComparedObject = class(TTrackedObject)
  private
    FOnCompare: TProc;

  public
    function Equals(Other: TObject): Boolean; override;

    property OnCompare: TProc write FOnCompare;
  end;

implementation

{ TTrackedObject }

constructor TTrackedObject.Create(const DestroyedCount: PInteger);
begin
  inherited Create;
  FDestroyedCount := DestroyedCount;
end;

constructor TTrackedObject.Create(const DestroyedCount: PInteger; const OnDestroy: TProc);
begin
  Create(DestroyedCount);
  FOnDestroy := OnDestroy;
end;

destructor TTrackedObject.Destroy;
begin
  Inc(FDestroyedCount^);
  if Assigned(FOnDestroy) then
  begin
    FOnDestroy();
  end;
  inherited Destroy;
end;

{ TRaisingObject }

procedure TRaisingObject.FreeInstance;
begin
  inherited FreeInstance;
  raise EDestruction.Create('The destructor failed');
end;

{ TComparedObject }

function TComparedObject.Equals(Other: TObject): Boolean;
begin
  if Assigned(FOnCompare) then
  begin
    FOnCompare();
  end;
  Result := (Other = Self);
end;

end.
