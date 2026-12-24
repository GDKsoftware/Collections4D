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

end.
