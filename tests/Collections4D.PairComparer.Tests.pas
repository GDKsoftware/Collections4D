unit Collections4D.PairComparer.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Collections4D.PairComparer')]
  TZipPairTests = class
  public
    [Test]
    procedure Zip_PairsWithBuiltStrings_ContainsByContent;
  end;

implementation

uses
  System.Generics.Collections,
  Collections4D.Query.Factory;

{ TZipPairTests }

procedure TZipPairTests.Zip_PairsWithBuiltStrings_ContainsByContent;
begin
  var Name := 'ab';
  var Text := 'cd';
  UniqueString(Name);
  UniqueString(Text);
  const Pairs = TQuery.Zip<string, string>(TQuery.From<string>(['ab']), TQuery.From<string>(['cd']));

  const Wanted = TPair<string, string>.Create(Name, Text);

  Assert.IsTrue(Pairs.Contains(Wanted));
end;

end.
