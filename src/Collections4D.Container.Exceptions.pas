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

implementation

end.
