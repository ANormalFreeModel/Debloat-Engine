unit FormDebugStringsUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, LResources, betterControls;

type
  t_form_debug_strings = class(TForm)
    ListBox1: TListBox;
    Panel1: TPanel;
    Button1: TButton;
    procedure Button1Click(Sender: TObject);
  private
  public
  end;

var
  form_debug_strings: t_form_debug_strings;

implementation

procedure t_form_debug_strings.Button1Click(Sender: TObject);
begin
  Close;
end;

initialization
  {$i FormDebugStringsUnit.lrs}

end.
