unit Collections4D.Container.Identity;

interface

uses
  System.TypInfo;

type
  // Which interface is which. All instantiations of a generic interface share one GUID, so the GUID
  // alone does not tell interfaces apart; the type name, which includes the type arguments, does.
  TServiceIdentity = class
  private
    class function IsSameGuid(const First: PTypeInfo; const Second: PTypeInfo): Boolean; static;
    class function IsSameGeneric(const FirstName: string; const SecondName: string): Boolean; static;

  public
    // The key of a service. The interface must have a GUID.
    class function Key(const InterfaceType: PTypeInfo; const Name: string): string; static;
    // True for two interfaces that have one GUID without being instantiations of one generic interface.
    class function IsCopiedGuid(const First: PTypeInfo; const Second: PTypeInfo): Boolean; static;
    // True for two instantiations of one generic interface, which a lookup by GUID cannot tell apart.
    class function AreSiblings(const First: PTypeInfo; const Second: PTypeInfo): Boolean; static;
  end;

  // The interfaces that a class and its ancestors list; the ancestors of a listed interface are not part of them.
  TClassInterfaces = class
  private
    class function ListedBy(const ImplementationClass: TClass): TArray<PTypeInfo>; static;

  public
    class function Lists(const ImplementationClass: TClass; const InterfaceType: PTypeInfo): Boolean; static;
    // True when the class lists two instantiations of one generic interface; returns the first such pair.
    class function TryFindSiblings(const ImplementationClass: TClass; out First: PTypeInfo; out Second: PTypeInfo): Boolean; static;
    // True when the class lists another instantiation of the generic interface that InterfaceType is one of.
    class function ListsSibling(const ImplementationClass: TClass; const InterfaceType: PTypeInfo): Boolean; static;
  end;

implementation

uses
  System.SysUtils,
  System.Rtti;

const
  // Cannot occur in a type name.
  KeySeparator = '|';

{ TServiceIdentity }

class function TServiceIdentity.Key(const InterfaceType: PTypeInfo; const Name: string): string;
begin
  // A GUID as text has a fixed length, and the separator ends the type name.
  const TypeData = GetTypeData(InterfaceType);
  const GuidText = GUIDToString(TypeData.Guid);
  const TypeName = GetTypeName(InterfaceType);

  Result := Format('%s%s%s%s', [GuidText, TypeName, KeySeparator, Name]);
end;

class function TServiceIdentity.IsCopiedGuid(const First: PTypeInfo; const Second: PTypeInfo): Boolean;
begin
  const FirstName = GetTypeName(First);
  const SecondName = GetTypeName(Second);
  const AreDifferent = (FirstName <> SecondName);

  Result := AreDifferent and IsSameGuid(First, Second) and not IsSameGeneric(FirstName, SecondName);
end;

class function TServiceIdentity.AreSiblings(const First: PTypeInfo; const Second: PTypeInfo): Boolean;
begin
  const FirstName = GetTypeName(First);
  const SecondName = GetTypeName(Second);
  const AreDifferent = (FirstName <> SecondName);

  Result := AreDifferent and IsSameGuid(First, Second) and IsSameGeneric(FirstName, SecondName);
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

class function TClassInterfaces.TryFindSiblings(const ImplementationClass: TClass; out First: PTypeInfo; out Second: PTypeInfo): Boolean;
begin
  First  := nil;
  Second := nil;

  const Listed = ListedBy(ImplementationClass);
  for var Index: Integer := 0 to High(Listed) do
  begin
    for var OtherIndex: Integer := Index + 1 to High(Listed) do
    begin
      const AreSiblings = TServiceIdentity.AreSiblings(Listed[Index], Listed[OtherIndex]);
      if AreSiblings then
      begin
        First  := Listed[Index];
        Second := Listed[OtherIndex];
        Exit(True);
      end;
    end;
  end;

  Result := False;
end;

class function TClassInterfaces.ListsSibling(const ImplementationClass: TClass; const InterfaceType: PTypeInfo): Boolean;
begin
  // Only a generic interface has siblings; this saves reading the class for every other one.
  const TypeName = GetTypeName(InterfaceType);
  const IsGeneric = TypeName.Contains('<');
  if not IsGeneric then
  begin
    Exit(False);
  end;

  for var Listed in ListedBy(ImplementationClass) do
  begin
    const IsSibling = TServiceIdentity.AreSiblings(InterfaceType, Listed);
    if IsSibling then
    begin
      Exit(True);
    end;
  end;

  Result := False;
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
