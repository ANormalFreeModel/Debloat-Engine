unit frmExceptionIgnoreListUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, Menus, betterControls;

type

  tfrm_exception_ignore_list = class(TForm)
    btnAdd: TButton;
    edt_exception_code: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    lb_exception_code_list: TListBox;
    miDelete: TMenuItem;
    Panel1: TPanel;
    Panel2: TPanel;
    PopupMenu1: TPopupMenu;
    procedure btnAddClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lb_exception_code_list_dbl_click(Sender: TObject);
    procedure PopupMenu1Popup(Sender: TObject);
  private
    loaded_position: boolean;
  public
    procedure updateList;
  end;

var
  frm_exception_ignore_list: tfrm_exception_ignore_list;

implementation

{$R *.lfm}

uses UnexpectedExceptionsHelper, CEFuncProc, Math;

procedure tfrm_exception_ignore_list.FormCreate(Sender: TObject);
begin
  loaded_position := load_form_position(self);
end;

procedure tfrm_exception_ignore_list.btnAddClick(Sender: TObject);
var
  code: dword;
begin
  try
    code := StrToInt(edt_exception_code.Text);
  except
    code := StrToInt('$' + edt_exception_code.Text);
  end;
  add_ignored_exception_code(code);
end;

procedure tfrm_exception_ignore_list.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_exception_ignore_list.FormShow(Sender: TObject);
begin
  updateList;

  edt_exception_code.Width := btnAdd.Width + 2;

  if not loaded_position then
  begin
    clientwidth := max(clientwidth, canvas.TextWidth(label1.Caption) * 2);
    clientheight := max(clientheight, canvas.TextHeight('jf') * 20);

  end;
end;

procedure tfrm_exception_ignore_list.lb_exception_code_list_dbl_click(Sender: TObject);
var
  i: integer;
  s: string;
  c: dword;
begin
  if lb_exception_code_list.ItemIndex <> -1 then
  begin
    s := lb_exception_code_list.items[lb_exception_code_list.ItemIndex];
    s := copy(s, 1, 8);
    c := StrToInt('$' + s);
    remove_ignored_exception_code(c);
  end;
end;

procedure tfrm_exception_ignore_list.PopupMenu1Popup(Sender: TObject);
begin
  midelete.Visible := lb_exception_code_list.ItemIndex <> -1;
end;

procedure tfrm_exception_ignore_list.updateList;
begin
  get_ignored_exception_code_list(lb_exception_code_list.Items);
end;

end.
