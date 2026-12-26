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
  CopiedGuidMessage = 'Interfaces %s and %s have the same GUID';
  SiblingInterfacesMessage = 'Class %s implements %s and %s, which share one GUID, so a lookup cannot tell them apart';
  BuilderNotCreatedMessage = 'Cannot register interface %s: the builder was not created with TContainerBuilder.New';
  LinkNotObtainedMessage = 'The service link was not obtained through TContainerBuilder.Link';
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

  // The messages of EResolve start with the path to the service that failed, like the lines above.
  ScopedOutsideScopeMessage = '%s (scoped service outside a scope)';
  FactoryReturnedNilMessage = '%s (the factory returned nil)';
  FactoryResultUnsupportedMessage = '%s (the factory result does not support the interface)';
  ClassResultUnsupportedMessage = '%s (class %s does not provide the interface)';

  UnsupportedLifetimeMessage = 'Unsupported lifetime: %d';
  ContainerNotBuiltMessage = 'The container was not obtained through TContainerBuilder.Build';
  ScopeNotCreatedMessage = 'The scope was not obtained through TContainer.CreateScope';
  ResolverNotAssignedMessage = 'The resolver was not passed to a factory by a container';

implementation

end.
