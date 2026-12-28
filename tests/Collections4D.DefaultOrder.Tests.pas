unit Collections4D.DefaultOrder.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Collections4D.DefaultOrder')]
  TDefaultOrderTests = class
  private
    procedure CheckFloats<T>(const NotANumber: T; const Small: T; const Large: T);

  public
    [Test]
    procedure Default_NaN_ComesBeforeEveryNumber;
    [Test]
    procedure Default_Text_IsOrdered;
    [Test]
    procedure Resolve_OwnComparer_ReturnsIt;
  end;

implementation

uses
  System.SysUtils,
  System.Generics.Defaults,
  Collections4D.DefaultOrder;

{ TDefaultOrderTests }

procedure TDefaultOrderTests.CheckFloats<T>(const NotANumber: T; const Small: T; const Large: T);
begin
  const Order = TDefaultOrder<T>.Resolve(nil);

  Assert.IsTrue(Order.Compare(NotANumber, NotANumber) = 0);
  Assert.IsTrue(Order.Compare(NotANumber, Small) < 0);
  Assert.IsTrue(Order.Compare(Small, NotANumber) > 0);
  Assert.IsTrue(Order.Compare(Small, Large) < 0);
  Assert.IsTrue(Order.Compare(Large, Small) > 0);
  Assert.IsTrue(Order.Compare(Large, Large) = 0);
end;

procedure TDefaultOrderTests.Default_NaN_ComesBeforeEveryNumber;
begin
  CheckFloats<Single>(Single.NaN, Single.NegativeInfinity, 1.5);
  CheckFloats<Double>(Double.NaN, Double.NegativeInfinity, 1.5);
  CheckFloats<Extended>(Extended.NaN, Extended.NegativeInfinity, 1.5);
end;

procedure TDefaultOrderTests.Default_Text_IsOrdered;
begin
  const Order = TDefaultOrder<string>.Resolve(nil);

  Assert.IsTrue(Order.Compare('a', 'b') < 0);
  Assert.IsTrue(Order.Compare('b', 'a') > 0);
  Assert.IsTrue(Order.Compare('a', 'a') = 0);
end;

procedure TDefaultOrderTests.Resolve_OwnComparer_ReturnsIt;
begin
  const Comparer: IComparer<string> = TIStringComparer.Ordinal;

  Assert.IsTrue(TDefaultOrder<string>.Resolve(Comparer) = Comparer);
end;

end.
