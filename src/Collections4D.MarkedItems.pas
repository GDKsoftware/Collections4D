unit Collections4D.MarkedItems;

interface

uses
  System.Generics.Collections;

type
  // Removes many items in one pass; removing them one by one would take quadratic time.
  // The caller marks the items first. No comparer runs here, so an exception cannot leave the list half changed.
  TMarkedItems<T> = class
  public
    // Returns the removed items in their order.
    class function Detach(const Items: TList<T>; const IsMarked: TArray<Boolean>): TArray<T>; static;
  end;

implementation

{ TMarkedItems<T> }

class function TMarkedItems<T>.Detach(const Items: TList<T>; const IsMarked: TArray<Boolean>): TArray<T>;
begin
  SetLength(Result, Items.Count);
  var DetachedCount := 0;
  var KeptCount := 0;
  for var Position: Integer := 0 to High(IsMarked) do
  begin
    const Item = Items[Position];
    if IsMarked[Position] then
    begin
      Result[DetachedCount] := Item;
      Inc(DetachedCount);
    end
    else
    begin
      Items[KeptCount] := Item;
      Inc(KeptCount);
    end;
  end;

  SetLength(Result, DetachedCount);
  Items.Count := KeptCount;
end;

end.
