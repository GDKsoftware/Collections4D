# TCollectionView\<T\>

`TCollectionView<T>` shows a collection as an ordinary object. You need it for code that reads your data through RTTI and does not accept an interface. The best known example is WebStencils, the template engine of Delphi: `@ForEach` does not work with an `IList<T>`, but it does work with a view on that list.

A view has no items of its own. It follows the collection, so items that you add later are visible too. It works with every collection of objects: `IList<T>`, `ISortedList<T>`, `ISet<T>`, `IQueue<T>`, `IStack<T>` and the result of `AsReadOnly`. In normal Delphi code you do not need a view; use the collection itself.

## File reference

| File | Contents |
|---|---|
| [Collections4D.View.pas](../src/Collections4D.View.pas) | `TCollectionView<T>` and its enumerator |
| [Collections4D.Interfaces.pas](../src/Collections4D.Interfaces.pas) | `IReadOnlyCollection<T>`, which the view reads |
| [Collections4D.Factory.pas](../src/Collections4D.Factory.pas) | `TCollections`, which creates the collections |

The library itself does not use WebStencils. Only your own program needs the unit `Web.Stencils`.

## Properties and methods

| Name | Purpose | Example |
|---|---|---|
| `Create` | Makes a view on a collection. Raises `EArgumentNilException` when the collection is nil. | `const View = TCollectionView<TProduct>.Create(Products);` |
| `Count` | The number of items in the collection. | `Writeln(View.Count);` |
| `IsEmpty` | True when the collection has no items. | `if View.IsEmpty then Exit;` |
| `for..in` | Goes through a copy of the items. | `for var Product in View do Writeln(Product.Name);` |

## Who frees what

- You free the view. It is an object, not an interface.
- The view keeps the collection alive. Freeing the view does not change the collection.
- The collection frees its items when you made it with a function such as `NewObjectList`. The view never frees them.
- `for..in` and `@ForEach` free the enumerator, also after an exception. Do you call `GetEnumerator` yourself? Then you free the result.

## Use it in WebStencils

Follow these steps:

1. Keep the collection in a private field of the class that you give to the template.
2. Make a view on it in the constructor, and free the view in the destructor.
3. Show the view, not the collection, as a public property.
4. Write `@ForEach` in the template with the name of that property.

### Example

```delphi
program ViewExample;

{$APPTYPE CONSOLE}

uses
  System.SysUtils,
  Web.Stencils,
  Collections4D.Interfaces,
  Collections4D.Factory,
  Collections4D.View;

type
  TProduct = class
  private
    FName: string;
    FPrice: string;

  public
    constructor Create(const Name: string; const Price: string);

    property Name: string read FName;
    property Price: string read FPrice;
  end;

  TCatalogPage = class
  private
    FProducts: IList<TProduct>;
    FProductsView: TCollectionView<TProduct>;

  public
    constructor Create;
    destructor Destroy; override;

    procedure AddProduct(const Name: string; const Price: string);

    property Products: TCollectionView<TProduct> read FProductsView;
  end;

  ETemplateFailed = class(Exception);

  TTemplateErrors = class
  public
    procedure RaiseError(Sender: TObject; const Message: string);
  end;

constructor TProduct.Create(const Name: string; const Price: string);
begin
  inherited Create;
  FName  := Name;
  FPrice := Price;
end;

constructor TCatalogPage.Create;
begin
  inherited Create;
  FProducts     := TCollections.NewObjectList<TProduct>;
  FProductsView := TCollectionView<TProduct>.Create(FProducts);
end;

destructor TCatalogPage.Destroy;
begin
  FProductsView.Free;
  inherited Destroy;
end;

procedure TCatalogPage.AddProduct(const Name: string; const Price: string);
begin
  const Product = TProduct.Create(Name, Price);
  FProducts.Add(Product);
end;

procedure TTemplateErrors.RaiseError(Sender: TObject; const Message: string);
begin
  raise ETemplateFailed.Create(Message);
end;

const
  Template =
    '''
    <h1>@model.Products.Count products</h1>
    <ul>
    @ForEach (var Product in model.Products) {
      <li>@Product.Name costs @Product.Price</li>
    }
    </ul>
    ''';

begin
  const Page = TCatalogPage.Create;
  const Errors = TTemplateErrors.Create;
  const Processor = TWebStencilsProcessor.Create(nil);
  try
    Page.AddProduct('Tea', '2.50');
    Page.AddProduct('Coffee', '3.00');

    Processor.OnError := Errors.RaiseError;
    // False: the program frees Page itself, not the processor.
    Processor.AddVar('model', Page, False);

    Writeln(Processor.ContentFromString(Template));
  finally
    Processor.Free;
    Errors.Free;
    Page.Free;
  end;
end.
```

This writes a heading with `2 products` and a list with a line for `Tea` and a line for `Coffee`.

The template is in the program to keep the example in one file. In a real program, put it in an `.html` file and use `ContentFromFile`.

### An empty list

Use `IsEmpty` or `Count` in an `@if`:

```html
@if model.Products.IsEmpty {
<p>There are no products.</p>
}
```

### A list inside a list

Give the class of the items a view too. Here every `TOrder` has a property `Lines` of the type `TCollectionView<TOrderLine>`:

```html
@ForEach (var Order in model.Orders) {
<h2>@Order.Number</h2>
<ul>
@ForEach (var Line in Order.Lines) {
  <li>@Line.Text</li>
}
</ul>
}
```

### A view without a page class

You can also give the view itself to the processor. The name that you choose is the name in the template:

```delphi
Processor.AddVar('products', ProductsView, False);
```

```html
@ForEach (var Product in products) {
<li>@Product.Name</li>
}
```

With `True` instead of `False` the processor frees the view, but not the collection.

### Strings, numbers and dictionaries

The items must be objects, because `@ForEach` reads their properties. For other items, make a small class with a property for each value that you want to show, and fill a list with it.

A view on a dictionary is not possible, because its items are pairs and not objects. Are the values objects? Then put them in a list that does not own them:

```delphi
const Values = TCollections.NewObjectList<TProduct>(False);
Values.AddRange(ProductsByCode.Values);
FProductsView := TCollectionView<TProduct>.Create(Values);
```

The list is a copy: it does not follow the dictionary, and the dictionary must live as long as the view. You do not have to keep the variable `Values`, because the view keeps the list alive.

### When the template shows nothing

WebStencils does not raise an exception for a mistake in a template. It calls `OnError` and continues, so always connect that event, as in the example.

| What you see | Cause | Solution |
|---|---|---|
| Nothing at all, and the error `Property "Products" not supported` | The property has an interface type such as `IList<T>`, or it is a `TArray<T>` or `TQuery<T>`. | Show a `TCollectionView<T>`. |
| The loop runs once, and the error `Property "Name" not found` | The property has a class of this library as its type, such as `TInterfacedList<T>`. | Show a `TCollectionView<T>`. |
| The error `Loop object "products" not found` | The view was added with `AddInitFunc`. `@ForEach` does not call that function. | Add the view with `AddVar`, or make it a property. |
| The error `Property "Name" not found` for one property | The property of the item is not public or published, or the name is wrong. | Make the property public and check its name. |

## Several threads

A loop, also one in a template, works on a copy of the items. Another thread may add or remove items meanwhile. `Count` is read separately, so it can differ from the number of items that the loop shows.

The copy refers to the same objects. When another thread removes an object from a collection that owns it, the object is freed, also while a template shows it. So do not give a template a shared collection that owns its objects while other threads remove items. Make a list for each request, with objects that belong to that page.
