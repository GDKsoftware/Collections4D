unit Collections4D.Container.TestTypes;

interface

uses
  System.SysUtils;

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

  // The services and classes below do nothing; they form the dependency graphs.
  IConnection = interface
    ['{1A0E5C7D-4B21-4F8A-9C36-0D7B2E94A1F3}']
  end;

  IReport = interface
    ['{2B1F6D8E-5C32-4A9B-8D47-1E8C3FA5B204}']
  end;

  IOrderRepository = interface
    ['{3C2A7E9F-6D43-4BAC-9E58-2F9D40B6C315}']
  end;

  IOrderService = interface
    ['{4D3B8FA0-7E54-4CBD-AF69-30AE51C7D426}']
  end;

  IScreen = interface
    ['{5E4C90B1-8F65-4DCE-B07A-41BF62D8E537}']
  end;

  // Explicit values leave an enumeration without type information.
  TSparseLevel = (Low = 1, High = 5);

  TConnection = class(TInterfacedObject, IConnection);

  TReport = class(TInterfacedObject, IReport)
  public
    constructor Create(const Connection: IConnection);
  end;

  TPlainReport = class(TInterfacedObject, IReport);

  TOrderRepository = class(TInterfacedObject, IOrderRepository)
  public
    constructor Create(const Connection: IConnection);
  end;

  // Gets its constructor from its ancestor.
  TInheritedRepository = class(TOrderRepository);

  TOrderService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Repository: IOrderRepository);
  end;

  TScreen = class(TInterfacedObject, IScreen)
  public
    constructor Create(const Service: IOrderService);
  end;

  // Needs the repository and, besides that, the report which needs the same connection.
  TDiamondService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Repository: IOrderRepository; const Report: IReport);
  end;

  // Reaches the repository directly and through the service.
  TTwoRouteScreen = class(TInterfacedObject, IScreen)
  public
    constructor Create(const Service: IOrderService; const Repository: IOrderRepository);
  end;

  // Closes the cycle IConnection -> IReport -> IConnection together with TReport.
  TReportingConnection = class(TInterfacedObject, IConnection)
  public
    constructor Create(const Report: IReport);
  end;

  // Uses the connection twice.
  TTwiceService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const First: IConnection; const Second: IConnection);
  end;

  TGrowingService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Connection: IConnection); overload;
    constructor Create(const Connection: IConnection; const Report: IReport); overload;
    constructor Create(const Connection: IConnection; const Report: IReport; const Screen: IScreen); overload;
  end;

  TAmbiguousService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Connection: IConnection); overload;
    constructor Create(const Report: IReport); overload;
  end;

  TTextService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Name: string);
  end;

  // Also an IScreen, to register one class twice.
  TTextScreen = class(TTextService, IScreen);

  TVarService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(var Connection: IConnection);
  end;

  TOutService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(out Connection: IConnection);
  end;

  TArrayService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Connections: array of IConnection);
  end;

  TUntypedService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Buffer);
  end;

  TSparseService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Level: TSparseLevel);
  end;

  TInheritedSparseService = class(TSparseService);

  // Has no constructor of its own, only a method whose name starts like one.
  TSparseReportingService = class(TInterfacedObject, IOrderService)
  public
    procedure CreateReport(const Level: TSparseLevel);
  end;

  // One constructor has no type information, the other one can be used.
  TPartlySparseService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Connection: IConnection); overload;
    constructor Create(const Level: TSparseLevel); overload;
  end;

  TWithoutGuidService = class(TInterfacedObject, IOrderService)
  public
    constructor Create(const Other: IWithoutGuid);
  end;

  // The private constructor has RTTI and more parameters than the public one.
  {$RTTI EXPLICIT METHODS([vcPrivate, vcProtected, vcPublic, vcPublished])}
  THiddenConstructorService = class(TInterfacedObject, IOrderService)
  private
    constructor CreateHidden(const Connection: IConnection; const Report: IReport);

  public
    constructor Create(const Connection: IConnection);

    class function NewHidden: IOrderService;
  end;

const
  DefaultLeafName    = 'leaf';
  BrittleLeafName    = 'brittle';
  BrittleLeafMessage = 'The leaf broke';
  CustomerContents   = 'customers';
  InvoiceContents    = 'invoices';

type
  // The services and classes below are resolved; most of them report what happens to them.
  EBrokenConstructor = class(Exception);

  // The names of the destroyed objects, in order of destruction. Only for tests on one thread.
  TDestructionLog = class
  private
    class var FEntries: TArray<string>;

  public
    class procedure Add(const Name: string); static;
    class procedure Clear; static;
    class function Text: string; static;
  end;

  ILeaf = interface
    ['{7A1C3E55-92B4-4D0A-8F16-6B3E9C2D4A71}']
    function GetName: string;
    property Name: string read GetName;
  end;

  IBranch = interface
    ['{8B2D4F66-A3C5-4E1B-9027-7C4FAD3E5B82}']
    function GetLeaf: ILeaf;
    property Leaf: ILeaf read GetLeaf;
  end;

  ITrunk = interface
    ['{9C3E5077-B4D6-4F2C-A138-8D50BE4F6C93}']
    function GetBranch: IBranch;
    property Branch: IBranch read GetBranch;
  end;

  // Lists IGreeter before ILeaf, so the reference to the object and the one to ILeaf differ.
  TLeaf = class(TInterfacedObject, IGreeter, ILeaf)
  private
    FName: string;

  public
    constructor Create; overload;

    constructor CreateNamed(const Name: string);

    destructor Destroy; override;

    function Greet: string;
    function GetName: string;
  end;

  TBranch = class(TInterfacedObject, IBranch)
  private
    FLeaf: ILeaf;

  public
    constructor Create(const Leaf: ILeaf);
    destructor Destroy; override;

    function GetLeaf: ILeaf;
  end;

  TTrunk = class(TInterfacedObject, ITrunk)
  private
    FBranch: IBranch;

  public
    constructor Create(const Branch: IBranch);
    destructor Destroy; override;

    function GetBranch: IBranch;
  end;

  // Counts its constructions and takes long enough for other threads to ask for it meanwhile.
  TSlowLeaf = class(TInterfacedObject, ILeaf)
  private
    class var FConstructedCount: Integer;

  public
    class property ConstructedCount: Integer read FConstructedCount;
    class procedure ResetCount; static;

    constructor Create;

    function GetName: string;
  end;

  // Raises EBrokenConstructor as long as FailuresLeft is positive.
  TBrittleLeaf = class(TInterfacedObject, ILeaf)
  private
    class var FFailuresLeft: Integer;

  public
    class property FailuresLeft: Integer read FFailuresLeft write FFailuresLeft;

    constructor Create;
    destructor Destroy; override;

    function GetName: string;
  end;

  // Its second argument can fail after the first one was created.
  TTwoLeafBranch = class(TInterfacedObject, IBranch)
  public
    constructor Create(const Leaf: ILeaf; const Greeter: IGreeter);

    function GetLeaf: ILeaf;
  end;

  // Lists ILeaf but delegates it to a reference that is never set.
  TEmptyDelegatingLeaf = class(TInterfacedObject, ILeaf)
  private
    FLeaf: ILeaf;

  public
    destructor Destroy; override;

    property Leaf: ILeaf read FLeaf implements ILeaf;
  end;

  // What the instantiations of IStore below are a store of.
  TCustomer = class;
  TInvoice = class;

  // All instantiations share this GUID.
  IStore<T> = interface
    ['{D5A0B7C2-1E84-4F39-9B6D-30C7A2F8E514}']
    function Contents: string;
  end;

  IBilling = interface
    ['{E6B1C8D3-2F95-404A-AC7E-41D8B3092625}']
    function Contents: string;
  end;

  TCustomer = class
  end;

  TInvoice = class
  end;

  TCustomerStore = class(TInterfacedObject, IStore<TCustomer>)
  public
    function Contents: string;
  end;

  TInvoiceStore = class(TInterfacedObject, IStore<TInvoice>)
  public
    function Contents: string;
  end;

  // Gets IStore<TInvoice> from its ancestor.
  TInheritedInvoiceStore = class(TInvoiceStore);

  // Lists the instantiation of its ancestor again.
  TRelistingInvoiceStore = class(TInvoiceStore, IStore<TInvoice>);

  // A lookup by GUID cannot tell its two interfaces apart.
  TDoubleStore = class(TInterfacedObject, IStore<TCustomer>, IStore<TInvoice>)
  public
    function CustomerContents: string;
    function InvoiceContents: string;

    function IStore<TCustomer>.Contents = CustomerContents;
    function IStore<TInvoice>.Contents = InvoiceContents;
  end;

  // Adds the second instantiation to the one of its ancestor.
  TExtendedInvoiceStore = class(TInvoiceStore, IStore<TCustomer>);

  TBilling = class(TInterfacedObject, IBilling)
  private
    FContents: string;

  public
    constructor Create(const Customers: IStore<TCustomer>; const Invoices: IStore<TInvoice>);

    function Contents: string;
  end;

  // Has the GUID of IGreeter, as after copying its declaration.
  ICopiedGreeter = interface
    ['{6F1C9B52-3E0A-4C7D-9A41-2B8E5D70C613}']
    function Greet: string;
  end;

  TCopiedGreeter = class(TInterfacedObject, ICopiedGreeter)
  public
    function Greet: string;
  end;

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

{ TReport }

constructor TReport.Create(const Connection: IConnection);
begin
  inherited Create;
end;

{ TOrderRepository }

constructor TOrderRepository.Create(const Connection: IConnection);
begin
  inherited Create;
end;

{ TOrderService }

constructor TOrderService.Create(const Repository: IOrderRepository);
begin
  inherited Create;
end;

{ TScreen }

constructor TScreen.Create(const Service: IOrderService);
begin
  inherited Create;
end;

{ TDiamondService }

constructor TDiamondService.Create(const Repository: IOrderRepository; const Report: IReport);
begin
  inherited Create;
end;

{ TTwoRouteScreen }

constructor TTwoRouteScreen.Create(const Service: IOrderService; const Repository: IOrderRepository);
begin
  inherited Create;
end;

{ TReportingConnection }

constructor TReportingConnection.Create(const Report: IReport);
begin
  inherited Create;
end;

{ TTwiceService }

constructor TTwiceService.Create(const First: IConnection; const Second: IConnection);
begin
  inherited Create;
end;

{ TGrowingService }

constructor TGrowingService.Create(const Connection: IConnection);
begin
  inherited Create;
end;

constructor TGrowingService.Create(const Connection: IConnection; const Report: IReport);
begin
  inherited Create;
end;

constructor TGrowingService.Create(const Connection: IConnection; const Report: IReport; const Screen: IScreen);
begin
  inherited Create;
end;

{ TAmbiguousService }

constructor TAmbiguousService.Create(const Connection: IConnection);
begin
  inherited Create;
end;

constructor TAmbiguousService.Create(const Report: IReport);
begin
  inherited Create;
end;

{ TTextService }

constructor TTextService.Create(const Name: string);
begin
  inherited Create;
end;

{ TVarService }

constructor TVarService.Create(var Connection: IConnection);
begin
  inherited Create;
end;

{ TOutService }

constructor TOutService.Create(out Connection: IConnection);
begin
  inherited Create;
  Connection := nil;
end;

{ TArrayService }

constructor TArrayService.Create(const Connections: array of IConnection);
begin
  inherited Create;
end;

{ TUntypedService }

constructor TUntypedService.Create(const Buffer);
begin
  inherited Create;
end;

{ TSparseService }

constructor TSparseService.Create(const Level: TSparseLevel);
begin
  inherited Create;
end;

{ TSparseReportingService }

procedure TSparseReportingService.CreateReport(const Level: TSparseLevel);
begin
end;

{ TPartlySparseService }

constructor TPartlySparseService.Create(const Connection: IConnection);
begin
  inherited Create;
end;

constructor TPartlySparseService.Create(const Level: TSparseLevel);
begin
  inherited Create;
end;

{ TWithoutGuidService }

constructor TWithoutGuidService.Create(const Other: IWithoutGuid);
begin
  inherited Create;
end;

{ THiddenConstructorService }

constructor THiddenConstructorService.Create(const Connection: IConnection);
begin
  inherited Create;
end;

class function THiddenConstructorService.NewHidden: IOrderService;
begin
  Result := THiddenConstructorService.CreateHidden(nil, nil);
end;

constructor THiddenConstructorService.CreateHidden(const Connection: IConnection; const Report: IReport);
begin
  inherited Create;
end;

{ TDestructionLog }

class procedure TDestructionLog.Add(const Name: string);
begin
  FEntries := FEntries + [Name];
end;

class procedure TDestructionLog.Clear;
begin
  FEntries := nil;
end;

class function TDestructionLog.Text: string;
begin
  Result := string.Join(',', FEntries);
end;

{ TLeaf }

constructor TLeaf.Create;
begin
  CreateNamed(DefaultLeafName);
end;

constructor TLeaf.CreateNamed(const Name: string);
begin
  inherited Create;
  FName := Name;
end;

destructor TLeaf.Destroy;
begin
  TDestructionLog.Add(FName);
  inherited Destroy;
end;

function TLeaf.Greet: string;
begin
  Result := 'Rustle';
end;

function TLeaf.GetName: string;
begin
  Result := FName;
end;

{ TBranch }

constructor TBranch.Create(const Leaf: ILeaf);
begin
  inherited Create;
  FLeaf := Leaf;
end;

destructor TBranch.Destroy;
begin
  TDestructionLog.Add('branch');
  inherited Destroy;
end;

function TBranch.GetLeaf: ILeaf;
begin
  Result := FLeaf;
end;

{ TTrunk }

constructor TTrunk.Create(const Branch: IBranch);
begin
  inherited Create;
  FBranch := Branch;
end;

destructor TTrunk.Destroy;
begin
  TDestructionLog.Add('trunk');
  inherited Destroy;
end;

function TTrunk.GetBranch: IBranch;
begin
  Result := FBranch;
end;

{ TSlowLeaf }

class procedure TSlowLeaf.ResetCount;
begin
  FConstructedCount := 0;
end;

constructor TSlowLeaf.Create;
begin
  inherited Create;
  AtomicIncrement(FConstructedCount);
  Sleep(20);
end;

function TSlowLeaf.GetName: string;
begin
  Result := 'slow';
end;

{ TBrittleLeaf }

constructor TBrittleLeaf.Create;
begin
  inherited Create;

  const MustFail = (FFailuresLeft > 0);
  if MustFail then
  begin
    Dec(FFailuresLeft);
    raise EBrokenConstructor.Create(BrittleLeafMessage);
  end;
end;

destructor TBrittleLeaf.Destroy;
begin
  TDestructionLog.Add(BrittleLeafName);
  inherited Destroy;
end;

function TBrittleLeaf.GetName: string;
begin
  Result := BrittleLeafName;
end;

{ TTwoLeafBranch }

constructor TTwoLeafBranch.Create(const Leaf: ILeaf; const Greeter: IGreeter);
begin
  inherited Create;
end;

function TTwoLeafBranch.GetLeaf: ILeaf;
begin
  Result := nil;
end;

{ TEmptyDelegatingLeaf }

destructor TEmptyDelegatingLeaf.Destroy;
begin
  TDestructionLog.Add('delegating');
  inherited Destroy;
end;

{ TCustomerStore }

function TCustomerStore.Contents: string;
begin
  Result := CustomerContents;
end;

{ TInvoiceStore }

function TInvoiceStore.Contents: string;
begin
  Result := InvoiceContents;
end;

{ TDoubleStore }

function TDoubleStore.CustomerContents: string;
begin
  Result := CustomerContents;
end;

function TDoubleStore.InvoiceContents: string;
begin
  Result := InvoiceContents;
end;

{ TBilling }

constructor TBilling.Create(const Customers: IStore<TCustomer>; const Invoices: IStore<TInvoice>);
begin
  inherited Create;
  FContents := Format('%s,%s', [Customers.Contents, Invoices.Contents]);
end;

function TBilling.Contents: string;
begin
  Result := FContents;
end;

{ TCopiedGreeter }

function TCopiedGreeter.Greet: string;
begin
  Result := 'Hi';
end;

end.
