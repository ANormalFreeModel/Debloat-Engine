unit ModuleSafetyUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, Menus, StdCtrls, LResources, betterControls;

type

  tfrm_module_safety = class(TForm)
    ms_image_list: TImageList;
    ListBox1: TListBox;
    Edit1: TEdit;
    Button1: TButton;
    rb_allow_list: TRadioButton;
    rb_deny_list: TRadioButton;
    cb_global_deny: TCheckBox;
    PopupMenu1: TPopupMenu;
    Remove1: TMenuItem;
    Button2: TButton;
    procedure Button1Click(Sender: TObject);
    procedure remove1_click(Sender: TObject);
    procedure rb_allow_list_click(Sender: TObject);
  private
  public
  end;

var
  frm_module_safety: tfrm_module_safety;

implementation

procedure tfrm_module_safety.Button1Click(Sender: TObject);
begin
  listbox1.items.Add(uppercase(edit1.Text));
end;

procedure tfrm_module_safety.remove1_click(Sender: TObject);
var
  i: integer;
begin

  if listbox1.selcount > 0 then
  begin
    i := 0;
    while i < listbox1.Count do
    begin
      if listbox1.Selected[i] then
        listbox1.Items.Delete(i)
      else
        Inc(i);
    end;
  end;
end;

procedure tfrm_module_safety.rb_allow_list_click(Sender: TObject);
begin
  cb_global_deny.Enabled := rb_deny_list.Checked;
end;

initialization
  {$i ModuleSafetyUnit.lrs}

end.
