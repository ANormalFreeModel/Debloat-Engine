unit Valuechange;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms, Dialogs,
  StdCtrls, LResources, ExtCtrls, commonTypeDefs, NewKernelHandler, CEFuncProc, betterControls;

type

  t_value_change_form = class(TForm)
    Button1: TButton;
    Button2: TButton;
    cb_var_type: TComboBox;
    Panel1: TPanel;
    ValueText: TEdit;
    cb_unicode: TCheckBox;
    procedure button2_click(Sender: TObject);
    procedure cb_unicode_change(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure cb_var_type_change(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
  private
    faddress: ptrUint;
    fvartype: byte;
    fvartype2: t_variable_type;
    procedure Updatevalue;
    procedure setaddress(x: ptrUint);
    procedure set_var_type(x: byte);
    procedure setvartype2(vt: t_variable_type);
    function get_var_type: t_variable_type;

    procedure set_unicode(x: boolean);
    function getunicode: boolean;
  public

    slength: integer;
    property Address: ptrUint read faddress write setaddress;
    property vtype: byte read fvartype write set_var_type;
    property VarType: t_variable_type read get_var_type write setVartype2;
    property unicode: boolean read getunicode write set_unicode;
  end;

var
  value_change_form: t_value_change_form;

implementation

uses ProcessHandlerUnit, parsers;

resourcestring
  rs_change_offset = 'Change offset %s';
  rs_part_of_the_string_is_unreadable = 'Part of the string is unreadable!';
  rs_unicode = 'Unicode';

function t_value_change_form.getunicode: boolean;
begin
  Result := cb_unicode.Checked;
end;

procedure t_value_change_form.set_unicode(x: boolean);
begin
  cb_unicode.Checked := x;
end;

procedure t_value_change_form.setaddress(x: ptrUint);
begin
  faddress := x;
  Caption := Format(rs_change_offset, [inttohex(x, 8)]);
  updatevalue;
end;

procedure t_value_change_form.setvartype2(vt: t_variable_type);
begin

  case vt of
    vt_byte: cb_var_type.ItemIndex := 0;
    vt_word: cb_var_type.ItemIndex := 1;
    vt_dword: cb_var_type.ItemIndex := 2;
    vtQword: cb_var_type.ItemIndex := 3;
    vt_single: cb_var_type.ItemIndex := 4;
    vt_double: cb_var_type.ItemIndex := 5;
    vtString, vtUnicodeString:
    begin
      cb_var_type.ItemIndex := 6;
      cb_unicode.Checked := vt = vtUnicodeString;
    end;

    vt_byte_array: cb_var_type.ItemIndex := 7;
  end;

  updatevalue;
end;

function t_value_change_form.get_var_type: t_variable_type;
begin
  Result := vt_byte;
  case cb_var_type.ItemIndex of
    0: Result := vt_byte;
    1: Result := vt_word;
    2: Result := vt_dword;
    3: Result := vtQword;
    4: Result := vt_single;
    5: Result := vt_double;
    6: if cb_unicode.Checked then Result := vtUnicodeString
      else
        Result := vtString;
    7: Result := vt_byte_array;
  end;
end;

procedure t_value_change_form.set_var_type(x: byte);
begin
  fvartype := x;

  case x of
    0: cb_var_type.ItemIndex := 0;
    1: cb_var_type.ItemIndex := 1;
    2: cb_var_type.ItemIndex := 2;
    6: cb_var_type.ItemIndex := 3;
    4: cb_var_type.ItemIndex := 4;
    5: cb_var_type.ItemIndex := 5;
    7: cb_var_type.ItemIndex := 6;
  end;

  updatevalue;
end;

procedure t_value_change_form.UpdateValue;
var
  value1: byte;
  value2: word;
  value3: dword;
  value4: single;
  value5: double;
  value6: int64;

  Read: ptruint;

  s: pchar;
  ws: pwchar;
begin
  value4 := 0;
  value5 := 0;

  case cb_var_type.ItemIndex of
    0: begin
      {$ifdef net}
            readprocessmemorynet(0,pointer(address),addr(value1),1,read);
      {$else}
      readprocessmemory(processhandle, pointer(address), addr(value1), 1, Read);
      {$endif}
      if unicode then
        valuetext.Text := IntToHex(value1, 2)
      else
        valuetext.Text := IntToStr(value1);

      cb_unicode.Visible := True;
      cb_unicode.Caption := 'Hexadecimal';
    end;

    1: begin
      {$ifdef net}
            readprocessmemorynet(0,pointer(address),addr(value2),2,read);
      {$else}
      readprocessmemory(processhandle, pointer(address), addr(value2), 2, Read);
      {$endif}

      if unicode then
        valuetext.Text := IntToHex(value2, 4)
      else
        valuetext.Text := IntToStr(value2);

      cb_unicode.Visible := True;
      cb_unicode.Caption := 'Hexadecimal';
    end;

    2: begin
      {$ifdef net}
            readprocessmemorynet(0,pointer(address),addr(value3),4,read);
      {$else}
      readprocessmemory(processhandle, pointer(address), addr(value3), 4, Read);
      {$endif}
      if unicode then
        valuetext.Text := IntToHex(value3, 8)
      else
        valuetext.Text := IntToStr(value3);

      cb_unicode.Visible := True;
      cb_unicode.Caption := 'Hexadecimal';
    end;

    3: begin
      {$ifdef net}
            readprocessmemorynet(0,pointer(address),addr(value6),8,read);
      {$else}
      readprocessmemory(processhandle, pointer(address), addr(value6), 8, Read);
      {$endif}
      if unicode then
        valuetext.Text := IntToHex(value6, 16)
      else
        valuetext.Text := IntToStr(value6);

      cb_unicode.Visible := True;
      cb_unicode.Caption := 'Hexadecimal';
    end;

    4: begin
      {$ifdef net}
            readprocessmemorynet(0,pointer(address),addr(value4),4,read);
      {$else}
      readprocessmemory(processhandle, pointer(address), addr(value4), 4, Read);
      {$endif}
      valuetext.Text := FloatToStr(value4);

      cb_unicode.Visible := False;
    end;

    5: begin
      {$ifdef net}
            readprocessmemorynet(0,pointer(address),addr(value5),8,read);
      {$else}
      readprocessmemory(processhandle, pointer(address), addr(value5), 8, Read);
      {$endif}
      valuetext.Text := floatToStr(value5);

      cb_unicode.Visible := False;
    end;

    6: begin
      if unicode then
      begin
        getmem(ws, slength * 2 + 2);
        {$ifdef net}
              readprocessmemorynet(0,pointer(address),ws,slength*2,read);
        {$else}
        readprocessmemory(processhandle, pointer(address), ws, slength * 2, Read);
        {$endif}

        ws[slength] := #0;
        ValueText.Text := ws;

        freememandnil(ws);

      end
      else
      begin
        getmem(s, slength + 1);
        {$ifdef net}
              readprocessmemorynet(0,pointer(address),s,slength,read);
        {$else}
        readprocessmemory(processhandle, pointer(address), s, slength, Read);
        {$endif}

        s[slength] := #0;
        ValueText.Text := s;

        freememandnil(s);

      end;

      cb_unicode.Visible := True;
      cb_unicode.Caption := rs_unicode;
    end;

    7: begin
      {$ifdef net}
            readprocessmemorynet(0,pointer(address),addr(value1),1,read);
      {$else}
      readprocessmemory(processhandle, pointer(address), addr(value1), 1, Read);
      {$endif}
      ValueText.Text := inttohex(value1, 2);

      cb_unicode.Visible := False;
      cb_unicode.Caption := rs_unicode;
    end;
  end;
end;

procedure t_value_change_form.button2_click(Sender: TObject);
begin
  modalresult := mrCancel;
end;

procedure t_value_change_form.cb_unicode_change(Sender: TObject);
var
  v: qword;
  digits: integer;
begin
  try
    if cb_unicode.Checked then
    begin
      v := StrToInt64(valuetext.Text);

      case VarType of
        vt_byte: digits := 2;
        vt_word: digits := 4;
        vt_dword: digits := 8;
        vtQword: digits := 16;
      end;

      valuetext.Text := IntToHex(v, digits);
    end
    else
    begin
      v := StrToInt('$' + valuetext.Text);
      valuetext.Text := IntToStr(v);
    end;
  except
  end;
end;

procedure t_value_change_form.FormShow(Sender: TObject);
begin

  valuetext.SetFocus;
  valuetext.SelectAll;
end;

procedure t_value_change_form.Button1Click(Sender: TObject);
var
  Write: ptruint;
  newvalue1: byte;
  newvalue2: word;
  newvalue3: dword;
  newvalue4: single;
  newvalue5: double;
  newvalue6: int64;

  {$ifndef net}
  newvalue7: Tbytes;
  {$endif}
  newstring: array of byte;
  i: integer;

  newvaluest: string;
  fs: TFormatSettings;
begin
  newvaluest := valuetext.Text;

  if cb_unicode.Checked and (cb_var_type.ItemIndex in [0, 1, 2, 3]) then
    newvaluest := '$' + newvaluest;

  val(newvaluest, newvalue1, i);
  val(newvaluest, newvalue2, i);
  val(newvaluest, newvalue3, i);

  val(newvaluest, newvalue4, i);
  val(newvaluest, newvalue5, i);
  val(newvaluest, newvalue6, i);
  Write := i;

  fs := DefaultFormatSettings;

  case cb_var_type.ItemIndex of
    0: writeprocessmemory(processhandle, pointer(address), addr(newvalue1), 1, Write);
    1: writeprocessmemory(processhandle, pointer(address), addr(newvalue2), 2, Write);
    2: writeprocessmemory(processhandle, pointer(address), addr(newvalue3), 4, Write);
    3: writeprocessmemory(processhandle, pointer(address), addr(newvalue6), 8, Write);
    4: begin
      try
        newvalue4 := StrToFloat(valuetext.Text, fs);
      except
        if fs.DecimalSeparator = '.' then
          fs.DecimalSeparator := ','
        else
          fs.DecimalSeparator := '.';

        try
          newvalue4 := StrToFloat(valuetext.Text, fs);

        except
          exit;
        end;
      end;

      writeprocessmemory(processhandle, pointer(address), addr(newvalue4), 4, Write);
    end;

    5: begin
      try
        newvalue5 := StrToFloat(valuetext.Text, fs);
      except
        if fs.DecimalSeparator = '.' then
          fs.DecimalSeparator := ','
        else
          fs.DecimalSeparator := '.';

        try
          newvalue5 := StrToFloat(valuetext.Text, fs);

        except
          exit;
        end;
      end;

      writeprocessmemory(processhandle, pointer(address), addr(newvalue5), 8, Write);
    end;

    6: begin
      setlength(newstring, length(ValueText.Text));
      for i := 1 to length(ValueText.Text) do
        newstring[i - 1] := Ord(ValueText.Text[i]);

      writeprocessmemory(processhandle, pointer(address), newstring,
        length(ValueText.Text), Write);

    end;

    7: begin

      convert_string_to_bytes(Valuetext.Text, True, newvalue7, True);
      setlength(newstring, length(newvalue7));
      for i := 0 to length(newvalue7) - 1 do
      begin

        if newvalue7[i] < 0 then
        begin
          Write := 0;
          readprocessmemory(processhandle, pointer(address + i),
            addr(newstring[i]), 1, Write);
          if Write <> 1 then
            raise Exception.Create(rs_part_of_the_string_is_unreadable);

          if newvalue7[i] <> -1 then
          begin

            newstring[i] :=
              (((not (newvalue7[i] shr 8)) and $ff) and newstring[i]) or (newvalue7[i] and $ff);
          end;
        end
        else
          newstring[i] := newvalue7[i];

      end;
      writeprocessmemory(processhandle, pointer(address), newstring,
        length(newstring), Write);
    end;
  end;

  modalresult := mrOk;
end;

procedure t_value_change_form.cb_var_type_change(Sender: TObject);
begin
  updatevalue;
end;

procedure t_value_change_form.FormCreate(Sender: TObject);
begin

  cb_var_type.ItemIndex := 0;
end;

procedure t_value_change_form.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  Action := caFree;
end;

initialization
  {$i Valuechange.lrs}

end.
