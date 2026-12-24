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

  // The services and classes below are only looked at when a container is built.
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

end.
