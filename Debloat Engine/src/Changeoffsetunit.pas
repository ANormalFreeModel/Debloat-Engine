unit Changeoffsetunit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ComCtrls, LResources, ExtCtrls, symbolhandler, Math, betterControls;

type

  t_change_offset = class(TForm)
    Cancel: TButton;
    Change: TButton;
    TabControl1: TTabControl;
    cb_hexadecimal: TCheckBox;
    Edit1: TEdit;
    procedure change_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure tab_control1_changing(Sender: TObject; var AllowChange: boolean);
    procedure TabControl1Change(Sender: TObject);
    procedure cb_hexadecimal_click(Sender: TObject);
  private
  public
    offset: int64;
    from_address: ptrUint;
    to_address: ptrUint;
    error: integer;
  end;

var
  change_offset: t_change_offset;

implementation

resourcestring
  rs_this_is_not_an_valid_value = 'This is not an valid value';

procedure t_change_offset.change_click(Sender: TObject);
var
  temp: ptruint;
  s: string;
begin
  if tabcontrol1.TabIndex = 0 then
  begin
    if cb_hexadecimal.Checked then
    begin
      s := trim(edit1.Text);

      if length(s) > 1 then
      begin
        if s[1] = '-' then
        begin
          val('-$' + copy(s, 2, length(s)), offset, error);
        end
        else
          val('$' + s, offset, error);
      end
      else
        val('$' + s, offset, error);

    end
    else
      val(edit1.Text, offset, error);
  end
  else
  begin
    try
      temp := symhandler.get_address_from_name(edit1.Text);
      offset := temp - from_address;
    except
      error := 1;
    end;
  end;
end;

procedure t_change_offset.FormCreate(Sender: TObject);
begin

end;

procedure t_change_offset.FormShow(Sender: TObject);
var
  r: trect;
begin
  if tabcontrol1.TabIndex = 0 then
  begin
    if cb_hexadecimal.Checked then edit1.Text := IntToHex(to_address - from_address, 8)
    else
      edit1.Text := IntToStr(integer(to_address - from_address));
  end
  else
  begin
    edit1.Text := IntToHex(to_address, 8);
  end;

  change.autosize := False;
  cancel.autosize := False;

  change.Width := max(change.Width, cancel.Width);
  cancel.Width := max(change.Width, cancel.Width);

  clientheight := cancel.top + cancel.Height + tabcontrol1.TabHeight + 5;

  ClientWidth := (cancel.left + cancel.Width) * 2;
end;

procedure t_change_offset.tab_control1_changing(Sender: TObject; var AllowChange: boolean);
var
  controle: integer;
begin
  if tabcontrol1.TabIndex = 0 then
  begin
    if cb_hexadecimal.Checked then val('$' + edit1.Text, offset, controle)
    else
      val(edit1.Text, offset, controle);
  end else
  begin
    val('$' + edit1.Text, to_address, controle);
  end;

  if controle = 0 then allowchange := True
  else
  begin
    allowchange := False;
    raise Exception.Create(rs_this_is_not_an_valid_value);
  end;

end;

procedure t_change_offset.TabControl1Change(Sender: TObject);
begin
  if tabcontrol1.TabIndex = 0 then
  begin
    cb_hexadecimal.Visible := True;
    if cb_hexadecimal.Checked then edit1.Text := IntToHex(to_address - from_address, 8)
    else
      edit1.Text := IntToStr(integer(to_address - from_address));
  end
  else
  begin
    cb_hexadecimal.Visible := False;
    edit1.Text := IntToHex(to_address, 8);
  end;
end;

procedure t_change_offset.cb_hexadecimal_click(Sender: TObject);
begin
  if tabcontrol1.TabIndex = 0 then
  begin
    if cb_hexadecimal.Checked then edit1.Text := IntToHex(to_address - from_address, 8)
    else
      edit1.Text := IntToStr(integer(to_address - from_address));
  end;
end;

initialization
  {$i Changeoffsetunit.lrs}

end.
