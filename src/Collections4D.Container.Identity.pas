unit Collections4D.Container.Identity;

interface

uses
  System.TypInfo;

type
  // Which interface is which. All instantiations of a generic interface share one GUID, so the GUID
  // alone does not tell interfaces apart; the type name, which includes the type arguments, does. Two units
  // can each have an interface with that name, so the unit counts too.
  TServiceIdentity = class
  private
    class function IsSameGuid(const First: PTypeInfo; const Second: PTypeInfo): Boolean; static;
    class function IsSameGeneric(const FirstName: string; const SecondName: string): Boolean; static;

  public
    // The name with the unit that declares the interface.
    class function QualifiedName(const InterfaceType: PTypeInfo): string; static;
    // The key of a service. The interface must have a GUID.
    class function Key(const InterfaceType: PTypeInfo; const Name: string): string; static;
    // True for two interfaces that have one GUID without being instantiations of one generic interface.
    class function IsCopiedGuid(const First: PTypeInfo; const Second: PTypeInfo): Boolean; static;
    // True for two different interfaces that a lookup by GUID cannot tell apart.
    class function HasSharedGuid(const First: PTypeInfo; const Second: PTypeInfo): Boolean; static;
    // True for two instantiations of one generic interface.
    class function AreSiblings(const First: PTypeInfo; const Second: PTypeInfo): Boolean; static;
  end;

  // The interfaces that a class and its ancestors list; the ancestors of a listed interface are not part of them.
  TClassInterfaces = class
  private
    class function ListedBy(const ImplementationClass: TClass): TArray<PTypeInfo>; static;
    class function CountEntries(const ImplementationClass: TClass; const Guid: TGUID): Integer; static;

  public
    class function Lists(const ImplementationClass: TClass; const InterfaceType: PTypeInfo): Boolean; static;
    // True when the class lists two different interfaces with one GUID; returns the first such pair.
    class function TryFindSharedGuid(const ImplementationClass: TClass; out First: PTypeInfo; out Second: PTypeInfo): Boolean; static;
    // True when asking the class for the GUID of InterfaceType can deliver another interface.
    class function ListsSharedGuid(const ImplementationClass: TClass; const InterfaceType: PTypeInfo): Boolean; static;
  end;

implementation

uses
  System.SysUtils,
  System.Rtti;

const
  // Cannot occur in the name of a unit or type.
  KeySeparator = '|';

{ TServiceIdentity }

class function TServiceIdentity.Key(const InterfaceType: PTypeInfo; const Name: string): string;
begin
  // A GUID as text has a fixed length, and the separator ends the qualified name.
  const TypeData = GetTypeData(InterfaceType);
  const GuidText = GUIDToString(TypeData.Guid);
  const TypeName = QualifiedName(InterfaceType);

  Result := Format('%s%s%s%s', [GuidText, TypeName, KeySeparator, Name]);
end;

class function TServiceIdentity.QualifiedName(const InterfaceType: PTypeInfo): string;
begin
  const TypeData = GetTypeData(InterfaceType);
  const UnitName = TypeData.IntfUnitFld.ToString;
  const TypeName = GetTypeName(InterfaceType);
  Result := Format('%s.%s', [UnitName, TypeName]);
end;

class function TServiceIdentity.IsCopiedGuid(const First: PTypeInfo; const Second: PTypeInfo): Boolean;
begin
  Result := HasSharedGuid(First, Second) and not AreSiblings(First, Second);
end;

class function TServiceIdentity.AreSiblings(const First: PTypeInfo; const Second: PTypeInfo): Boolean;
begin
  const FirstName = QualifiedName(First);
  const SecondName = QualifiedName(Second);
  Result := HasSharedGuid(First, Second) and IsSameGeneric(FirstName, SecondName);
end;

class function TServiceIdentity.HasSharedGuid(const First: PTypeInfo; const Second: PTypeInfo): Boolean;
begin
  const AreDifferent = (QualifiedName(First) <> QualifiedName(Second));
  Result := AreDifferent and IsSameGuid(First, Second);
end;

class function TServiceIdentity.IsSameGuid(const First: PTypeInfo; const Second: PTypeInfo): Boolean;
begin
  const FirstData = GetTypeData(First);
  const SecondData = GetTypeData(Second);
  const BothHaveGuid = ((ifHasGuid in FirstData.IntfFlags) and
                        (ifHasGuid in SecondData.IntfFlags));

  Result := BothHaveGuid and IsEqualGUID(FirstData.Guid, SecondData.Guid);
end;

class function TServiceIdentity.IsSameGeneric(const FirstName: string; const SecondName: string): Boolean;
begin
  const FirstBracket = FirstName.IndexOf('<');
  const SecondBracket = SecondName.IndexOf('<');
  const BothAreGeneric = ((FirstBracket >= 0) and
                          (SecondBracket >= 0));
  if not BothAreGeneric then
  begin
    Exit(False);
  end;

  const FirstGeneric = FirstName.Substring(0, FirstBracket);
  const SecondGeneric = SecondName.Substring(0, SecondBracket);
  Result := (FirstGeneric = SecondGeneric);
end;

{ TClassInterfaces }

class function TClassInterfaces.Lists(const ImplementationClass: TClass; const InterfaceType: PTypeInfo): Boolean;
begin
  const WantedKey = TServiceIdentity.Key(InterfaceType, '');

  for var Listed in ListedBy(ImplementationClass) do
  begin
    const IsWanted = (TServiceIdentity.Key(Listed, '') = WantedKey);
    if IsWanted then
    begin
      Exit(True);
    end;
  end;

  Result := False;
end;

class function TClassInterfaces.TryFindSharedGuid(const ImplementationClass: TClass; out First: PTypeInfo; out Second: PTypeInfo): Boolean;
begin
  First  := nil;
  Second := nil;

  const Listed = ListedBy(ImplementationClass);
  for var Index: Integer := 0 to High(Listed) do
  begin
    for var OtherIndex: Integer := Index + 1 to High(Listed) do
    begin
      const HasSharedGuid = TServiceIdentity.HasSharedGuid(Listed[Index], Listed[OtherIndex]);
      if HasSharedGuid then
      begin
        First  := Listed[Index];
        Second := Listed[OtherIndex];
        Exit(True);
      end;
    end;
  end;

  Result := False;
end;

class function TClassInterfaces.ListsSharedGuid(const ImplementationClass: TClass; const InterfaceType: PTypeInfo): Boolean;
begin
  // Reading the class through RTTI is slow, so the cheap checks come first.
  const TypeName = GetTypeName(InterfaceType);
  const TypeData = GetTypeData(InterfaceType);
  const CanBeShared = (TypeName.Contains('<') or
                       (CountEntries(ImplementationClass, TypeData.Guid) > 1));
  if not CanBeShared then
  begin
    Exit(False);
  end;

  for var Listed in ListedBy(ImplementationClass) do
  begin
    const HasSharedGuid = TServiceIdentity.HasSharedGuid(InterfaceType, Listed);
    if HasSharedGuid then
    begin
      Exit(True);
    end;
  end;

  Result := False;
end;

class function TClassInterfaces.CountEntries(const ImplementationClass: TClass; const Guid: TGUID): Integer;
begin
  Result := 0;
  var CurrentClass := ImplementationClass;
  while Assigned(CurrentClass) do
  begin
    const Table = CurrentClass.GetInterfaceTable;
    if Assigned(Table) then
    begin
      for var Index := 0 to Table.EntryCount - 1 do
      begin
        const IsWanted = IsEqualGUID(Table.Entries[Index].IID, Guid);
        if IsWanted then
        begin
          Inc(Result);
        end;
      end;
    end;
    CurrentClass := CurrentClass.ClassParent;
  end;
end;

class function TClassInterfaces.ListedBy(const ImplementationClass: TClass): TArray<PTypeInfo>;
begin
  Result := nil;

  var Context := TRttiContext.Create;
  try
    var RttiType := Context.GetType(ImplementationClass) as TRttiInstanceType;
    while Assigned(RttiType) do
    begin
      for var Declared in RttiType.GetDeclaredImplementedInterfaces do
      begin
        Result := Result + [Declared.Handle];
      end;
      RttiType := RttiType.BaseType;
    end;
  finally
    Context.Free;
  end;
end;

end.
