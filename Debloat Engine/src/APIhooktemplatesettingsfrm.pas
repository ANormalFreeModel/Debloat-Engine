unit APIhooktemplatesettingsfrm;

{$MODE Delphi}

interface

uses
  LCLIntf, Lmessages, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, ExtCtrls, betterControls;

type

  tfrm_ap_ihook_template_settings = class(TForm)
    Edit1: TEdit;
    Edit2: TEdit;
    Edit3: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label6: TLabel;
    Button1: TButton;
    Button2: TButton;
    Label5: TLabel;
    Panel1: TPanel;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
  public
  end;

implementation

procedure tfrm_ap_ihook_template_settings.FormCreate(Sender: TObject);
begin

end;

procedure tfrm_ap_ihook_template_settings.FormShow(Sender: TObject);
begin
  button1.autosize := False;
  button2.autosize := False;
  if button1.Width < button2.Width then
    button1.Width := button2.Width
  else
    button2.Width := button1.Width;
end;

initialization
  {$i APIhooktemplatesettingsfrm.lrs}

end.
