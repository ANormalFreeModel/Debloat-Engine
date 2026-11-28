unit frmCR3SwitcherUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, LResources, Forms, Controls, Graphics, Dialogs, StdCtrls,
  Menus, maps;

type

  tfrm_cr3_switcher = class(TForm)
    btn_set_cr3: TButton;
    edt_new_cr3: TEdit;
    Label1: TLabel;
    lb_cr3_list: TListBox;
    MenuItem1: TMenuItem;
    pm_cr3_list: TPopupMenu;
    procedure btn_set_cr3_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lb_cr3_list_dbl_click(Sender: TObject);
    procedure lb_cr3_list_selection_change(Sender: TObject; User: boolean);
    procedure MenuItem1Click(Sender: TObject);
  private
    f_on_cr3_change: TNotifyEvent;
    f_cr3: qword;
  public
    procedure add_cr3_to_list(v: qword);
    property CR3: qword read f_cr3 write f_cr3;
    property on_cr3_change: TNotifyEvent read f_on_cr3_change write f_on_cr3_change;
  end;

implementation

uses CEFuncProc, vmxfunctions;

resourcestring
  rs_deengvmcr3_log = 'DEENGVM CR3 Log';
  rs_describe_deengvm_routine =
    'DEENGVM will record all CR3 values it encounters up to 512 unique ones). How long should it wait? (In seconds)';
  rs_longwait_warning = 'Are you sure you wish to wait %d seconds?';

procedure tfrm_cr3_switcher.FormCreate(Sender: TObject);
begin
  load_form_position(self);
end;

procedure tfrm_cr3_switcher.add_cr3_to_list(v: qword);
var
  i: integer;
begin
  i := lb_cr3_list.Items.IndexOf(inttohex(v, 8));
  if i <> -1 then
    lb_cr3_list.Items.Move(i, 0)
  else
    lb_cr3_list.Items.Insert(0, inttohex(v, 8));
end;

procedure tfrm_cr3_switcher.btn_set_cr3_click(Sender: TObject);
var
  newcr3: qword;
begin
  newcr3 := 0;
  if edt_new_cr3.Text <> '' then
  begin
    try
      newcr3 := StrToInt64('$' + edt_new_cr3.Text);
    except
      ShowMessage('invalid value');
      exit;
    end;
  end;

  f_cr3 := newcr3;
  f_on_cr3_change(self);

  add_cr3_to_list(newcr3);
end;

procedure tfrm_cr3_switcher.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_cr3_switcher.FormShow(Sender: TObject);
begin
  edt_new_cr3.ClientWidth := canvas.TextWidth(' DDDDDDDDDDDDDDDD ');

  if autosize then
  begin
    autosize := False;

    clientheight := edt_new_cr3.Height * 12;

  end;
end;

procedure tfrm_cr3_switcher.lb_cr3_list_dbl_click(Sender: TObject);
begin
  if lb_cr3_list.ItemIndex <> -1 then
  begin
    edt_new_cr3.Text := lb_cr3_list.Items[lb_cr3_list.ItemIndex];
    btn_set_cr3.Click;
  end;
end;

procedure tfrm_cr3_switcher.lb_cr3_list_selection_change(Sender: TObject; User: boolean);
begin
  if lb_cr3_list.ItemIndex <> -1 then
    edt_new_cr3.Text := lb_cr3_list.Items[lb_cr3_list.ItemIndex];
end;

procedure tfrm_cr3_switcher.MenuItem1Click(Sender: TObject);
var
  v: string;
  t: integer;
  cr3log: array [0..511] of qword;
  i: integer;
begin
  v := '5';
  if InputQuery(rs_deengvmcr3_log, rs_describe_deengvm_routine, v) then
  begin
    t := StrToInt(v);
    if (t < 60) or (MessageDlg(Format(rs_longwait_warning, [t]), mtConfirmation,
      [mbYes, mbNo], 0) = mrYes) then
    begin
      if deengvm_log_cr3values_start then
      begin
        sleep(t * 1000);
        if deengvm_log_cr3values_stop(@cr3log[0]) then
        begin
          lb_cr3_list.Items.BeginUpdate;
          try
            lb_cr3_list.Clear;

            for i := 0 to 511 do
            begin
              if cr3log[i] = 0 then break;

              lb_cr3_list.Items.Add(inttohex(cr3log[i], 8));
            end;
          finally
            lb_cr3_list.Items.EndUpdate;
          end;
        end;
      end;
    end;
  end;
end;

initialization
  {$I frmCR3SwitcherUnit.lrs}

end.
