unit formPointerOrPointeeUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, ExtCtrls, betterControls;

type

  tform_pointer_or_pointee = class(TForm)
    btn_find_what_writes_pointer: TButton;
    btn_find_what_writes_pointee: TButton;
    Label1: TLabel;
    Panel1: TPanel;
  private
  public
  end;

var
  form_pointer_or_pointee: tform_pointer_or_pointee;

implementation

initialization
  {$i formPointerOrPointeeUnit.lrs}

end.
