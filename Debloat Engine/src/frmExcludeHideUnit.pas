unit frmExcludeHideUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, CEFuncProc, ExtCtrls, LResources, betterControls;

type

  tfrm_exclude_hide = class(TForm)
    Label4: TLabel;
    Panel1: TPanel;
    Label1: TLabel;
    Panel5: TPanel;
    RadioButton1: TRadioButton;
    RadioButton2: TRadioButton;
    Panel2: TPanel;
    Label2: TLabel;
    ListBox1: TListBox;
    Panel3: TPanel;
    Label3: TLabel;
    ListBox2: TListBox;
    Panel4: TPanel;
    Button2: TButton;
    Button1: TButton;
    procedure FormCreate(Sender: TObject);
    procedure list_box1_dbl_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure ListBox2DblClick(Sender: TObject);
    procedure radio_button1_click(Sender: TObject);
    procedure panel1_resize(Sender: TObject);
  private
  public
  end;

var
  frm_exclude_hide: tfrm_exclude_hide;

implementation

uses formsettingsunit, processlist;

procedure tfrm_exclude_hide.FormCreate(Sender: TObject);
var
  i: integer;
begin

  GetProcessList(listbox1);

  for i := 0 to length(form_settings.tempdonthidelist) - 1 do
    listbox2.Items.Add(form_settings.tempdonthidelist[i]);

  if not form_settings.tempHideAll then radiobutton1.Checked := True
  else
    radiobutton2.Checked := True;
end;

procedure tfrm_exclude_hide.list_box1_dbl_click(Sender: TObject);
begin
  if (listbox1.ItemIndex <> -1) and (listbox2.Items.IndexOf(
    listbox1.Items[listbox1.ItemIndex]) = -1) then
    listbox2.Items.Add(lowercase(listbox1.Items[listbox1.ItemIndex]));
end;

procedure tfrm_exclude_hide.Button1Click(Sender: TObject);
var
  i: integer;
begin
  setlength(form_settings.tempdonthidelist, listbox2.items.Count);
  for i := 0 to listbox2.items.Count - 1 do
    form_settings.tempdonthidelist[i] := listbox2.Items[i];

  form_settings.tempHideAll := radiobutton2.Checked;

  modalresult := mrOk;
end;

procedure tfrm_exclude_hide.ListBox2DblClick(Sender: TObject);
var
  i: integer;
begin

  if listbox2.selcount > 0 then
  begin
    i := 0;
    while i < listbox2.Count do
    begin
      if listbox2.Selected[i] then
        listbox2.Items.Delete(i)
      else
        Inc(i);
    end;
  end;
end;

procedure tfrm_exclude_hide.radio_button1_click(Sender: TObject);
var
  rb1check: boolean;
begin
  rb1check := not radiobutton1.Checked;
  label1.Enabled := rb1check;
  label2.Enabled := rb1check;
  label3.Enabled := rb1check;
  listbox1.Enabled := rb1check;
  listbox2.Enabled := rb1check;
end;

procedure tfrm_exclude_hide.panel1_resize(Sender: TObject);
begin
  panel2.Left := 0;
  panel2.Width := (panel1.ClientWidth div 2) - 2;
  panel3.Left := panel2.Width + 2;
  panel3.Width := (panel1.ClientWidth div 2) - 2;

  panel4.Left := (panel1.ClientWidth div 2) - (panel4.Width div 2);
end;

initialization
  {$i frmExcludeHideUnit.lrs}

end.
