unit Collections4D.PinnedValues;

interface

uses
  System.Classes,
  System.Generics.Collections;

type
  // Remembers which owned values are in use outside the lock, and by which threads.
  // Has no lock of its own: every method is called inside the lock of the collection.
  TPinnedValues<V> = class
  private type
    TPin = record
      // A thread occurs once for every time that it uses the value.
      Users: TArray<TThreadID>;
      IsOrphaned: Boolean;
    end;

  private
    FPins: TDictionary<V, TPin>;

    function GetIsEmpty: Boolean;

  public
    constructor Create;
    destructor Destroy; override;

    procedure Pin(const Value: V; const User: TThreadID);
    // True when the last user is gone and the caller has to free the value.
    function Unpin(const Value: V; const User: TThreadID): Boolean;
    // True when the value is in use; the last user frees it then. False when the caller can free it.
    function TryOrphan(const Value: V): Boolean;
    function IsUsedByOthers(const Value: V; const User: TThreadID): Boolean;

    property IsEmpty: Boolean read GetIsEmpty;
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

procedure TPinnedValues<V>.Pin(const Value: V; const User: TThreadID);
begin
  var Current: TPin;
  if not FPins.TryGetValue(Value, Current) then
  begin
    Current := Default(TPin);
  end;

  Current.Users := Current.Users + [User];
  FPins.AddOrSetValue(Value, Current);
end;

function TPinnedValues<V>.Unpin(const Value: V; const User: TThreadID): Boolean;
begin
  var Current := FPins[Value];
  const Position = TArray.IndexOf<TThreadID>(Current.Users, User);
  Delete(Current.Users, Position, 1);

  const IsInUse = (Length(Current.Users) > 0);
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

function TPinnedValues<V>.IsUsedByOthers(const Value: V; const User: TThreadID): Boolean;
begin
  var Current: TPin;
  if not FPins.TryGetValue(Value, Current) then
    Exit(False);

  for var CurrentUser in Current.Users do
  begin
    const IsOther = (CurrentUser <> User);
    if IsOther then
      Exit(True);
  end;

  Result := False;
end;

function TPinnedValues<V>.GetIsEmpty: Boolean;
begin
  Result := (FPins.Count = 0);
end;

end.
