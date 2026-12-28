unit Collections4D.DefaultEqualityComparer.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Collections4D.DefaultEqualityComparer')]
  TDefaultEqualityComparerTests = class
  private
    procedure CheckValues<T>(const Value: T; const Copied: T; const Other: T);

  public
    [Test]
    procedure Default_PerType_AgreesOnEqualValues;
    [Test]
    procedure Default_RecordWithOperators_UsesThem;
    [Test]
    procedure Default_ObjectWithEquals_UsesIt;
    [Test]
    procedure Default_NaN_EqualsItself;
    [Test]
    procedure Default_NegativeZero_EqualsZero;
    [Test]
    procedure Resolve_OwnComparer_ReturnsIt;
  end;

implementation

uses
  System.SysUtils,
  System.TypInfo,
  System.Generics.Defaults,
  Collections4D.DefaultEqualityComparer;

type
  TPoint = record
    Row: Integer;
    Column: Integer;

    constructor Create(const Row: Integer; const Column: Integer);
  end;

  // Only the name counts.
  TNamedValue = record
    Name: string;
    Remark: Integer;

    constructor Create(const Name: string; const Remark: Integer);

    class operator Equal(const Left: TNamedValue; const Right: TNamedValue): Boolean;
    function GetHashCode: Integer;
  end;

  TAlwaysEqual = class
  public
    function Equals(Other: TObject): Boolean; override;
    function GetHashCode: Integer; override;
  end;

  TColor = (Red, Green, Blue);
  TColors = set of TColor;

{ TPoint }

constructor TPoint.Create(const Row: Integer; const Column: Integer);
begin
  Self.Row    := Row;
  Self.Column := Column;
end;

{ TNamedValue }

constructor TNamedValue.Create(const Name: string; const Remark: Integer);
begin
  Self.Name   := Name;
  Self.Remark := Remark;
end;

class operator TNamedValue.Equal(const Left: TNamedValue; const Right: TNamedValue): Boolean;
begin
  Result := (Left.Name = Right.Name);
end;

function TNamedValue.GetHashCode: Integer;
begin
  Result := Length(Name);
end;

{ TAlwaysEqual }

function TAlwaysEqual.Equals(Other: TObject): Boolean;
begin
  Result := True;
end;

function TAlwaysEqual.GetHashCode: Integer;
begin
  Result := 0;
end;

{ TDefaultEqualityComparerTests }

procedure TDefaultEqualityComparerTests.CheckValues<T>(const Value: T; const Copied: T; const Other: T);
begin
  const Comparer = TDefaultEqualityComparer<T>.Resolve(nil);

  Assert.IsTrue(Comparer.Equals(Value, Copied));
  Assert.IsFalse(Comparer.Equals(Value, Other));
  Assert.AreEqual(Comparer.GetHashCode(Value), Comparer.GetHashCode(Copied));
  Assert.AreNotEqual(Comparer.GetHashCode(Value), Comparer.GetHashCode(Other));
end;

procedure TDefaultEqualityComparerTests.Default_PerType_AgreesOnEqualValues;
begin
  var Built := 'ab';
  UniqueString(Built);
  const Identifier = TGUID.NewGuid;

  CheckValues<string>('ab', Built, 'ba');
  CheckValues<string>('', '', 'a');
  CheckValues<RawByteString>('ab', RawByteString(Built), 'ba');
  CheckValues<Char>('a', 'a', 'b');
  CheckValues<Byte>(1, 1, 2);
  CheckValues<Integer>(1, 1, 2);
  CheckValues<Int64>(Int64(1) shl 40, Int64(1) shl 40, 0);
  CheckValues<Boolean>(True, True, False);
  CheckValues<TColor>(TColor.Red, TColor.Red, TColor.Blue);
  CheckValues<TColors>([TColor.Red], [TColor.Red], [TColor.Red, TColor.Blue]);
  CheckValues<Single>(1.5, 1.5, 2.5);
  CheckValues<Double>(1.5, 1.5, 2.5);
  CheckValues<Extended>(1.5, 1.5, 2.5);
  CheckValues<Currency>(1.5, 1.5, 2.5);
  CheckValues<TPoint>(TPoint.Create(1, 2), TPoint.Create(1, 2), TPoint.Create(2, 1));
  CheckValues<TGUID>(Identifier, Identifier, TGUID.Empty);
  CheckValues<TArray<Integer>>([1, 2], [1, 2], [2, 1]);
end;

procedure TDefaultEqualityComparerTests.Default_RecordWithOperators_UsesThem;
begin
  const First = TNamedValue.Create('one', 1);
  const SameName = TNamedValue.Create('one', 2);
  const Other = TNamedValue.Create('three', 1);

  // The RTL only looks at the operators of a record after a program asks for it like this.
  GetRecCompareAddrs := GetRecordCompareAddrs;
  try
    CheckValues<TNamedValue>(First, SameName, Other);
  finally
    GetRecCompareAddrs := nil;
  end;
end;

procedure TDefaultEqualityComparerTests.Default_ObjectWithEquals_UsesIt;
begin
  const Comparer = TDefaultEqualityComparer<TAlwaysEqual>.Resolve(nil);
  const Left = TAlwaysEqual.Create;
  const Right = TAlwaysEqual.Create;
  try
    Assert.IsTrue(Comparer.Equals(Left, Right));
    Assert.AreEqual(0, Comparer.GetHashCode(Left));
  finally
    Left.Free;
    Right.Free;
  end;
end;

procedure TDefaultEqualityComparerTests.Default_NaN_EqualsItself;
begin
  const NotANumber: Double = Double.NaN;

  CheckValues<Double>(NotANumber, NotANumber, 1.5);
  CheckValues<Double>(NotANumber, -NotANumber, 0);
  CheckValues<Extended>(NotANumber, NotANumber, 1.5);
end;

procedure TDefaultEqualityComparerTests.Default_NegativeZero_EqualsZero;
begin
  const Zero: Double = 0;
  const NegativeZero: Double = -Zero;

  CheckValues<Double>(Zero, NegativeZero, 1);
end;

procedure TDefaultEqualityComparerTests.Resolve_OwnComparer_ReturnsIt;
begin
  const Comparer: IEqualityComparer<string> = TIStringComparer.Ordinal;

  Assert.IsTrue(TDefaultEqualityComparer<string>.Resolve(Comparer) = Comparer);
end;

end.
