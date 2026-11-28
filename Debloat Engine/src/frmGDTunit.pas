unit frmGDTunit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, ComCtrls, LResources, CEFuncProc, NewKernelHandler, commonTypeDefs, betterControls;

resourcestring
  rs_gdt_code_segment = 'Code Segment';
  rs_gdt_data_segment = 'Data Segment';
  rs_gdt_system_segment = 'System Segment';
  rs_gdt_not_present = 'Not present';
  rs_gdt_accessed = 'Accessed=';
  rs_gdt_writable = 'Writable=';
  rs_gdt_expansion_direction = 'Expansion direction=';
  rs_gdt_readable = 'Readable=';
  rs_gdt_conforming = 'Conforming=';
  rs_gdtdpl = 'DPL=';
  rs_gdtavl = 'AVL=';
  rs_gdt_read_error = 'Read error';

type
  tfrm_gd_tinfo = class(TForm)
    TreeView1: TTreeView;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
  private
    procedure dissect_gd_tentry(entry: uint64; var segmentlimit_0_15: word;
      var baseaddress_0_23: dword; var segmenttype: byte; var dpl: byte; var p: byte;
      var segmentlimit_16_19: byte; var AVL: byte; var bigordefault: byte;
      var gran: byte; var baseaddress_24_31: byte);
  public
  end;

implementation

uses DBK32functions, ProcessHandlerUnit, Globals;

procedure tfrm_gd_tinfo.dissect_gd_tentry(entry: uint64; var segmentlimit_0_15: word;
  var baseaddress_0_23: dword; var segmenttype: byte; var dpl: byte; var p: byte;
  var segmentlimit_16_19: byte; var AVL: byte; var bigordefault: byte;
  var gran: byte; var baseaddress_24_31: byte);
begin
  segmentlimit_0_15 := entry and $ffff;
  baseaddress_0_23 := (entry shr 16) and $ffffff;
  segmenttype := (entry shr (32 + 8)) and $1f;
  dpl := (entry shr (32 + 13)) and 3;
  p := (entry shr (32 + 15)) and 1;
  segmentlimit_16_19 := (entry shr (32 + 16)) and $f;
  avl := (entry shr (32 + 20)) and 1;
  bigordefault := (entry shr (32 + 22)) and 1;
  gran := (entry shr (32 + 23)) and 1;
  baseaddress_24_31 := (entry shr (32 + 24)) and $ff;
end;

procedure tfrm_gd_tinfo.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  action := cafree;
end;

procedure tfrm_gd_tinfo.FormCreate(Sender: TObject);
var
  limit: word;
  address: ptrUint;

  x: puint64_array;

  i: integer;
  br: PtrUInt;
  t: ttreenode;

  segmentlimit_0_15: word;
  baseaddress_0_23: dword;
  segmenttype: byte;
  dpl: byte;
  p: byte;
  segmentlimit_16_19: byte;
  AVL: byte;
  bigordefault: byte;
  gran: byte;
  baseaddress_24_31: byte;

  seglimit: dword;
  baseaddress: dword;

  segtype: integer;

  title: string;

  aa, bb: uint64;
begin
  limit := 0;
  {$ifdef windows}
  address:=getgdt(@limit);

  outputdebugstring(format('gdt limit = %d',[limit]));

  getmem(x,limit*8);
  try
    dbk32functions.RPM(processhandle,pointer(address),x,limit*8,br);

    if br>0 then
    begin
      for i:=0 to (limit div 8)-1 do
      begin
        dissect_gd_tentry(x[i],segmentlimit_0_15,baseaddress_0_23, segmenttype, dpl,p, segmentlimit_16_19,avl,bigordefault,gran, baseaddress_24_31);

        title:=inttohex(8*i,4)+': ';
        if p=1 then
        begin
          if (segmenttype shr 4)=1 then
          begin
            if ((segmenttype shr 3) and 1)=1 then
            begin
              title:=title+rs_gdt_code_segment;
              segtype:=1;
            end
            else
            begin
              segtype:=0;
              title:=title+rs_gdt_data_segment;
            end;

          end else
          begin
            segtype:=2;
            title:=title+rs_gdt_system_segment;
          end;

          baseaddress:=baseaddress_0_23+(baseaddress_24_31 shl 24);
          seglimit:=segmentlimit_0_15+(segmentlimit_16_19 shl 16);
          if gran=1 then
            seglimit:=seglimit*4096+$FFF;

          title:=title+' ('+inttohex(baseaddress,8)+' - '+inttohex(baseaddress+seglimit,8)+')';
        end
        else title:=rs_gdt_not_present;

        t:=treeview1.Items.Add(nil,title);

        if p=1 then
        begin
          if segtype in [0,1] then
            treeview1.items.addchild(t,rs_gdt_accessed+inttostr(segmenttype and 1));

          if segtype = 0 then
          begin
            treeview1.items.addchild(t,rs_gdt_writable+inttostr((segmenttype shr 1) and 1));
            treeview1.items.addchild(t,rs_gdt_expansion_direction+inttostr((segmenttype shr 2) and 1));
          end;

          if segtype = 1 then
          begin
            treeview1.items.addchild(t,rs_gdt_readable+inttostr((segmenttype shr 1) and 1));
            treeview1.items.addchild(t,rs_gdt_conforming+inttostr((segmenttype shr 2) and 1));
          end;

          treeview1.items.addchild(t,rs_gdtdpl+inttostr(dpl));
          treeview1.items.addchild(t,rs_gdtavl+inttostr(AVL));
        end;
      end;

    end else showmessage(rs_gdt_read_error);

  finally
    freememandnil(x);
  end;

  {$endif}

end;

initialization
  {$i frmGDTunit.lrs}

end.
