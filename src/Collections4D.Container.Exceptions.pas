unit Collections4D.Container.Exceptions;

interface

uses
  System.SysUtils;

type
  EContainer = class(Exception);

  ERegistration = class(EContainer);
  EContainerBuild = class(EContainer);
  EResolve = class(EContainer);

resourcestring
  DuplicateRegistrationMessage = 'Interface %s is already registered with name "%s"';
  InterfaceWithoutGuidMessage = 'Interface %s has no GUID';
  InterfaceNotImplementedMessage = 'Class %s does not implement interface %s';
  FactoryNotAssignedMessage = 'The factory for interface %s is not assigned';
  BuilderNotCreatedMessage = 'Cannot register interface %s: the builder was not created with TContainerBuilder.New';
  BuildWithoutBuilderMessage = 'Cannot build the container: the builder was not created with TContainerBuilder.New';

  // The lines of EContainerBuild; a path reads like IOrderService -> IOrderRepository.
  MissingDependencyMessage = '%s (not registered)';
  CircularDependencyMessage = '%s (circular)';
  ScopedInSingletonMessage = '%s (scoped service in a singleton)';
  AmbiguousConstructorsMessage = '%s (ambiguous constructors)';
  ParameterNotInterfaceMessage = '%s.%s: parameter %s (%s) is not an interface';
  NoConstructorMessage = '%s: no public constructor is available through RTTI';
  ConstructorWithoutTypeInfoMessage = '%s.Create: a parameter has no type information';
  UntypedParameterName = 'untyped';

implementation

end.
