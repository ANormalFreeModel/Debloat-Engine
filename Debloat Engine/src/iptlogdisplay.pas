unit iptlogdisplay;

{$mode ObjFPC}{$H+}

interface

uses
  {$ifdef windows}windows,{$endif} ProcessHandlerUnit, Classes, SysUtils, LResources, Forms, Controls,
  Graphics, Dialogs, StdCtrls, ComCtrls, ExtCtrls, Menus, betterControls,
  libipt, pagemap, Contnrs, syncobjs, maps;

type

  {$ifdef windows}

  tip_list=record
    list: pqword;
    listpos: dword;
    listsize: integer;
  end;
  pip_list=^tip_list;
  ppip_list=^pip_list;

  tipt_log_loader_command=(ill_get_current_range, ill_get_previous_range, ill_get_next_range, ill_get_all);
  tipt_log_loader_command_data=record
    command: tipt_log_loader_command;
  end;
  pipt_log_loader_command_data=^tipt_log_loader_command_data;

  tipt_log_data_ready_event=procedure(sender: TObject; log: ppip_list; count: integer) of object;

  tipt_log_loader=class(TThread)
  private
    hascommand: TEvent;
    commands_cs: TCriticalSection;
    commands: TQueue;
    f_on_data_ready: tipt_log_data_ready_event;
    pagemap: t_page_map;

    rangelist: TFPList;
    currentrange: integer;

    data: ppip_list;
    datapos: integer;
    datasize: integer;

    logname: string;
    iptlog: pointer;
    logsize: qword;

    progress:qword;

    ipt_config: pt_config;
    decoder: ppt_insn_decoder;
    callback_image: PPT_Image;

    procedure cleardata;
    procedure do_data_ready;

    procedure get_current_range_internal(skipdonenotification: boolean=false);
    procedure get_previous_range_internal;
    procedure get_next_range_internal;
    procedure get_all_internal;

  protected
    procedure TerminatedSet; override;
  public

    stopprocessing: boolean;
    ripseen: tmap;

    procedure get_current_range;
    procedure get_previous_range;
    procedure get_next_range;
    procedure getAll;

    procedure execute; override;
    constructor Create(_logname: string; _iptlog: pointer; _logsize: dword);
    destructor destroy; override;
    property on_data_ready: tipt_log_data_ready_event read f_on_data_ready write f_on_data_ready;
  end;
  {$endif}
  tfrm_ipt_log_display = class(TForm)
    btn_fetch_more: TButton;
    btn_fetch_all: TButton;
    lbl_count: TLabel;
    lv_results: TListView;
    MainMenu: TMainMenu;
    miFile: TMenuItem;
    miSavetoFile: TMenuItem;
    ButtonPanel: TPanel;
    Progressbar: TProgressBar;
    Timer1: TTimer;

    procedure btn_fetch_more_click(Sender: TObject);
    procedure btn_fetch_all_click(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure lv_results_data(Sender: TObject; Item: TListItem);
    procedure lv_results_dbl_click(Sender: TObject);
    procedure Timer1Timer(Sender: TObject);
  private
    {$ifdef windows}
    logloader: tipt_log_loader;

    iptracedata: ppip_list;
    iptracedatacount: integer;

    totalcount: qword;

    ripseen: TMap;
    fetching_data: boolean;
    stop_ip: ptruint;
    procedure cleardata;
    procedure log_loader_data_ready(sender: TObject; log: ppip_list; count: integer);
    {$endif}
  public
    procedure loadlog(logname: string; iptlog: pointer; size: dword; end_at_ip: ptruint = 0);

  end;

implementation

uses Math, cefuncproc, disassembler, MemoryBrowserFormUnit, symbolhandler;

{$ifdef windows}
function ipt_read_memory(buffer: PByte; size: SIZE_T; asid: PPT_ASID; ip: uint64; context: pointer): integer; cdecl;
var
  br: ptruint;
  self: tipt_log_loader;
  pi: PPageInfo;
  b: pbyte;
begin
  result:=0;

  self:=tipt_log_loader(context);

  pi:=self.pagemap.GetPageInfo(ip shr 12);
  b:=nil;
  if pi=nil then
  begin
    getmem(b,4096);
    if not readprocessmemory(processhandle, pointer(ip and $fffffffffffff000), b,4096,br) then
    begin
      freemem(b);
      b:=nil;
    end;
    self.pagemap.Add(ip shr 12, b);
  end
  else
    b:=pbyte(pi^.data);

  if b=nil then exit(0);

  if (ip and $fff)+size>$1000 then
  begin
    result:=$1000-(ip and $fff);
    copymemory(buffer, @b[ip and $fff], result);

    size:=size-result;
    ip:=ip+result;
    result:=result+ipt_read_memory(@buffer[result], size, asid, ip, context);
  end
  else
  begin
    copymemory(buffer, @b[ip and $fff], size);
    result:=size;
  end;

end;

procedure tipt_log_loader.do_data_ready;
begin
  if assigned(f_on_data_ready) then
    f_on_data_ready(self, data,datapos+1);

  data:=nil;
end;

procedure tipt_log_loader.cleardata;
var i: integer;
begin
  if data<>nil then
  begin
    for i:=0 to datapos-1 do
    begin
      freemem(data[i]^.list);
      freemem(data[i]);
    end;

    freemem(data);
    data:=nil;
  end;
end;

procedure tipt_log_loader.get_current_range_internal(skipdonenotification: boolean=false);
var
  insn: pt_insn;
  di: integer;
  counter: qword;

  ripcounter: pqword;
  val1: qword=1;
  i: integer;
begin
  if data=nil then
  begin

    datasize:=4;
    getmem(data, 4*sizeof(pip_list));
    datapos:=0;

    data[0]:=getmem(sizeof(tip_list));
    data[0]^.listpos:=0;
    data[0]^.listsize:=1024;
    data[0]^.list:=getmem(1024*8);
  end;

  di:=datapos;

  counter:=0;
  ripseen.clear;

  if (rangelist.count>0) and (currentrange>=0) and (pt_insn_sync_set(decoder, qword(rangelist[currentrange]))>=0) then
  repeat
    zeromemory(@insn,sizeof(insn));
    while (pt_insn_next(decoder, @insn, sizeof(insn))>=0) do
    begin
      if  insn.iclass=ptic_error then
        insn.ip:=0;

      ripcounter:=ripseen.GetDataPtr(insn.ip);
      if ripcounter<>nil then
        inc(ripcounter^)
      else
        ripseen.Add(insn.ip, val1);

      data[di]^.list[data[di]^.listpos]:=insn.ip;
      inc(data[di]^.listpos);
      if data[di]^.listpos=data[di]^.listsize then
      begin

        inc(datapos);
        if datapos>=datasize then
        begin
          datasize:=datasize*2;
          ReAllocMem(data,datasize*sizeof(pip_list));
        end;

        data[datapos]:=getmem(sizeof(tip_list));
        data[datapos]^.listpos:=0;
        data[datapos]^.listsize:=min(8388608, data[di]^.listsize*2);
        data[datapos]^.list:=getmem(data[datapos]^.listsize*8);;

        di:=datapos;
      end;

      inc(counter);
      if counter mod 512=0 then
      begin
        pt_insn_get_offset(decoder, @progress);

        if terminated or stopprocessing then break;
      end;
    end;
  until pt_insn_sync_forward(decoder)<0;

  if (not terminated) and (not skipdonenotification) then
    Synchronize(@do_data_ready);
end;

procedure tipt_log_loader.get_previous_range_internal;
begin

  if currentrange<=0 then
  begin
    Synchronize(@do_data_ready)
  end
  else
  begin
    dec(currentrange);
    get_current_range_internal;
  end;
end;

procedure tipt_log_loader.get_next_range_internal;
begin

  if currentrange>=rangelist.count-1 then
  begin
    Synchronize(@do_data_ready)
  end
  else
  begin
    inc(currentrange);
    get_current_range_internal;
  end;
end;

procedure tipt_log_loader.get_all_internal;
begin
  currentrange:=0;
  get_current_range_internal;
end;

procedure tipt_log_loader.get_current_range;
var c: pipt_log_loader_command_data;
begin
  c:=getmem(sizeof(tipt_log_loader_command_data));
  c^.command:=ill_get_current_range;
  commands_cs.Enter;
  commands.Push(c);
  hascommand.SetEvent;
  commands_cs.Leave;

end;

procedure tipt_log_loader.get_previous_range;
var c: pipt_log_loader_command_data;
begin
  c:=getmem(sizeof(tipt_log_loader_command_data));
  c^.command:=ill_get_previous_range;
  commands_cs.Enter;
  commands.Push(c);
  hascommand.SetEvent;
  commands_cs.Leave;

end;

procedure tipt_log_loader.get_next_range;
var c: pipt_log_loader_command_data;
begin
  c:=getmem(sizeof(tipt_log_loader_command_data));
  c^.command:=ill_get_next_range;
  commands_cs.Enter;
  commands.Push(c);
  hascommand.SetEvent;
  commands_cs.Leave;

end;

procedure tipt_log_loader.getAll;
var c: pipt_log_loader_command_data;
begin
  c:=getmem(sizeof(tipt_log_loader_command_data));
  c^.command:=ill_get_all;
  commands_cs.Enter;
  commands.Push(c);
  hascommand.SetEvent;
  commands_cs.Leave;
end;

procedure tipt_log_loader.execute;
var
  command: pipt_log_loader_command_data;
  o: qword;
  i: integer;
begin

  callback_image:=pt_image_alloc(pchar(logname));
  try
    pt_image_set_callback(callback_image,@ipt_read_memory,self);

    pt_config_init(@ipt_config);
    pt_cpu_read(@ipt_config.cpu);
    pt_cpu_errata(@ipt_config.errata, @ipt_config.cpu);

    ipt_config.beginaddress:=pointer(iptlog);
    ipt_config.endaddress:=ipt_config.beginaddress+logSize;

    decoder:=pt_insn_alloc_decoder(@ipt_config);

    if decoder<>nil then
    begin
      try
        pt_insn_set_image(decoder, callback_image);

        i:=pt_insn_sync_set(decoder,0);

        while pt_insn_sync_forward(decoder)>=0 do
        begin
          if pt_insn_get_sync_offset(decoder, @o)>=0 then
            rangelist.add(pointer(o));
        end;

        currentrange:=rangelist.count-1;

        while not terminated do
        begin
          hascommand.WaitFor(10000);
          if terminated then exit;

          repeat
            commands_cs.enter;
            command:=commands.Pop;
            commands_cs.leave;

            if command<>nil then
            begin
              stopprocessing:=false;
              case command^.command of
                ill_get_current_range:  get_current_range_internal;
                ill_get_previous_range: get_previous_range_internal;
                ill_get_next_range:     get_next_range_internal;
                ill_get_all:           get_all_internal;
              end;
            end;

            freemem(command);

          until (command=nil) or terminated;

        end;

      finally
        pt_insn_free_decoder(decoder);
        decoder:=nil;
      end;
    end;
  finally
    pt_image_free(callback_image);
    callback_image:=nil
  end;
end;

procedure tipt_log_loader.TerminatedSet;
begin
  if hascommand<>nil then
    hascommand.SetEvent;

  inherited TerminatedSet;
end;

destructor tipt_log_loader.destroy;
begin
  terminate;
  waitfor;

  if commands<>nil then
    freeandnil(commands);

  if commands_cs<>nil then
    freeandnil(commands_cs);

  if hascommand<>nil then
    freeandnil(hascommand);

  if pagemap<>nil then
    freeandnil(pagemap);

  cleardata;

  if rangelist<>nil then
    freeandnil(rangelist);

  if decoder<>nil then
  begin
    pt_insn_free_decoder(decoder);
    decoder:=nil;
  end;

  if callback_image<>nil then
  begin
    pt_image_free(callback_image);
    callback_image:=nil;
  end;

  if iptlog<>nil then
    FreeMemAndNil(iptlog);

  inherited destroy;
end;

constructor tipt_log_loader.Create(_logname: string; _iptlog: pointer; _logsize: dword);
begin
  commands:=TQueue.create;
  commands_cs:=TCriticalSection.create;
  hascommand:=TEvent.Create(nil,false,false,'');

  pagemap:=t_page_map.create;

  logname:=_logname;
  logsize:=_logsize;
  getmem(iptlog, logsize);
  copymemory(iptlog, _iptlog, logsize);

  rangelist:=TFPList.Create;

  inherited create(false);
end;
{$endif}

procedure tfrm_ipt_log_display.loadlog(logname: string; iptlog: pointer;
  size: dword; end_at_ip: ptruint = 0);
begin

  {$ifdef windows}
  if logloader<>nil then
  begin
    logloader.terminate;
    logloader.waitfor;
    freeandnil(logloader);
  end;
  ripseen.clear;
  cleardata;

  lv_results.items.count:=0;

  logloader:=tipt_log_loader.Create(logname, iptlog, size);
  logloader.ripseen:=ripseen;
  logloader.on_data_ready:=@log_loader_data_ready;

  logloader.get_current_range;

  lbl_count.caption:='0';
  btn_fetch_more.visible:=true;
  btn_fetch_all.visible:=false;

  btn_fetch_more.enabled:=false;
  btn_fetch_all.enabled:=false;
  lv_results.cursor:=crHourGlass;

  fetching_data:=true;

  stop_ip:=end_at_ip;
  {$endif}
end;

procedure tfrm_ipt_log_display.btn_fetch_more_click(Sender: TObject);
begin
  {$ifdef windows}

  btn_fetch_more.enabled:=false;
  btn_fetch_all.enabled:=false;
  lv_results.cursor:=crHourGlass;

  if logloader.currentrange>0 then
    logloader.get_previous_range
  else
  begin
    btn_fetch_more.visible:=false;
    btn_fetch_all.visible:=false;
  end;

  fetching_data:=true;
  {$endif}
end;

procedure tfrm_ipt_log_display.btn_fetch_all_click(Sender: TObject);
begin

  {$IFDEF WINDOWS}
  btn_fetch_more.enabled:=false;
  btn_fetch_all.enabled:=false;
  lv_results.cursor:=crHourGlass;

  btn_fetch_more.visible:=false;
  btn_fetch_all.visible:=false;

  logloader.getAll;

  fetching_data:=true;

  timer1.enabled:=true;
  Progressbar.visible:=true;
  {$ENDIF}
end;

{$IFDEF WINDOWS}
procedure tfrm_ipt_log_display.cleardata;
var i: integer;
begin
  if iptracedata<>nil then
  begin
    for i:=0 to iptracedatacount-1 do
      freemem(iptracedata[i]^.list);

    freemem(iptracedata);
    iptracedata:=nil
  end;
end;
{$ENDIF}

{$IFDEF WINDOWS}
procedure tfrm_ipt_log_display.log_loader_data_ready(sender: TObject; log: ppip_list; count: integer);
var oldtop: integer;
  oldindex: integer;
  vo: tpoint;

  i,j: integer;
  wasempty: boolean;

  lineheight: integer;
  r: trect;

  newentrycount: qword;
  diffentrycount: qword;
  found: boolean;

  delcount: integer;
begin

  fetching_data:=false;

  if log=nil then exit;

  wasempty:=lv_results.items.count=0;

  cleardata;

  newentrycount:=0;
  for i:=0 to count-1 do
    inc(newentrycount, log[i]^.listpos);

  if stop_ip<>0 then
  begin
    found:=false;

    while count>0 do
    begin
      while log[count-1]^.listpos>0 do
      begin
        if InRangeX(log[count-1]^.list[log[count-1]^.listpos-1], stop_ip-32, stop_ip+32) then
        begin
          found:=true;
          break;
        end;
        dec(log[count-1]^.listpos);
      end;

      if found then break;

      freemem(log[count-1]);
      dec(count);
    end;

    if not found then
    begin
      if logloader.currentrange>0 then
      begin
        btn_fetch_more.click;
        exit;
      end;
    end;
  end;

  newentrycount:=0;
  for i:=0 to count-1 do
    inc(newentrycount, log[i]^.listpos);

  totalcount:=newentrycount;

  diffentrycount:=newentrycount-lv_results.items.count;

  iptracedata:=log;
  iptracedatacount:=count;

  vo:=lv_results.ViewOrigin;
  oldindex:=lv_results.ItemIndex;

  if not wasempty then
  begin
    r:=lv_results.items[0].DisplayRect(drBounds);
    lineheight:=r.Height;
  end
  else
    lineheight:=0;

  lv_results.items.Count:=newentrycount;

  if oldindex<>-1 then
  begin
    lv_results.ItemIndex:=oldindex+diffentrycount;
    lv_results.items[lv_results.ItemIndex].Selected:=true;
    lv_results.selected:=lv_results.items[lv_results.ItemIndex];
    lv_results.ItemFocused:=lv_results.items[lv_results.ItemIndex];

    if lineheight<>0 then
    begin
      vo.y:=vo.y+lineheight*diffentrycount;
      lv_results.ViewOrigin:=vo;
    end;
  end;

  if wasempty then
  begin

    lv_results.Items[lv_results.items.count-1].MakeVisible(false);
    lv_results.itemindex:=lv_results.items.count-1;
  end;

  lbl_count.caption:=lv_results.items.Count.ToString;

  btn_fetch_more.enabled:=true;
  btn_fetch_all.enabled:=true;
  lv_results.cursor:=crHandPoint;

  Timer1.enabled:=false;
  Progressbar.visible:=false;

  if logloader.currentrange=0 then
  begin
    btn_fetch_more.visible:=false;
    btn_fetch_all.visible:=false;
  end;

end;
{$ENDIF}

procedure tfrm_ipt_log_display.FormClose(Sender: TObject; var CloseAction: TCloseAction);
begin
  {$IFDEF WINDOWS}
  if logloader<>nil then
    logloader.Terminate;

  closeaction:=cafree;
  {$ENDIF}
end;

procedure tfrm_ipt_log_display.FormCreate(Sender: TObject);
begin
  {$IFDEF WINDOWS}
  ripseen:=tmap.Create(ituPtrSize,sizeof(qword));

  load_form_position(self);
  if not lib_ipt_init then raise exception.create('Failure loading libipt');
  {$ENDIF}
end;

procedure tfrm_ipt_log_display.FormDestroy(Sender: TObject);
begin
  {$IFDEF WINDOWS}
  if logloader<>nil then
  begin
    logloader.terminate;
    logloader.waitfor;
    freeandnil(logloader);
  end;

  ripseen.free;

  cleardata;

  SaveFormPosition(Self);
  {$ENDIF}
end;

procedure tfrm_ipt_log_display.FormShow(Sender: TObject);
begin
  {$IFDEF WINDOWS}
  lv_results.Column[0].width:=canvas.TextWidth(' Frequency () ');
  lv_results.Column[1].width:=canvas.TextWidth(' XXXXXXXXXXXXXXXXXX ');
  {$ENDIF}
end;

procedure tfrm_ipt_log_display.lv_results_data(Sender: TObject; Item: TListItem);
var
  address: ptruint;
  c: integer;
  i: integer;
  current: integer;
  timesseen: pqword;
begin
  {$IFDEF WINDOWS}
  current:=0;
  c:=item.Index;

  for i:=0 to iptracedatacount-1 do
  begin
    if current+iptracedata[i]^.listpos>c then
    begin

      address:=iptracedata[i]^.list[c-current];

      if not fetching_data then
      begin
        timesseen:=ripseen.GetDataPtr(address);
        if timesseen<>nil then
          item.caption:=format('%d (%.2f)',[timesseen^, timesseen^/totalcount*100])
        else
          item.caption:='?';
      end
      else
        item.caption:='';

      item.SubItems.add(symhandler.get_name_from_address(address));

      default_disassembler.disassemble(address);
      item.subitems.add(default_disassembler.LastDisassembleData.opcode+' '+default_disassembler.LastDisassembleData.parameters);

      exit;
    end;

    inc(current, iptracedata[i]^.listpos);
  end;

  item.caption:='error '+item.index.ToString;
  {$ENDIF}

end;

procedure tfrm_ipt_log_display.lv_results_dbl_click(Sender: TObject);
var
  i: integer;
  current: integer;
  c: integer;
begin
  {$IFDEF WINDOWS}
 current:=0;
  if lv_results.selected<>nil then
  begin
    c:=lv_results.Selected.Index;
    for i:=0 to iptracedatacount-1 do
    begin
      if current+iptracedata[i]^.listpos>c then
      begin

        memory_browser.disassemblerview.selected_address:=iptracedata[i]^.list[c-current];

        memory_browser.show;
        break;
      end
      else
        inc(current, iptracedata[i]^.listpos);
    end;
  end;
  {$ENDIF}
end;

procedure tfrm_ipt_log_display.Timer1Timer(Sender: TObject);
begin
  {$IFDEF WINDOWS}
Progressbar.Position:=ceil((logloader.progress / logloader.logsize) * 100);
  {$ENDIF}
end;

initialization
  {$I iptlogdisplay.lrs}

end.
