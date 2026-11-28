
unit jvRuntimeDesign;

interface

uses
  tp_register, JvDesignSurface, JvConsts, JvDesignClip, JvDesignUtils,
  JvResources, JvDesignImp, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('tp_register', @tp_register.Register);
end;

initialization
  RegisterPackage('jvRuntimeDesign', @Register);
end.
