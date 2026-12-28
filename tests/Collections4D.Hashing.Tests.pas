unit Collections4D.Hashing.Tests;

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Collections4D.Hashing')]
  TKeyedHashTests = class
  public
    // The keys are the bytes 0 to 15, as in the published test vectors of SipHash.
    [Test]
    [TestCase('Empty', ',ABAC0158050FC4DC')]
    [TestCase('Below one block', 'abcdefg,639B490CABA831BB')]
    [TestCase('One block', 'abcdefgh,12D8C08C2EE9E620')]
    [TestCase('More blocks', '0123456789abcdef0,C90046F1475B9974')]
    procedure Compute_KnownKeys_GivesReferenceValue(const Text: string; const Expected: string);
    [Test]
    procedure Compute_EqualContent_GivesSameHash;
    [Test]
    procedure Combine_OtherOrder_GivesOtherHash;
  end;

implementation

uses
  System.SysUtils,
  Collections4D.Hashing;

{ TKeyedHashTests }

procedure TKeyedHashTests.Compute_KnownKeys_GivesReferenceValue(const Text: string; const Expected: string);
const
  FirstKey  = UInt64($0706050403020100);
  SecondKey = UInt64($0F0E0D0C0B0A0908);
begin
  const Content = TEncoding.ASCII.GetBytes(Text);

  const Hash = TKeyedHash.Compute(Pointer(Content), Length(Content), FirstKey, SecondKey);

  Assert.AreEqual(Expected, IntToHex(Hash, 16));
end;

procedure TKeyedHashTests.Compute_EqualContent_GivesSameHash;
begin
  const Content: TBytes = [1, 2, 3];
  const Copied: TBytes = [1, 2, 3];

  Assert.AreEqual(TKeyedHash.Compute(Pointer(Content), 3), TKeyedHash.Compute(Pointer(Copied), 3));
end;

procedure TKeyedHashTests.Combine_OtherOrder_GivesOtherHash;
begin
  Assert.AreEqual(TKeyedHash.Combine(1, 2), TKeyedHash.Combine(1, 2));
  Assert.AreNotEqual(TKeyedHash.Combine(1, 2), TKeyedHash.Combine(2, 1));
  Assert.AreNotEqual(TKeyedHash.Combine(1, 1), TKeyedHash.Combine(2, 2));
end;

end.
