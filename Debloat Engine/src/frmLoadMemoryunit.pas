unit frmLoadMemoryunit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, CEFuncProc, StdCtrls, NewKernelHandler, LResources, ExtCtrls, betterControls;

type
  tbarray = array of byte;

type

  tfrm_load_memory = class(TForm)
    Button1: TButton;
    Button2: TButton;
    edit_address: TEdit;
    Label1: TLabel;
    ListBox1: TListBox;
    Button3: TButton;
    Panel1: TPanel;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure Button1Click(Sender: TObject);
    procedure ListBox1Click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
  private
    size: integer;
    datafile: tfilestream;
    buf: array of tbarray;
  public
    procedure Showmodal(filename: string); overload;
  end;

var
  frm_load_memory: tfrm_load_memory;

implementation

uses ProcessHandlerUnit, Parsers;

resourcestring
  str_invalid_file = 'This is a invalid memory region file. I''ll assume this file has no header data';
  rs_load_into_memory = 'Load %s into memory';
  rs_wrote_bytes_out_of = 'Wrote %d bytes out of %d';
  rs_not_all_the_memory_can_be_written_in_the_current_memory_region =
    'Not all the memory ' + 'can be written in the current memory region. Do you want to force as '
    + 'much as possible into the given region and just discard what can not be '
    + 'written? (Really bad idea)';

type
  Tregion = class
  public
    from_address, to_address: ptrUint;
    constructor Create(fa, ta: ptrUint);
  end;

constructor TRegion.Create(fa, ta: ptrUint);
begin
  from_address := fa;
  to_address := ta;
  inherited Create;
end;

procedure tfrm_load_memory.Showmodal(filename: string);
var
  check: pchar;
  temp: qword;
  i: integer;
begin

  Caption := Format(rs_load_into_memory, [extractfilename(filename)]);

  try
    datafile := tfilestream.Create(filename, fmopenread);
    getmem(check, 12);
    datafile.ReadBuffer(check^, 11);
    check[11] := #0;

    if check = 'DEBLOATENGINE' then
    begin

      temp := 0;
      datafile.ReadBuffer(temp, 4);
      case temp of
        1:
        begin
          datafile.ReadBuffer(temp, 4);

          size := datafile.Size - datafile.Position;
          listbox1.Items.AddObject(inttohex(temp, 8) + '-' + inttohex(temp + size - 1, 8),
            tregion.Create(temp, temp + size));

          setlength(buf, 1);
          setlength(buf[0], size);
          datafile.ReadBuffer(buf[0][0], size);
        end;

        2:
        begin
          i := 0;
          while datafile.Position < datafile.Size do
          begin
            temp := 0;
            datafile.ReadBuffer(temp, 4);
            datafile.readbuffer(size, 4);
            setlength(buf, length(buf) + 1);
            setlength(buf[length(buf) - 1], size);
            datafile.ReadBuffer(buf[length(buf) - 1][0], size);
            listbox1.items.addobject(inttohex(temp, 8) + '-' + inttohex(temp + size - 1, 8),
              tregion.Create(temp, temp + size));
          end;
        end;

        3:
        begin
          i := 0;
          while datafile.Position < datafile.Size do
          begin
            datafile.ReadBuffer(temp, 8);
            datafile.readbuffer(size, 4);
            setlength(buf, length(buf) + 1);
            setlength(buf[length(buf) - 1], size);
            datafile.ReadBuffer(buf[length(buf) - 1][0], size);
            listbox1.items.addobject(inttohex(temp, 8) + '-' + inttohex(temp + size - 1, 8),
              tregion.Create(temp, temp + size));
          end;
        end
        else
        begin
          datafile.Position := 0;
          size := datafile.size;
          listbox1.items.addobject('00000000-' + inttohex(size - 1, 8), tregion.Create(0, size));

          setlength(buf, 1);
          setlength(buf[0], size);
          datafile.readbuffer(buf[0][0], size);
          raise Exception.Create(str_invalid_file);
        end;

      end;

    end
    else
    begin
      datafile.Position := 0;
      size := datafile.size;
      listbox1.items.addobject('00000000-' + inttohex(size - 1, 8), tregion.Create(0, size));

      setlength(buf, 1);
      setlength(buf[0], size);
      datafile.readbuffer(buf[0][0], size);
    end;

  finally
    if datafile <> nil then
      datafile.Free;

    freememandnil(check);
  end;

  listbox1.ItemIndex := 0;
  listbox1.onclick(listbox1);

  inherited showmodal;
end;

procedure tfrm_load_memory.FormClose(Sender: TObject; var Action: TCloseAction);
var
  i: integer;
begin
  for i := 0 to listbox1.items.Count - 1 do
    tregion(listbox1.Items.Objects[i]).Free;

  for i := 0 to length(buf) - 1 do
    setlength(buf[i], 0);
  setlength(buf, 0);

  action := cafree;
end;

procedure tfrm_load_memory.Button1Click(Sender: TObject);
var
  address, check: dword;
  i: integer;
  s: dword;
  x: tbarray;
begin
  for i := 0 to length(buf) - 1 do
  begin
    x := buf[i];
    s := length(buf[i]);
    if not RewriteCode(processhandle, tregion(listbox1.items.objects[i]).from_address, @x[0], s) then
    begin
      if MessageDlg(rs_not_all_the_memory_can_be_written_in_the_current_memory_region,
        mtConfirmation, [mbNo, mbYes], 0) = mrYes then
      begin
        s := length(buf[i]);
        RewriteCode(processhandle, tregion(listbox1.items.objects[i]).from_address, @x[0], s, True);
        ShowMessage(Format(rs_wrote_bytes_out_of, [s, length(buf[i])]));
      end;
    end;
  end;

  modalresult := mrOk;
end;

procedure tfrm_load_memory.ListBox1Click(Sender: TObject);
begin
  if listbox1.ItemIndex <> -1 then
  begin
    edit_address.Text := inttohex(tregion(listbox1.items.objects[listbox1.ItemIndex]).from_address, 8);
  end;
end;

procedure tfrm_load_memory.Button3Click(Sender: TObject);
var
  delta: ptruint;
begin
  if listbox1.ItemIndex <> -1 then
  begin
    delta := str_to_q_word_ex('$' + edit_address.Text) - tregion(
      listbox1.items.objects[listbox1.ItemIndex]).from_address;
    Inc(tregion(listbox1.items.objects[listbox1.ItemIndex]).from_address, delta);
    Inc(tregion(listbox1.items.objects[listbox1.ItemIndex]).to_address, delta);
    listbox1.Items[listbox1.ItemIndex] :=
      inttohex(tregion(listbox1.items.objects[listbox1.ItemIndex]).from_address, 8) +
      '-' + inttohex(tregion(listbox1.items.objects[listbox1.ItemIndex]).to_address, 8);
  end;
end;

initialization
  {$i frmLoadMemoryunit.lrs}

end.
