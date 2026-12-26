unit Collections4D.IdentityComparer.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Collections4D.IdentityComparer')]
  TIdentityComparerTests = class
  public
    [Test]
    procedure Equals_EqualObjects_ComparesReferences;
    [Test]
    procedure Equals_BuiltString_ComparesContent;
    [Test]
    procedure Equals_NaN_EqualsItself;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Defaults,
  Collections4D.IdentityComparer;

type
  TAlwaysEqual = class
  public
    function Equals(Other: TObject): Boolean; override;
    function GetHashCode: Integer; override;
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

{ TIdentityComparerTests }

procedure TIdentityComparerTests.Equals_EqualObjects_ComparesReferences;
begin
  const Comparer: IEqualityComparer<TAlwaysEqual> = TIdentityComparer<TAlwaysEqual>.Create;
  const Left = TAlwaysEqual.Create;
  const Right = TAlwaysEqual.Create;
  try
    Assert.IsTrue(Comparer.Equals(Left, Left));
    Assert.IsFalse(Comparer.Equals(Left, Right));
    Assert.AreEqual(Comparer.GetHashCode(Left), Comparer.GetHashCode(Left));
  finally
    Left.Free;
    Right.Free;
  end;
end;

procedure TIdentityComparerTests.Equals_BuiltString_ComparesContent;
begin
  const Comparer: IEqualityComparer<string> = TIdentityComparer<string>.Create;
  var Built := 'ab';
  UniqueString(Built);

  Assert.IsTrue(Comparer.Equals('ab', Built));
  Assert.IsFalse(Comparer.Equals('AB', Built));
  Assert.AreEqual(Comparer.GetHashCode('ab'), Comparer.GetHashCode(Built));
end;

procedure TIdentityComparerTests.Equals_NaN_EqualsItself;
begin
  const Comparer: IEqualityComparer<Double> = TIdentityComparer<Double>.Create;
  const NotANumber: Double = Double.NaN;

  Assert.IsTrue(Comparer.Equals(NotANumber, NotANumber));
  Assert.IsFalse(Comparer.Equals(NotANumber, 1.5));
end;

end.
