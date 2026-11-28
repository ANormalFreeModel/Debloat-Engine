unit CommentsUnit;

{$MODE Delphi}

interface

uses
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, LResources, ComCtrls, CEFuncProc, betterControls;

type

  t_comments = class(TForm)
    Memo1: TMemo;
    PageControl1: TPageControl;
    Panel1: TPanel;
    Button1: TButton;
    ts_comment: TTabSheet;
    procedure btn_execute_script_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure m_lua_script_change(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
  private
    {$ifdef windows}
    procedure wm_get_min_max_info(var Message: TMessage); message WM_GETMINMAXINFO;
    {$endif}
  public
  end;

var
  Comments: t_comments;

implementation

uses LuaHandler, MainUnit;

{$ifdef windows}
procedure t_comments.wm_get_min_max_info(var Message: TMessage);
var MMInfo: ^MINMAXINFO;
begin
  MMInfo:=pointer(message.LParam);
  MMInfo.ptMinTrackSize:=point(300,240);
end;
{$endif}

procedure t_comments.Button1Click(Sender: TObject);
begin
  Close;

end;

procedure t_comments.FormCreate(Sender: TObject);
begin
  pagecontrol1.ActivePage := ts_comment;
  load_form_position(self);
end;

procedure t_comments.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure t_comments.FormShow(Sender: TObject);
begin
  memo1.font.Height := GetFontData(font.reference.Handle).Height;
  memo1.font.color := font.color;
end;

procedure t_comments.m_lua_script_change(Sender: TObject);
begin

end;

procedure t_comments.btn_execute_script_click(Sender: TObject);
begin

end;

procedure t_comments.panel1_resize(Sender: TObject);
begin

end;

procedure t_comments.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if (memo1.Lines.Count > 0) then
    mainform.comment_button.font.style := mainform.comment_button.font.style + [fsBold]
  else
    mainform.comment_button.font.style := mainform.comment_button.font.style - [fsBold];
end;

initialization
  {$i CommentsUnit.lrs}

end.
