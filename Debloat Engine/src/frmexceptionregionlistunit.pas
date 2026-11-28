unit frmExceptionRegionListUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, Menus, commonTypeDefs, betterControls;

type

  tfrm_exception_region_list = class(TForm)
    btnAdd: TButton;
    cb_auto_add_allocs: TCheckBox;
    edt_start: TEdit;
    edt_stop: TEdit;
    erl_image_list: TImageList;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    lb_region_list: TListBox;
    MainMenu1: TMainMenu;
    mi_open: TMenuItem;
    miSave: TMenuItem;
    mi_clear: TMenuItem;
    miFile: TMenuItem;
    OpenDialog1: TOpenDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    SaveDialog1: TSaveDialog;
    procedure btnAddClick(Sender: TObject);
    procedure cb_auto_add_allocs_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lb_region_list_dbl_click(Sender: TObject);
    procedure mi_clear_click(Sender: TObject);
    procedure mi_open_click(Sender: TObject);
    procedure mi_save_click(Sender: TObject);
  private
    function get_region_from_string(s: string): t_memory_region_small;
  public
    procedure updateList;
  end;

var
  frm_exception_region_list: tfrm_exception_region_list;

implementation

{$R *.lfm}

uses UnexpectedExceptionsHelper, MemoryBrowserFormUnit, CEFuncProc,
  symbolhandler, globals;

resourcestring
  rs_confirm_delete_region = 'Are you sure you wish to remove the range %s?';
  rs_erase_list_question = 'Are you sure the erase the list?';

procedure tfrm_exception_region_list.btnAddClick(Sender: TObject);
var
  start, stop: ptruint;

  size: integer;
begin
  start := symhandler.get_address_from_name(edt_start.Text);
  stop := symhandler.get_address_from_name(edt_stop.Text);

  size := stop - start + 1;

  add_unexpected_exception_region(start, size);
end;

procedure tfrm_exception_region_list.cb_auto_add_allocs_change(Sender: TObject);
var
  n: TNotifyEvent;
begin
  {$ifdef windows}
  n:=memory_browser.mi_exception_region_auto_add_allocs.OnClick;
  memory_browser.mi_exception_region_auto_add_allocs.OnClick:=nil;
  memory_browser.mi_exception_region_auto_add_allocs.checked:=cb_auto_add_allocs.Checked;
  memory_browser.mi_exception_region_auto_add_allocs.OnClick:=n;

  allocs_add_to_unexpected_exception_list:=cb_auto_add_allocs.Checked;
  {$endif}
end;

procedure tfrm_exception_region_list.FormCreate(Sender: TObject);
begin
  load_form_position(self);
end;

procedure tfrm_exception_region_list.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_exception_region_list.FormShow(Sender: TObject);
var
  n: TNotifyEvent;
begin

  updatelist;

  {$ifdef windows}
  n:=cb_auto_add_allocs.OnChange;
  cb_auto_add_allocs.OnChange:=nil;
  cb_auto_add_allocs.Checked:=memory_browser.mi_exception_region_auto_add_allocs.checked;
  cb_auto_add_allocs.OnChange:=n;
  {$endif}

  edt_start.Constraints.MinWidth := canvas.TextWidth(' DDDDDDDDDDDDDDDD ');
end;

function tfrm_exception_region_list.get_region_from_string(s: string): t_memory_region_small;
var
  i: integer;
  start, stop: string;
  a, b: ptruint;
  size: integer;
begin
  i := pos('-', s);
  if i > 0 then
  begin
    start := trim(copy(s, 1, i));
    stop := trim(copy(s, i + 1, length(s)));

    a := strtoint64(start);
    b := strtoint64(stop);
    size := b - a - 1;

    Result.Address := a;
    Result.size := size;
  end
  else
    raise Exception.Create('Invalid string passed to getRegionFromString');
end;

procedure tfrm_exception_region_list.lb_region_list_dbl_click(Sender: TObject);
var
  r: t_memory_region_small;
  s: string;
begin
  if lb_region_list.ItemIndex <> -1 then
  begin
    s := lb_region_list.items[lb_region_list.ItemIndex];
    if messagedlg(format(rs_confirm_delete_region, [s]), mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    begin
      r := get_region_from_string(s);
      remove_unexpected_exception_region(r.Address, r.size);
    end;
  end;
end;

procedure tfrm_exception_region_list.mi_clear_click(Sender: TObject);
begin
  if messagedlg(rs_erase_list_question, mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    clear_unexpected_exception_regions;
end;

procedure tfrm_exception_region_list.mi_open_click(Sender: TObject);
var
  s: TStringList;
  i: integer;
  r: t_memory_region_small;
begin
  if OpenDialog1.Execute then
  begin
    s := TStringList.Create;
    s.LoadFromFile(opendialog1.FileName
      {$if FPC_FULLVERSION>=030200}
      , True
      {$endif}
      );

    clear_unexpected_exception_regions;
    for i := 0 to s.Count - 1 do
    begin
      r := get_region_from_string(s[i]);

      add_unexpected_exception_region(r.Address, r.size);
    end;
  end;
end;

procedure tfrm_exception_region_list.mi_save_click(Sender: TObject);
begin
  if SaveDialog1.Execute then
    lb_region_list.Items.SaveToFile(opendialog1.FileName);
end;

procedure tfrm_exception_region_list.updateList;
begin
  get_unexpected_exception_region_list(lb_region_list.Items);
end;

end.
