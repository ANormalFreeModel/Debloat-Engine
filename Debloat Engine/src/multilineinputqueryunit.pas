unit multilineinputqueryunit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLIntf,
  {$endif}
  {$ifdef windows}
  win32proc, windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  LCLType, Math, betterControls;

function multiline_input_query(const ACaption, APrompt: string; Values: TStrings): boolean;
  overload;
function multiline_input_query(const ACaption, APrompt: string; var Value: string): boolean;
  overload;

implementation

{$R *.lfm}

type
  tfrm_multiline_input_query = class(TForm)
    Panel1: TPanel;
    Panel2: TPanel;
    Button1: TButton;
    Button2: TButton;
    lbl_prompt: TLabel;
    Memo1: TMemo;
    procedure memo1_key_down(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure FormShow(Sender: TObject);
  end;

function multiline_input_query(const ACaption, APrompt: string; var Value: string): boolean;
var
  values: TStringList;
begin
  values := TStringList.Create;
  try
    values.Text := Value;
    Result := multiline_input_query(ACaption, APrompt, Values);
    if Result then
      Value := values.Text;
  finally
    values.Free;
  end;
end;

function multiline_input_query(const ACaption, APrompt: string; Values: TStrings): boolean;
var
  f: tfrm_multiline_input_query;
  i: integer;
begin
  Result := False;
  f := tfrm_multiline_input_query.Create(application);
  f.Caption := ACaption;
  f.lbl_prompt.Caption := APrompt;
  f.Memo1.Lines.Clear;
  f.memo1.Lines.AddStrings(values);

  if f.showmodal = mrOk then
  begin
    values.Clear;
    values.AddStrings(f.memo1.Lines);
    Result := True;
  end;

  f.Free;
end;

procedure tfrm_multiline_input_query.memo1_key_down(Sender: TObject; var Key: word;
  Shift: TShiftState);
begin
  if key = VK_ESCAPE then
    modalresult := mrCancel;

  if (key = VK_RETURN) and (ssCtrl in shift) then
    modalresult := mrOk;
end;

procedure tfrm_multiline_input_query.FormShow(Sender: TObject);
const
  CCHILDREN_TITLEBAR = 5;
type
  t_title_bar_info_ex = record
    cbSize: DWORD;
    rcTitleBar: TRECT;
    rgstate: array [0..CCHILDREN_TITLEBAR] of DWORD;
    rgrect: array [0..CCHILDREN_TITLEBAR] of TRECT;
  end;
var
  tbi: t_title_bar_info_ex;
  i: integer;
  width_needed: integer;
begin
  width_needed := canvas.TextWidth(' ' + Caption + ' ');

  Memo1.Constraints.MinHeight := canvas.TextHeight('X') * 3;
  constraints.MinWidth := max(button1.Width + button2.Width + panel2.Width + 32,
    width_needed + GetSystemMetrics(SM_CXSIZE) * 2 + GetSystemMetrics(SM_CXMENUSIZE));
  constraints.MinHeight := lbl_prompt.Height + panel1.Height + Memo1.Constraints.MinHeight;

  {$ifdef windows}
  if WindowsVersion>=wvVista then
  begin
    tbi.cbSize:=sizeof(tbi);
    sendmessage(handle, WM_GETTITLEBARINFOEX, 0, ptruint(@tbi));

    autosize:=false;
    i:=tbi.rcTitleBar.Right-tbi.rcTitleBar.Left;
    dec(i,tbi.rgrect[5].Right-tbi.rgrect[5].left);
    dec(i,tbi.rgrect[3].Right-tbi.rgrect[3].left);
    dec(i,tbi.rgrect[2].Right-tbi.rgrect[2].left);
    dec(i, GetSystemMetrics(SM_CXSIZE));
    dec(i, GetSystemMetrics(SM_CXPADDEDBORDER));
    dec(i, GetSystemMetrics(SM_CXBORDER));

    Width:=width+(width_needed-i);
  end;
  {$endif}
end;

end.
