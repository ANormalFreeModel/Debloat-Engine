unit tp_register;

{$mode objfpc}

interface

uses
  Classes, SysUtils;

procedure Register;

implementation

uses
  jvDesignSurface, LResources;

procedure Register;
begin
  RegisterComponents('Jv Runtime Design', [t_jv_design_surface, t_jv_design_scroll_box,
    t_jv_design_panel]);
end;

initialization
  {$I test.lrs}

end.
