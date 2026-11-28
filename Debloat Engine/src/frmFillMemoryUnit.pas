unit frmFillMemoryUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, math,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls,
  Forms, Dialogs, StdCtrls, CEFuncProc, NewKernelHandler, LResources, ExtCtrls, betterControls;

type

  tfrm_fill_memory = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Edit1: TEdit;
    Edit2: TEdit;
    Edit3: TEdit;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    procedure Button1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
  public
  end;

var
  frm_fill_memory: tfrm_fill_memory;

implementation

uses ProcessHandlerUnit;

resourcestring
  rs_please_fill_in_a_valid_from_address = 'Please fill in a valid ''From'' address';
  rs_please_fill_in_a_valid_to_address = 'Please fill in a valid ''To'' address';
  rs_please_fill_in_a_valid_fill_value = 'Please fill in a valid ''Fill'' value';
  rs_fm_region_too_large = 'Region too large';

procedure tfrm_fill_memory.Button1Click(Sender: TObject);
var
  start, stop: ptrUint;
  Count: qword;
  count2: dword;
  temp: dword;
  fillvalue: byte;
  buf: array of byte;
  actualwritten: dword;
begin

  try
    start := strtoint64('$' + edit1.Text);
  except
    raise Exception.Create(rs_please_fill_in_a_valid_from_address);
  end;

  try
    stop := strToInt64('$' + edit2.Text);
  except
    raise Exception.Create(rs_please_fill_in_a_valid_to_address);
  end;

  try
    fillvalue := StrToInt('$' + edit3.Text);
  except
    raise Exception.Create(rs_please_fill_in_a_valid_fill_value);
  end;

  Count := stop - start + 1;
  if integer(Count) < 0 then
  begin
    temp := stop;
    stop := start;
    start := temp;
  end;
  Count := stop - start + 1;

  setlength(buf, Count);
  fillmemory(@buf[0], Count, fillvalue);

  count2 := Count;
  if Count <> count2 then raise Exception.Create(rs_fm_region_too_large);

  RewriteCode(processhandle, start, @buf[0], count2);

  modalresult := mrOk;
end;

procedure tfrm_fill_memory.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure tfrm_fill_memory.FormCreate(Sender: TObject);
begin

end;

procedure tfrm_fill_memory.FormShow(Sender: TObject);
begin
  constraints.MinWidth := max(panel2.Width, panel1.Width) + 6;
end;

initialization
  {$i frmFillMemoryUnit.lrs}

end.
