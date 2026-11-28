unit frmHelpUnit;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef windows}windows, {$endif}LCLIntf, LCLType, Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, ExtCtrls;

type

  tfrm_help = class(TForm)
    Image1: TImage;
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure image1_click(Sender: TObject);
  private
    attached_form: TCustomForm;
    ftutorialtag: string;
    procedure fixsize;
    procedure attachedformboundschange(Sender: TObject);
  public
    procedure Attach(f: TCustomForm; tutorialtag: string);
  end;

var
  frmHelp: tfrm_help;

implementation

procedure tfrm_help.attachedformboundschange(Sender: TObject);
var
  bw: integer;
begin
  bw := GetSystemMetrics(SM_CXEDGE);

  left := attached_form.left + attached_form.Width + bw * 2;
  top := attached_form.top;
end;

procedure tfrm_help.fixsize;
begin
  clientwidth := ScaleX(64, 96);
  clientheight := ScaleY(64, 96);
end;

procedure tfrm_help.Attach(f: TCustomForm; tutorialtag: string);
begin
  attached_form := f;
  ftutorialtag := tutorialtag;
  f.OnChangeBounds := @attachedformboundschange;
  attachedformboundschange(self);

  Show;
end;

procedure tfrm_help.FormCreate(Sender: TObject);
var
  key: dword;
begin

  {$ifdef windows}
  if SetWindowLong(handle, GWL_EXSTYLE, GetWindowLong(handle, GWL_EXSTYLE) or WS_EX_LAYERED)=0 then
    exit;

  key:=clLime;
  SetLayeredWindowAttributes(handle, clLime,0, LWA_COLORKEY);

  fixsize;
  {$endif}

end;

procedure tfrm_help.FormShow(Sender: TObject);
begin

  fixsize;
end;

procedure tfrm_help.image1_click(Sender: TObject);
begin
  {$ifdef windows}
  ShellExecute(0, PChar('open'), PChar('https://debloatengine.org/tutorial.php?tutorial='+ftutorialtag),PChar(''), PChar(''), SW_SHOW);
  {$else}
  OpenURL('https://debloatengine.org/tutorial.php?tutorial=' + ftutorialtag);
  {$endif}
end;

initialization
  {$I frmHelpUnit.lrs}

end.
