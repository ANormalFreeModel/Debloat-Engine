unit frameHotkeyConfigUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, LResources, Menus, Buttons, CEFuncProc,
  commonTypeDefs, LCLType, betterControls;

const
  cehotkeycount = 32;

type

  tframe_hotkey_config = class(TFrame)
    btn_exclude_processes: TButton;
    cb_center_on_popup: TCheckBox;
    cb_hide_all_windows: TCheckBox;
    cb_stop_on_release: TCheckBox;
    fhc_image_list: TImageList;
    MenuItem1: TMenuItem;
    Panel1: TPanel;
    Label1: TLabel;
    ListBox1: TListBox;
    Panel2: TPanel;
    Label2: TLabel;
    Edit1: TEdit;
    Button3: TButton;
    Panel3: TPanel;
    Label52: TLabel;
    edt_sh_speed: TEdit;
    Panel4: TPanel;
    Label3: TLabel;
    Edit4: TEdit;
    Panel5: TPanel;
    edt_keypoll_interval: TEdit;
    edt_hotkey_delay: TEdit;
    Label4: TLabel;
    Label5: TLabel;
    PopupMenu1: TPopupMenu;
    procedure btn_exclude_processes_click(Sender: TObject);
    procedure edit1_mouse_down(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
    procedure edt_sh_speed_change(Sender: TObject);
    procedure edt_sh_speed_exit(Sender: TObject);
    procedure ListBox1Click(Sender: TObject);
    procedure Edit1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
    procedure Button3Click(Sender: TObject);
    procedure ListBox1DrawItem(Control: TWinControl; Index: integer;
      ARect: TRect; State: TOwnerDrawState);
    procedure list_box1_selection_change(Sender: TObject; User: boolean);
    procedure MenuItem1Click(Sender: TObject);
  private
    currentspeed: integer;
    increasespeed: boolean;
    procedure updatehotkey;
    procedure update_speed;
  public
    newhotkeys: array [0..cehotkeycount - 1] of t_key_combo;
    newspeedhackspeed1: tspeedhackspeed;
    newspeedhackspeed2: tspeedhackspeed;
    newspeedhackspeed3: tspeedhackspeed;
    newspeedhackspeed4: tspeedhackspeed;
    newspeedhackspeed5: tspeedhackspeed;
    speedupdelta: single;
    slowdowndelta: single;
  end;

implementation

uses frmExcludeHideUnit;

procedure tframe_hotkey_config.update_speed;
begin
  if panel4.Visible then
  begin
    if increasespeed then
    begin
      speedupdelta := strtofloat(edit4.Text);
    end
    else
    begin
      slowdowndelta := strtofloat(edit4.Text);
    end;
  end;

  if panel3.Visible then
  begin
    if currentspeed = 1 then
    begin
      newspeedhackspeed1.speed := StrToFloat(edt_sh_speed.Text);
      newspeedhackspeed1.disablewhenreleased := cb_stop_on_release.Checked;
      newspeedhackspeed1.keycombo := newhotkeys[currentspeed + 3];
    end else
    if currentspeed = 2 then
    begin
      newspeedhackspeed2.speed := StrToFloat(edt_sh_speed.Text);
      newspeedhackspeed2.disablewhenreleased := cb_stop_on_release.Checked;
      newspeedhackspeed2.keycombo := newhotkeys[currentspeed + 3];
    end else
    if currentspeed = 3 then
    begin
      newspeedhackspeed3.speed := StrToFloat(edt_sh_speed.Text);
      newspeedhackspeed3.disablewhenreleased := cb_stop_on_release.Checked;
      newspeedhackspeed3.keycombo := newhotkeys[currentspeed + 3];
    end else
    if currentspeed = 4 then
    begin
      newspeedhackspeed4.speed := StrToFloat(edt_sh_speed.Text);
      newspeedhackspeed4.disablewhenreleased := cb_stop_on_release.Checked;
      newspeedhackspeed4.keycombo := newhotkeys[currentspeed + 3];
    end else
    if currentspeed = 5 then
    begin
      newspeedhackspeed5.speed := StrToFloat(edt_sh_speed.Text);
      newspeedhackspeed5.disablewhenreleased := cb_stop_on_release.Checked;
      newspeedhackspeed5.keycombo := newhotkeys[currentspeed + 3];
    end;
  end;

  if (listbox1.ItemIndex >= 4) and (listbox1.ItemIndex <= 8) then
  begin
    currentspeed := listbox1.ItemIndex - 3;
    case currentspeed of
      1:
      begin
        edt_sh_speed.Text := format('%.3f', [newspeedhackspeed1.speed]);
        cb_stop_on_release.Checked := newspeedhackspeed1.disablewhenreleased;
      end;

      2:
      begin
        edt_sh_speed.Text := format('%.3f', [newspeedhackspeed2.speed]);
        cb_stop_on_release.Checked := newspeedhackspeed2.disablewhenreleased;
      end;

      3:
      begin
        edt_sh_speed.Text := format('%.3f', [newspeedhackspeed3.speed]);
        cb_stop_on_release.Checked := newspeedhackspeed3.disablewhenreleased;
      end;

      4:
      begin
        edt_sh_speed.Text := format('%.3f', [newspeedhackspeed4.speed]);
        cb_stop_on_release.Checked := newspeedhackspeed4.disablewhenreleased;
      end;

      5:
      begin
        edt_sh_speed.Text := format('%.3f', [newspeedhackspeed5.speed]);
        cb_stop_on_release.Checked := newspeedhackspeed5.disablewhenreleased;
      end;
    end;

    panel3.Visible := True;
    panel4.Visible := False;
  end else
    panel3.Visible := False;

  if (listbox1.ItemIndex = 9) or (listbox1.ItemIndex = 10) then
  begin
    increasespeed := listbox1.ItemIndex = 9;
    if increasespeed then
      edit4.Text := format('%.3f', [speedupdelta])
    else
      edit4.Text := format('%.3f', [slowdowndelta]);

    panel4.Visible := True;
    panel3.Visible := False;
  end else
    panel4.Visible := False;

end;

procedure tframe_hotkey_config.updatehotkey;
begin
  if (listbox1.ItemIndex >= 0) and (listbox1.ItemIndex < listbox1.Items.Count) then
    edit1.Text := convert_key_combo_to_string(newhotkeys[listbox1.ItemIndex]);

  update_speed;

end;

procedure tframe_hotkey_config.ListBox1Click(Sender: TObject);
begin
  updatehotkey;
end;

procedure tframe_hotkey_config.edt_sh_speed_change(Sender: TObject);
begin

end;

procedure tframe_hotkey_config.edt_sh_speed_exit(Sender: TObject);
begin
  try
    update_speed;
  except
  end;
end;

procedure tframe_hotkey_config.edit1_mouse_down(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: integer);
var
  key: word;
begin
  key := 0;
  {$ifdef windows}
  case button of
    mbMiddle: key:=VK_MBUTTON;
    mbExtra1: key:=VK_XBUTTON1;
    mbExtra2: key:=VK_XBUTTON2;
  end;

  if key<>0 then
    Edit1KeyDown(edit1, key, shift);
  {$endif}
end;

procedure tframe_hotkey_config.btn_exclude_processes_click(Sender: TObject);
begin
  {$ifndef net}

  with tfrm_exclude_hide.Create(self) do
  begin
    showmodal;
    Free;
  end;
  {$endif}
end;

{$ifdef darwin}

function isModifier(k: word): boolean;
begin
  result:=false;
  case k of
    vk_lwin, vk_rwin, vk_shift,vk_lshift,
    vk_rshift, VK_CAPITAL, VK_MENU, vk_LMENU,
    vk_RMENU, VK_CONTROL, VK_LCONTROL, VK_RCONTROL:
      result:=true;

  end;
end;
{$endif}

procedure tframe_hotkey_config.Edit1KeyDown(Sender: TObject; var Key: word; Shift: TShiftState);
var
  i: integer;
begin
  if listbox1.ItemIndex <> -1 then
  begin
    if newhotkeys[listbox1.ItemIndex][4] = 0 then
    begin
      for i := 0 to 4 do
      begin
        {$ifdef darwin}
        if (newhotkeys[listbox1.ItemIndex][i]<>0) and (not ismodifier(key)) and (not ismodifier(newhotkeys[listbox1.ItemIndex][i])) then break;
        {$endif}

        if newhotkeys[listbox1.ItemIndex][i] = 0 then
        begin
          newhotkeys[listbox1.ItemIndex][i] := key;
          break;
        end
        else
        if newhotkeys[listbox1.ItemIndex][i] = key then
          break;

      end;
    end;

    edit1.Text := convert_key_combo_to_string(newhotkeys[listbox1.ItemIndex]);
  end;
end;

procedure tframe_hotkey_config.Button3Click(Sender: TObject);
begin
  if listbox1.ItemIndex <> -1 then
  begin
    zeromemory(@newhotkeys[listbox1.ItemIndex][0], 10);
    edit1.Text := convert_key_combo_to_string(newhotkeys[listbox1.ItemIndex]);
    edit1.SetFocus;
  end;
end;

procedure tframe_hotkey_config.ListBox1DrawItem(Control: TWinControl;
  Index: integer; ARect: TRect; State: TOwnerDrawState);
const
  TO_START_ALIGNMENT: array[boolean] of TAlignment = (taLeftJustify, taRightJustify);
var
  OldTextStyle, NewTextStyle: TTextStyle;
  Canvas: TCanvas;
  Hotkey: string;
begin
  Canvas := TListBox(Control).Canvas;
  if not (odBackgroundPainted in State) then
    Canvas.FillRect(ARect);

  ARect.Left += 2;
  ARect.Right -= 2;

  Canvas.font.color := clWindowtext;

  OldTextStyle := Canvas.TextStyle;
  NewTextStyle.Layout := tlCenter;

  Hotkey := convert_key_combo_to_string(newhotkeys[Index]);
  if (Hotkey <> '') then
  begin
    Hotkey := '(' + Hotkey + ')';

    NewTextStyle.Alignment := TO_START_ALIGNMENT[not Control.UseRightToLeftAlignment];
    Canvas.TextStyle := NewTextStyle;
    Canvas.TextRect(ARect, ARect.Left, ARect.Top, Hotkey);
    if Control.UseRightToLeftAlignment then
      ARect.Left += Canvas.TextWidth(Hotkey) + 2
    else
      ARect.Right -= Canvas.TextWidth(Hotkey) + 2;
  end;

  NewTextStyle.Alignment := TO_START_ALIGNMENT[Control.UseRightToLeftAlignment];
  Canvas.TextStyle := NewTextStyle;
  Canvas.TextRect(ARect, ARect.Left, ARect.Top, TListBox(Control).Items[Index]);

  Canvas.TextStyle := OldTextStyle;
end;

procedure tframe_hotkey_config.list_box1_selection_change(Sender: TObject; User: boolean);
begin
  if user then
    updatehotkey;
end;

procedure tframe_hotkey_config.MenuItem1Click(Sender: TObject);
var
  i: integer;
begin
  for i := 0 to cehotkeycount - 1 do
    newhotkeys[i][0] := 0;

  updatehotkey;
end;

initialization
  {$i frameHotkeyConfigUnit.lrs}

end.
