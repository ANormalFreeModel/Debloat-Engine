unit frmIDTunit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, ComCtrls, CEFuncProc, NewKernelHandler, StdCtrls, LResources,
  commonTypeDefs, betterControls;

type
  tfrm_idt = class(TForm)
    tv_idt: TTreeView;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
  private
    procedure dissect_id_tentry(entry: uint64; var offset_0_15: word;
      var segmentselector: word; var idttype: byte; var dpl: byte; var p: byte; var offset_16_31: word);
  public
  end;

implementation

uses DBK32functions, ProcessHandlerUnit;

resourcestring
  rs_idt_not_present = 'not present';
  rs_idt_task_gate = 'task gate';
  rs_idt16bit_interrupt_gate = '16-bit interrupt gate';
  rs_idt16_biy_trap_gate = '16-bit trap gate';
  rs_idt32bit_interrupt_gate = '32-bit interrupt gate';
  rs_idt32_biy_trap_gate = '32-bit trap gate';
  rs_idt_unkown_idt = 'unknown IDT';
  rs_idtdpl = ' DPL=';

procedure tfrm_idt.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure tfrm_idt.dissect_id_tentry(entry: uint64; var offset_0_15: word;
  var segmentselector: word; var idttype: byte; var dpl: byte; var p: byte; var offset_16_31: word);
begin
  offset_0_15 := entry and $ffff;
  segmentselector := (entry shr 16) and $ffff;
  idttype := (entry shr (32 + 8)) and $1f;
  dpl := (entry shr (32 + 13)) and $3;
  p := (entry shr (32 + 15)) and 1;
  offset_16_31 := (entry shr (32 + 16)) and $ffff;
end;

procedure tfrm_idt.FormCreate(Sender: TObject);
var
  limit: word;
  address: qword;
  x: puint64_array;
  i: integer;
  br: PtrUInt;

  offset_0_15: word;
  segmentselector: word;
  idttype: byte;
  dpl: byte;
  p: byte;
  offset_16_31: word;

  title: string;
begin
  {$ifdef windows}
  getidts(@address,1);
  limit:=256;

  getmem(x,8*limit);
  try
    dbk32functions.rpm(processhandle,pointer(address),@x[0],limit*8,br);

    i:=0;
    for i:=0 to 255 do
    begin
      dissect_id_tentry(x[i], offset_0_15, segmentselector, idttype, dpl, p, offset_16_31);

      title:=inttostr(i)+' : ';
      if p=0 then
        title:=title+rs_idt_not_present
      else
      case idttype of
        5: title:=title+rs_idt_task_gate;
        6: title:=title+rs_idt16bit_interrupt_gate;
        7: title:=title+rs_idt16_biy_trap_gate;
       14: title:=title+rs_idt32bit_interrupt_gate;
       15: title:=title+rs_idt32_biy_trap_gate;
       else title:=title+rs_idt_unkown_idt;
      end;

      if p=1 then
      begin
        title:=title+' ('+inttohex(segmentselector,4)+':';
        if idttype=5 then
          title:=title+'xxxxxxxx)'
        else
          title:=title+inttohex(offset_0_15+(offset_16_31 shl 16),8)+')';

        title:=title+rs_idtdpl+inttostr(DPL);
      end;
      tv_idt.Items.Add(nil,title);
    end;
  finally
    freememandnil(x);
  end;
  {$endif}
end;

initialization
  {$i frmIDTunit.lrs}

end.
