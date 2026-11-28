unit frmSetCrosshairUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  Menus, StdCtrls, ExtDlgs, ComCtrls, d3dhookUnit, betterControls;

type

  tfrm_set_crosshair = class(TForm)
    btnApply: TButton;
    Image1: TImage;
    Label1: TLabel;
    MainMenu1: TMainMenu;
    MenuItem1: TMenuItem;
    MenuItem2: TMenuItem;
    open_picture_dialog1: TOpenPictureDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    track_bar1: TTrackBar;
    procedure btnApplyClick(Sender: TObject);
    procedure MenuItem2Click(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
    procedure track_bar1_change(Sender: TObject);
  private
    {$IFDEF windows}
    oldhook: td3d_hook;
    oldpid: dword;
    crosshair_texture: td3d_hook_texture;
    crosshair_sprite: td3d_hook_sprite;
    {$ENDIF}
  public
  end;

var
  frm_set_crosshair: tfrm_set_crosshair;

implementation

procedure tfrm_set_crosshair.MenuItem2Click(Sender: TObject);
begin
  if open_picture_dialog1.Execute then
  begin
    image1.Picture.LoadFromFile(open_picture_dialog1.FileName);
    btnApply.Enabled := True;
  end;
end;

procedure tfrm_set_crosshair.panel1_resize(Sender: TObject);
begin
  btnApply.left := (panel3.ClientWidth div 2) - (btnapply.Width div 2);
  track_bar1.Left := label1.Left + label1.Width + 3;
  track_bar1.Width := panel2.clientwidth - track_bar1.Left - 4;
end;

procedure tfrm_set_crosshair.track_bar1_change(Sender: TObject);
begin
  {$IFDEF windows}
  safed3dhook;

  if (oldhook<>d3d_hook) or (d3d_hook.processid<>oldpid) then
  begin
    crosshair_texture:=nil;
    crosshair_sprite:=nil;
  end;

  oldhook:=d3d_hook;
  oldpid:=d3d_hook.processid;

  if (d3d_hook<>nil) and (crosshair_sprite<>nil) then
    crosshair_sprite.alphaBlend:=track_bar1.position / 100;
  {$ENDIF}
end;

procedure tfrm_set_crosshair.btnApplyClick(Sender: TObject);
begin

  {$IFDEF windows}
  safed3dhook;
  if d3d_hook<>nil then
  begin
    if (oldhook<>d3d_hook) or (d3d_hook.processid<>oldpid) then
    begin
      crosshair_texture:=nil;
      crosshair_sprite:=nil;
    end;

    oldhook:=d3d_hook;
    oldpid:=d3d_hook.processid;

    if crosshair_texture=nil then
    begin
      crosshair_texture:=d3d_hook.createTexture(image1.Picture);
      crosshair_sprite:=d3d_hook.create_sprite(crosshair_texture);
      crosshair_sprite.beginUpdate;
      crosshair_sprite.x:=-1;
      crosshair_sprite.y:=-1;
      crosshair_sprite.endupdate;

    end
    else
      crosshair_texture.load_texture_by_picture(image1.Picture);
  end;

  track_bar1_change(track_bar1);
  {$ENDIF}
end;

{$R *.lfm}

end.
