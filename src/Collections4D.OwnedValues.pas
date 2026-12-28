unit Collections4D.OwnedValues;

interface

uses
  System.SyncObjs,
  Collections4D.PinnedValues;

type
  // Frees the objects of an owning collection, but not while a function of the caller still uses them.
  // Without that, an object made meanwhile could also get the address of a freed one and be taken for it.
  // For a collection that does not own its values every method does nothing.
  TOwnedValues<V> = class
  private
    FLock: TCriticalSection;
    FIsOwning: Boolean;
    FPins: TPinnedValues<V>;
    FUnpinned: TConditionVariableCS;

    // Called inside the lock.
    function AreUsedByOthers(const Values: TArray<V>): Boolean;

  public
    // Frees every object, also when a destructor raises, and then raises the first exception again.
    class procedure FreeInstances(const Instances: TArray<V>); static;

    // Lock is the one of the collection.
    constructor Create(const IsOwning: Boolean; const Lock: TCriticalSection);
    destructor Destroy; override;

    // Called inside the lock. The current thread uses the values until it calls Unpin.
    procedure Pin(const Values: TArray<V>);

    // The methods below are called outside the lock.
    procedure Unpin(const Values: TArray<V>);
    // Frees the values, or leaves that to the last thread that uses them.
    procedure Release(const Values: TArray<V>);
    // Waits until no other thread uses the values, which must have left the collection.
    procedure AwaitUnused(const Values: TArray<V>);

    property IsOwning: Boolean read FIsOwning;
  end;

implementation

uses
  System.SysUtils,
  System.Classes,
  System.Rtti;

{ TOwnedValues<V> }

class procedure TOwnedValues<V>.FreeInstances(const Instances: TArray<V>);
begin
  const HoldsObjects = (GetTypeKind(V) = tkClass);
  if not HoldsObjects then
    Exit;

  var FirstError: TObject := nil;
  for var Element in Instances do
  begin
    const Value = TValue.From<V>(Element);
    const Instance = Value.AsObject;
    try
      Instance.Free;
    except
      const Error = TObject(AcquireExceptionObject);
      if Assigned(FirstError) then
      begin
        Error.Free;
      end
      else
      begin
        FirstError := Error;
      end;
    end;
  end;

  if Assigned(FirstError) then
    raise FirstError;
end;

constructor TOwnedValues<V>.Create(const IsOwning: Boolean; const Lock: TCriticalSection);
begin
  inherited Create;
  FIsOwning := IsOwning;
  FLock     := Lock;
  if IsOwning then
  begin
    FPins     := TPinnedValues<V>.Create;
    FUnpinned := TConditionVariableCS.Create;
  end;
end;

destructor TOwnedValues<V>.Destroy;
begin
  FUnpinned.Free;
  FPins.Free;
  inherited Destroy;
end;

procedure TOwnedValues<V>.Pin(const Values: TArray<V>);
begin
  if not FIsOwning then
    Exit;

  const User = TThread.CurrentThread.ThreadID;
  for var Value in Values do
  begin
    FPins.Pin(Value, User);
  end;
end;

procedure TOwnedValues<V>.Unpin(const Values: TArray<V>);
begin
  if not FIsOwning then
    Exit;

  const User = TThread.CurrentThread.ThreadID;
  var Orphans: TArray<V>;
  SetLength(Orphans, Length(Values));
  var OrphanCount := 0;

  FLock.Enter;
  try
    for var Value in Values do
    begin
      if FPins.Unpin(Value, User) then
      begin
        Orphans[OrphanCount] := Value;
        Inc(OrphanCount);
      end;
    end;
    FUnpinned.ReleaseAll;
  finally
    FLock.Leave;
  end;

  SetLength(Orphans, OrphanCount);
  FreeInstances(Orphans);
end;

procedure TOwnedValues<V>.Release(const Values: TArray<V>);
begin
  if not FIsOwning then
    Exit;

  var Unused: TArray<V>;
  SetLength(Unused, Length(Values));
  var UnusedCount := 0;

  FLock.Enter;
  try
    for var Value in Values do
    begin
      if not FPins.TryOrphan(Value) then
      begin
        Unused[UnusedCount] := Value;
        Inc(UnusedCount);
      end;
    end;
  finally
    FLock.Leave;
  end;

  SetLength(Unused, UnusedCount);
  FreeInstances(Unused);
end;

procedure TOwnedValues<V>.AwaitUnused(const Values: TArray<V>);
begin
  if not FIsOwning then
    Exit;

  FLock.Enter;
  try
    while AreUsedByOthers(Values) do
    begin
      FUnpinned.WaitFor(FLock);
    end;
  finally
    FLock.Leave;
  end;
end;

function TOwnedValues<V>.AreUsedByOthers(const Values: TArray<V>): Boolean;
begin
  if FPins.IsEmpty then
    Exit(False);

  const User = TThread.CurrentThread.ThreadID;
  for var Value in Values do
  begin
    if FPins.IsUsedByOthers(Value, User) then
      Exit(True);
  end;

  Result := False;
end;

end.
