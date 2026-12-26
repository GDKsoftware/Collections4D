unit Collections4D.PinnedValues;

interface

uses
  System.Generics.Collections;

type
  // Remembers which owned values are in use outside the lock, so that they are freed only afterwards.
  // Without this an object made meanwhile could get the address of a freed one and be taken for it.
  // Has no lock of its own: every method is called inside the lock of the collection.
  TPinnedValues<V> = class
  private type
    TPin = record
      UserCount: Integer;
      IsOrphaned: Boolean;
    end;

  private
    FPins: TDictionary<V, TPin>;

  public
    constructor Create;
    destructor Destroy; override;

    procedure Pin(const Value: V);
    // True when the last user is gone and the caller has to free the value.
    function Unpin(const Value: V): Boolean;
    // True when the value is in use; the last user frees it then. False when the caller can free it.
    function TryOrphan(const Value: V): Boolean;
  end;

implementation

uses
  System.Generics.Defaults,
  Collections4D.IdentityComparer;

{ TPinnedValues<V> }

constructor TPinnedValues<V>.Create;
begin
  inherited Create;
  const Identity: IEqualityComparer<V> = TIdentityComparer<V>.Create;
  FPins := TDictionary<V, TPin>.Create(Identity);
end;

destructor TPinnedValues<V>.Destroy;
begin
  FPins.Free;
  inherited Destroy;
end;

procedure TPinnedValues<V>.Pin(const Value: V);
begin
  var Current: TPin;
  if not FPins.TryGetValue(Value, Current) then
  begin
    Current := Default(TPin);
  end;

  Inc(Current.UserCount);
  FPins.AddOrSetValue(Value, Current);
end;

function TPinnedValues<V>.Unpin(const Value: V): Boolean;
begin
  var Current := FPins[Value];
  Dec(Current.UserCount);

  const IsInUse = (Current.UserCount > 0);
  if IsInUse then
  begin
    FPins[Value] := Current;
    Exit(False);
  end;

  FPins.Remove(Value);
  Result := Current.IsOrphaned;
end;

function TPinnedValues<V>.TryOrphan(const Value: V): Boolean;
begin
  var Current: TPin;
  Result := FPins.TryGetValue(Value, Current);
  if Result then
  begin
    Current.IsOrphaned := True;
    FPins[Value] := Current;
  end;
end;

end.
