unit Collections4D.Container.Validation;

interface

uses
  System.TypInfo,
  Collections4D.Container.Interfaces;

type
  // How services, and the paths from one to the next, read in the messages of the container.
  TServiceDescription = class
  private
    // A name can come from outside; a line break in it would read as a line of its own in a log.
    class function ReplaceControlCharacters(const Name: string): string; static;

  public
    class function Describe(const Registration: IRegistration): string; overload; static;
    class function Describe(const InterfaceType: PTypeInfo; const Name: string): string; overload; static;
    class function JoinPath(const Services: TArray<string>): string; static;
  end;

  TContainerValidation = class
  public
    // Raises EContainerBuild with one line for every problem.
    class function CreateModel(const Registrations: TArray<IRegistration>): IContainerModel; static;
  end;

implementation

uses
  System.SysUtils,
  System.Character,
  System.Rtti,
  System.Generics.Collections,
  Collections4D.Container.Exceptions,
  Collections4D.Container.Identity;

type
  // Where one constructor parameter gets its value from.
  TParameterSupply = record
    Name: string;
    TypeName: string;
    IsInjectable: Boolean;
    // nil when no registration can supply the parameter.
    Supplier: IRegistration;
  end;

  TConstructorCandidate = record
    // nil when the class has no constructor to offer.
    Method: TRttiMethod;
    Parameters: TArray<TParameterSupply>;

    function IsUsable: Boolean;
    function IsBetterThan(const Other: TConstructorCandidate): Boolean;
    // One entry for every parameter that can be supplied.
    function Suppliers: TArray<IRegistration>;
  end;

  // The constructor that is used, or that is reported when none is usable.
  TConstructorChoice = record
    Candidate: TConstructorCandidate;
    IsAmbiguous: Boolean;
    // Set when the search ended at a class whose only Create has no readable signature.
    UnreadableClassName: string;
  end;

  // The choice for every class registration; a factory has none.
  TConstructorChoices = TDictionary<IRegistration, TConstructorChoice>;

  TConstructorSelector = class
  private
    FContext: TRttiContext;
    // By the key of the service.
    FUnnamedServices: TDictionary<string, IRegistration>;

    function FindDeclaringType(const ImplementationClass: TClass): TRttiType;
    function DeclaresUnreadableCreate(const RttiType: TRttiType): Boolean;
    function FindDeclaredConstructors(const RttiType: TRttiType): TArray<TRttiMethod>;
    function Examine(const Method: TRttiMethod): TConstructorCandidate;
    function ExamineParameter(const Parameter: TRttiParameter): TParameterSupply;
    function FindSupplier(const ParameterType: TRttiType): IRegistration;

  public
    // The context must outlive the choices: it owns their methods.
    constructor Create(const Context: TRttiContext; const Registrations: TArray<IRegistration>);
    destructor Destroy; override;

    function Choose(const ImplementationClass: TClass): TConstructorChoice;
  end;

  // The problems of one build, in order of discovery and without repeats.
  TBuildProblems = class
  private
    FLines: TList<string>;

  public
    constructor Create;
    destructor Destroy; override;

    procedure Add(const Line: string);
    procedure RaiseIfAny;
  end;

  // The services from the start of a walk to the one that is being examined.
  TDependencyPath = class
  private
    FSteps: TList<IRegistration>;

  public
    constructor Create;
    destructor Destroy; override;

    procedure Push(const Registration: IRegistration);
    procedure Pop;
    function IndexOf(const Registration: IRegistration): Integer;
    // The steps from FirstStep on, followed by the given service.
    function Describe(const FirstStep: Integer; const LastService: string): string; overload;
    function Describe(const FirstStep: Integer; const LastService: IRegistration): string; overload;
  end;

  // Finds missing dependencies, unusable constructors and cycles; examines every registration once.
  TDependencyCheck = class
  private
    FChoices: TConstructorChoices;
    FProblems: TBuildProblems;
    FPath: TDependencyPath;
    FExamined: TDictionary<IRegistration, Boolean>;

    procedure Visit(const Registration: IRegistration);
    procedure Examine(const Registration: IRegistration; const Choice: TConstructorChoice);
    procedure CheckParameter(const Registration: IRegistration; const Method: TRttiMethod; const Parameter: TParameterSupply);

  public
    constructor Create(const Choices: TConstructorChoices; const Problems: TBuildProblems);
    destructor Destroy; override;

    procedure Run(const Registrations: TArray<IRegistration>);
  end;

  // Finds the scoped services that a singleton reaches directly or through transients.
  TScopeCheck = class
  private
    FChoices: TConstructorChoices;
    FProblems: TBuildProblems;
    FPath: TDependencyPath;
    FSeen: TDictionary<IRegistration, Boolean>;

    procedure Follow(const Registration: IRegistration; const Choice: TConstructorChoice);
    procedure Inspect(const Dependency: IRegistration);

  public
    constructor Create(const Choices: TConstructorChoices; const Problems: TBuildProblems);
    destructor Destroy; override;

    procedure Run(const Registrations: TArray<IRegistration>);
  end;

  TConstructionPlan = class(TInterfacedObject, IConstructionPlan)
  private
    FImplementationClass: TClass;
    FConstructorMethod: TRttiMethod;
    FDependencies: TArray<IRegistration>;

  public
    constructor Create(const ImplementationClass: TClass; const ConstructorMethod: TRttiMethod; const Dependencies: TArray<IRegistration>);

    function GetImplementationClass: TClass;
    function GetConstructorMethod: TRttiMethod;
    function GetDependencies: TArray<IRegistration>;
  end;

  TContainerModel = class(TInterfacedObject, IContainerModel)
  private
    FContext: TRttiContext;
    FRegistrations: TArray<IRegistration>;
    FPlans: TDictionary<IRegistration, IConstructionPlan>;

    procedure ChooseConstructors(const Choices: TConstructorChoices);
    procedure Validate(const Choices: TConstructorChoices);
    procedure CreatePlans(const Choices: TConstructorChoices);

  public
    constructor Create(const Registrations: TArray<IRegistration>);
    destructor Destroy; override;

    function GetRegistrations: TArray<IRegistration>;
    function TryGetPlan(const Registration: IRegistration; out Plan: IConstructionPlan): Boolean;
  end;

{ TServiceDescription }

class function TServiceDescription.Describe(const Registration: IRegistration): string;
begin
  Result := Describe(Registration.InterfaceType, Registration.Name);
end;

class function TServiceDescription.Describe(const InterfaceType: PTypeInfo; const Name: string): string;
begin
  Result := GetTypeName(InterfaceType);

  const IsNamed = (not Name.IsEmpty);
  if IsNamed then
  begin
    const ReadableName = ReplaceControlCharacters(Name);
    Result := Format('%s("%s")', [Result, ReadableName]);
  end;
end;

class function TServiceDescription.ReplaceControlCharacters(const Name: string): string;
const
  Replacement = '?';
begin
  Result := Name;
  for var Index := 1 to Length(Name) do
  begin
    const Category = Name[Index].GetUnicodeCategory;
    const IsReadable = not (Category in [TUnicodeCategory.ucControl, TUnicodeCategory.ucFormat, TUnicodeCategory.ucLineSeparator, TUnicodeCategory.ucParagraphSeparator]);
    if not IsReadable then
    begin
      Result[Index] := Replacement;
    end;
  end;
end;

class function TServiceDescription.JoinPath(const Services: TArray<string>): string;
begin
  Result := string.Join(' -> ', Services);
end;

{ TContainerValidation }

class function TContainerValidation.CreateModel(const Registrations: TArray<IRegistration>): IContainerModel;
begin
  Result := TContainerModel.Create(Registrations);
end;

{ TConstructorCandidate }

function TConstructorCandidate.IsUsable: Boolean;
begin
  for var Parameter in Parameters do
  begin
    if not Assigned(Parameter.Supplier) then
    begin
      Exit(False);
    end;
  end;

  Result := Assigned(Method);
end;

function TConstructorCandidate.IsBetterThan(const Other: TConstructorCandidate): Boolean;
begin
  if not Assigned(Other.Method) then
  begin
    Exit(True);
  end;

  const Usable = IsUsable;
  const UsabilityDiffers = (Usable <> Other.IsUsable);
  if UsabilityDiffers then
  begin
    Exit(Usable);
  end;

  Result := (Length(Parameters) > Length(Other.Parameters));
end;

function TConstructorCandidate.Suppliers: TArray<IRegistration>;
begin
  Result := nil;
  for var Parameter in Parameters do
  begin
    if Assigned(Parameter.Supplier) then
    begin
      Result := Result + [Parameter.Supplier];
    end;
  end;
end;

{ TConstructorSelector }

constructor TConstructorSelector.Create(const Context: TRttiContext; const Registrations: TArray<IRegistration>);
begin
  inherited Create;
  FContext         := Context;
  FUnnamedServices := TDictionary<string, IRegistration>.Create;

  for var Registration in Registrations do
  begin
    const IsUnnamed = Registration.Name.IsEmpty;
    if IsUnnamed then
    begin
      const Key = TServiceIdentity.Key(Registration.InterfaceType, '');
      FUnnamedServices.AddOrSetValue(Key, Registration);
    end;
  end;
end;

destructor TConstructorSelector.Destroy;
begin
  FUnnamedServices.Free;
  inherited Destroy;
end;

function TConstructorSelector.Choose(const ImplementationClass: TClass): TConstructorChoice;
begin
  Result := Default(TConstructorChoice);

  const DeclaringType = FindDeclaringType(ImplementationClass);
  if not Assigned(DeclaringType) then
  begin
    Exit;
  end;

  const Constructors = FindDeclaredConstructors(DeclaringType);
  if Constructors = nil then
  begin
    Result.UnreadableClassName := DeclaringType.Name;
    Exit;
  end;

  for var Method in Constructors do
  begin
    const Candidate = Examine(Method);
    if Candidate.IsBetterThan(Result.Candidate) then
    begin
      Result.Candidate   := Candidate;
      Result.IsAmbiguous := False;
    end
    else
    begin
      const IsTie = (Candidate.IsUsable and
                     Result.Candidate.IsUsable and
                     (Length(Candidate.Parameters) = Length(Result.Candidate.Parameters)));
      Result.IsAmbiguous := (Result.IsAmbiguous or IsTie);
    end;
  end;
end;

function TConstructorSelector.FindDeclaringType(const ImplementationClass: TClass): TRttiType;
begin
  Result := FContext.GetType(ImplementationClass);

  while Assigned(Result) and (FindDeclaredConstructors(Result) = nil) and not DeclaresUnreadableCreate(Result) do
  begin
    Result := Result.BaseType;
  end;
end;

function TConstructorSelector.DeclaresUnreadableCreate(const RttiType: TRttiType): Boolean;
begin
  // A parameter without type information leaves only the name: RTTI does not even say it is a constructor.
  for var Method in RttiType.GetDeclaredMethods do
  begin
    const IsUnreadableCreate = (SameText(Method.Name, 'Create') and
                                not Method.HasExtendedInfo and
                                (Method.Visibility in [mvPublic, mvPublished]));
    if IsUnreadableCreate then
    begin
      Exit(True);
    end;
  end;

  Result := False;
end;

function TConstructorSelector.FindDeclaredConstructors(const RttiType: TRttiType): TArray<TRttiMethod>;
begin
  Result := nil;
  for var Method in RttiType.GetDeclaredMethods do
  begin
    const IsCandidate = (Method.IsConstructor and
                         (Method.MethodKind <> mkClassConstructor) and
                         (Method.Visibility in [mvPublic, mvPublished]));
    if IsCandidate then
    begin
      Result := Result + [Method];
    end;
  end;
end;

function TConstructorSelector.Examine(const Method: TRttiMethod): TConstructorCandidate;
begin
  Result.Method     := Method;
  Result.Parameters := nil;

  for var Parameter in Method.GetParameters do
  begin
    const Supply = ExamineParameter(Parameter);
    Result.Parameters := Result.Parameters + [Supply];
  end;
end;

function TConstructorSelector.ExamineParameter(const Parameter: TRttiParameter): TParameterSupply;
begin
  // nil for an untyped parameter.
  const ParameterType = Parameter.ParamType;

  Result.Name         := Parameter.Name;
  Result.TypeName     := UntypedParameterName;
  Result.IsInjectable := False;
  Result.Supplier     := nil;

  if not Assigned(ParameterType) then
  begin
    Exit;
  end;

  Result.TypeName     := ParameterType.Name;
  Result.IsInjectable := ((ParameterType.TypeKind = tkInterface) and
                          (Parameter.Flags * [pfVar, pfOut, pfArray] = []));
  if Result.IsInjectable then
  begin
    Result.Supplier := FindSupplier(ParameterType);
  end;
end;

function TConstructorSelector.FindSupplier(const ParameterType: TRttiType): IRegistration;
begin
  Result := nil;

  const TypeData = GetTypeData(ParameterType.Handle);
  const HasGuid = (ifHasGuid in TypeData.IntfFlags);
  if HasGuid then
  begin
    const Key = TServiceIdentity.Key(ParameterType.Handle, '');
    FUnnamedServices.TryGetValue(Key, Result);
  end;
end;

{ TBuildProblems }

constructor TBuildProblems.Create;
begin
  inherited Create;
  FLines := TList<string>.Create;
end;

destructor TBuildProblems.Destroy;
begin
  FLines.Free;
  inherited Destroy;
end;

procedure TBuildProblems.Add(const Line: string);
begin
  if not FLines.Contains(Line) then
  begin
    FLines.Add(Line);
  end;
end;

procedure TBuildProblems.RaiseIfAny;
begin
  const HasProblems = (FLines.Count > 0);
  if HasProblems then
  begin
    const Lines = FLines.ToArray;
    const Text = string.Join(sLineBreak, Lines);
    raise EContainerBuild.Create(Text);
  end;
end;

{ TDependencyPath }

constructor TDependencyPath.Create;
begin
  inherited Create;
  FSteps := TList<IRegistration>.Create;
end;

destructor TDependencyPath.Destroy;
begin
  FSteps.Free;
  inherited Destroy;
end;

procedure TDependencyPath.Push(const Registration: IRegistration);
begin
  FSteps.Add(Registration);
end;

procedure TDependencyPath.Pop;
begin
  FSteps.Delete(FSteps.Count - 1);
end;

function TDependencyPath.IndexOf(const Registration: IRegistration): Integer;
begin
  Result := Integer(FSteps.IndexOf(Registration));
end;

function TDependencyPath.Describe(const FirstStep: Integer; const LastService: string): string;
begin
  var Services: TArray<string> := nil;
  for var Index: Integer := FirstStep to Integer(FSteps.Count) - 1 do
  begin
    const Service = TServiceDescription.Describe(FSteps[Index]);
    Services := Services + [Service];
  end;
  Services := Services + [LastService];

  Result := TServiceDescription.JoinPath(Services);
end;

function TDependencyPath.Describe(const FirstStep: Integer; const LastService: IRegistration): string;
begin
  const LastDescription = TServiceDescription.Describe(LastService);
  Result := Describe(FirstStep, LastDescription);
end;

{ TDependencyCheck }

constructor TDependencyCheck.Create(const Choices: TConstructorChoices; const Problems: TBuildProblems);
begin
  inherited Create;
  FChoices  := Choices;
  FProblems := Problems;
  FPath     := TDependencyPath.Create;
  FExamined := TDictionary<IRegistration, Boolean>.Create;
end;

destructor TDependencyCheck.Destroy;
begin
  FExamined.Free;
  FPath.Free;
  inherited Destroy;
end;

procedure TDependencyCheck.Run(const Registrations: TArray<IRegistration>);
begin
  for var Registration in Registrations do
  begin
    Visit(Registration);
  end;
end;

procedure TDependencyCheck.Visit(const Registration: IRegistration);
begin
  const CycleStart = FPath.IndexOf(Registration);
  const ClosesCycle = (CycleStart >= 0);
  if ClosesCycle then
  begin
    const Cycle = FPath.Describe(CycleStart, Registration);
    const Line = Format(CircularDependencyMessage, [Cycle]);
    FProblems.Add(Line);
    Exit;
  end;

  if FExamined.ContainsKey(Registration) then
  begin
    Exit;
  end;
  FExamined.Add(Registration, True);

  var Choice: TConstructorChoice;
  if FChoices.TryGetValue(Registration, Choice) then
  begin
    Examine(Registration, Choice);
  end;
end;

procedure TDependencyCheck.Examine(const Registration: IRegistration; const Choice: TConstructorChoice);
begin
  const ImplementationName = Registration.ImplementationClass.ClassName;
  const IsUnreadable = (not Choice.UnreadableClassName.IsEmpty);
  if IsUnreadable then
  begin
    const Line = Format(ConstructorWithoutTypeInfoMessage, [Choice.UnreadableClassName]);
    FProblems.Add(Line);
    Exit;
  end;

  const Method = Choice.Candidate.Method;
  if not Assigned(Method) then
  begin
    const Line = Format(NoConstructorMessage, [ImplementationName]);
    FProblems.Add(Line);
    Exit;
  end;

  if Choice.IsAmbiguous then
  begin
    const Line = Format(AmbiguousConstructorsMessage, [ImplementationName]);
    FProblems.Add(Line);
  end;

  FPath.Push(Registration);
  for var Parameter in Choice.Candidate.Parameters do
  begin
    CheckParameter(Registration, Method, Parameter);
  end;
  FPath.Pop;
end;

procedure TDependencyCheck.CheckParameter(const Registration: IRegistration; const Method: TRttiMethod; const Parameter: TParameterSupply);
begin
  if Assigned(Parameter.Supplier) then
  begin
    Visit(Parameter.Supplier);
  end
  else if Parameter.IsInjectable then
  begin
    const MissingPath = FPath.Describe(0, Parameter.TypeName);
    const Line = Format(MissingDependencyMessage, [MissingPath]);
    FProblems.Add(Line);
  end
  else
  begin
    const ImplementationName = Registration.ImplementationClass.ClassName;
    const Line = Format(ParameterNotInterfaceMessage, [ImplementationName, Method.Name, Parameter.Name, Parameter.TypeName]);
    FProblems.Add(Line);
  end;
end;

{ TScopeCheck }

constructor TScopeCheck.Create(const Choices: TConstructorChoices; const Problems: TBuildProblems);
begin
  inherited Create;
  FChoices  := Choices;
  FProblems := Problems;
  FPath     := TDependencyPath.Create;
  FSeen     := TDictionary<IRegistration, Boolean>.Create;
end;

destructor TScopeCheck.Destroy;
begin
  FSeen.Free;
  FPath.Free;
  inherited Destroy;
end;

procedure TScopeCheck.Run(const Registrations: TArray<IRegistration>);
begin
  for var Registration in Registrations do
  begin
    var Choice: TConstructorChoice;
    const IsSingletonClass = ((Registration.Lifetime = TLifetime.Singleton) and
                              FChoices.TryGetValue(Registration, Choice));
    if IsSingletonClass then
    begin
      FSeen.Clear;
      Follow(Registration, Choice);
    end;
  end;
end;

procedure TScopeCheck.Follow(const Registration: IRegistration; const Choice: TConstructorChoice);
begin
  FPath.Push(Registration);
  for var Dependency in Choice.Candidate.Suppliers do
  begin
    // Seen services are skipped: one line per scoped service, and a cycle ends.
    if not FSeen.ContainsKey(Dependency) then
    begin
      FSeen.Add(Dependency, True);
      Inspect(Dependency);
    end;
  end;
  FPath.Pop;
end;

procedure TScopeCheck.Inspect(const Dependency: IRegistration);
begin
  // Another singleton is checked on its own, and a factory has no choice to follow.
  var Choice: TConstructorChoice;
  const IsScoped = (Dependency.Lifetime = TLifetime.Scoped);
  const IsTransientClass = ((Dependency.Lifetime = TLifetime.Transient) and
                            FChoices.TryGetValue(Dependency, Choice));
  if IsScoped then
  begin
    const ScopedPath = FPath.Describe(0, Dependency);
    const Line = Format(ScopedInSingletonMessage, [ScopedPath]);
    FProblems.Add(Line);
  end
  else if IsTransientClass then
  begin
    Follow(Dependency, Choice);
  end;
end;

{ TConstructionPlan }

constructor TConstructionPlan.Create(const ImplementationClass: TClass; const ConstructorMethod: TRttiMethod; const Dependencies: TArray<IRegistration>);
begin
  inherited Create;
  FImplementationClass := ImplementationClass;
  FConstructorMethod   := ConstructorMethod;
  FDependencies        := Dependencies;
end;

function TConstructionPlan.GetImplementationClass: TClass;
begin
  Result := FImplementationClass;
end;

function TConstructionPlan.GetConstructorMethod: TRttiMethod;
begin
  Result := FConstructorMethod;
end;

function TConstructionPlan.GetDependencies: TArray<IRegistration>;
begin
  Result := Copy(FDependencies);
end;

{ TContainerModel }

constructor TContainerModel.Create(const Registrations: TArray<IRegistration>);
begin
  inherited Create;
  FContext       := TRttiContext.Create;
  FRegistrations := Registrations;
  FPlans         := TDictionary<IRegistration, IConstructionPlan>.Create;

  const Choices = TConstructorChoices.Create;
  try
    ChooseConstructors(Choices);
    Validate(Choices);
    CreatePlans(Choices);
  finally
    Choices.Free;
  end;
end;

destructor TContainerModel.Destroy;
begin
  FPlans.Free;
  FContext.Free;
  inherited Destroy;
end;

procedure TContainerModel.ChooseConstructors(const Choices: TConstructorChoices);
begin
  const Selector = TConstructorSelector.Create(FContext, FRegistrations);
  try
    for var Registration in FRegistrations do
    begin
      const IsClass = Assigned(Registration.ImplementationClass);
      if IsClass then
      begin
        const Choice = Selector.Choose(Registration.ImplementationClass);
        Choices.Add(Registration, Choice);
      end;
    end;
  finally
    Selector.Free;
  end;
end;

procedure TContainerModel.Validate(const Choices: TConstructorChoices);
begin
  var DependencyCheck: TDependencyCheck := nil;
  var ScopeCheck: TScopeCheck := nil;
  const Problems = TBuildProblems.Create;
  try
    DependencyCheck := TDependencyCheck.Create(Choices, Problems);
    DependencyCheck.Run(FRegistrations);

    ScopeCheck := TScopeCheck.Create(Choices, Problems);
    ScopeCheck.Run(FRegistrations);

    Problems.RaiseIfAny;
  finally
    ScopeCheck.Free;
    DependencyCheck.Free;
    Problems.Free;
  end;
end;

procedure TContainerModel.CreatePlans(const Choices: TConstructorChoices);
begin
  for var Pair in Choices do
  begin
    const Candidate = Pair.Value.Candidate;
    const Plan: IConstructionPlan = TConstructionPlan.Create(Pair.Key.ImplementationClass, Candidate.Method, Candidate.Suppliers);
    FPlans.Add(Pair.Key, Plan);
  end;
end;

function TContainerModel.GetRegistrations: TArray<IRegistration>;
begin
  Result := Copy(FRegistrations);
end;

function TContainerModel.TryGetPlan(const Registration: IRegistration; out Plan: IConstructionPlan): Boolean;
begin
  Result := FPlans.TryGetValue(Registration, Plan);
end;

end.
