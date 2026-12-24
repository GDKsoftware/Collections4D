unit Collections4D.PairComparer.Tests;

interface

uses
  System.Generics.Collections,
  DUnitX.TestFramework,
  Collections4D.Interfaces,
  Collections4D.Query.Factory;

type
  [TestFixture]
  TZipPairTests = class
  public
    [Test]
    procedure Zip_PairsWithBuiltStrings_ContainsByContent;
  end;

implementation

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
