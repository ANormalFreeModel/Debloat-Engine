unit symbolsync;

{$mode ObjFPC}{$H+}

interface

uses
  Classes, SysUtils,
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  {$ifdef darwin}
  macport,macportdefines,
  {$endif}
  XMLRead, XMLWrite, DOM, NewKernelHandler;

function sync_symbols_now(retrieve_only: boolean = False): boolean;

procedure enable_symbol_sync_thread;
procedure disable_symbol_sync_thread;

implementation

uses LazFileUtils, ProcessHandlerUnit, FileUtil, Globals, mainunit2,
  symbolhandler, symbolhandlerstructs, SymbolListHandler, ProcessList,
  maps, syncobjs, Forms;

type
  t_symbol_sync_thread = class(TThread)
  private
    canceled: TEvent;
  protected
    procedure TerminatedSet; override;
    procedure Execute; override;
  public
    constructor Create(CreateSuspended: boolean; const StackSize: SizeUInt = DefaultStackSize);
  end;

var
  lastsync: longint;
  symbol_sync_thread: t_symbol_sync_thread;

constructor t_symbol_sync_thread.Create(CreateSuspended: boolean;
  const StackSize: SizeUInt = DefaultStackSize);
begin
  canceled := TEvent.Create(nil, False, False, '');
  inherited Create(CreateSuspended, stacksize);
end;

procedure t_symbol_sync_thread.Execute;
begin
  try
    {$ifdef THREADNAMESUPPORT}
    SetThreadDebugName(GetCurrentThreadId, 'Symbol synchronize thread');
    {$endif}
    Priority := tpIdle;
    while not terminated do
    begin
      if symsync_Interval = 0 then
        symsync_Interval := 1;

      if canceled.WaitFor(symsync_Interval * 1000) = wrSignaled then break;
      if (lastsync = 0) or (processid = 0) then continue;

      if sync_symbols then
      begin
        if symhandler <> nil then
          sync_symbols_now(False);
      end;
    end;
  except
    on e: Exception do
      if assigned(application.OnException) then
        application.OnException(self, e);
  end;
end;

procedure t_symbol_sync_thread.TerminatedSet;
begin
  inherited terminatedset;
  canceled.SetEvent;
end;

procedure enable_symbol_sync_thread;
begin
  disable_symbol_sync_thread;
  symbol_sync_thread := t_symbol_sync_thread.Create(False);
end;

procedure disable_symbol_sync_thread;
begin
  if symbol_sync_thread <> nil then
    FreeAndNil(symbol_sync_thread);
end;

function sync_symbols_from_node(n: TDOMNode; has_been_updated_since_last_sync: boolean): boolean;
var
  userdefined_symbols: t_userdefined_symbols_list;
  symbollists: t_symbol_list_handler_array;

  s, s2: TDOMNode;
  nname, nuniquename, naddress, ndonotsave, nis64bit, nsize, nmodulename: TDOMNode;
  i, j: integer;

  nsl: TDOMNode;

  symbolname, modulename: string;
  a: ptruint;
  size: integer;
  is64bit: boolean;
  news: t_userdefinedsymbol;

  address: ptruint;

  newsl: t_symbol_list_handler;
  e, e2: TDOMElement;
begin
  Result := False;
  userdefined_symbols := [];

  for i := 0 to n.ChildNodes.Count - 1 do
  begin
    s := n.ChildNodes[i];
    if s.NodeName = 'symbol' then
    begin
      nname := s.Attributes.GetNamedItem('name');
      naddress := s.Attributes.GetNamedItem('address');
      ndonotsave := s.Attributes.GetNamedItem('donotsave');
      nsize := s.Attributes.GetNamedItem('size');

      if (nname = nil) or (naddress = nil) then continue;

      news.symbolname := nname.NodeValue;
      news.addressstring := naddress.NodeValue;

      try
        news.address := StrToInt64(naddress.NodeValue);
      except
        continue;
      end;
      news.do_not_save := False;
      news.allocsize := 0;
      news.processid := 0;
      news.addressstring := inttohex(news.address, 1);

      if ndonotsave <> nil then
        news.do_not_save := ndonotsave.NodeValue = '1';

      if nsize <> nil then
      begin
        try
          news.allocsize := StrToInt(nsize.NodeValue);
          news.processid := processid;
        except
        end;
      end;

      setlength(userdefined_symbols, length(userdefined_symbols) + 1);
      userdefined_symbols[length(userdefined_symbols) - 1] := news;
    end
    else
    if s.NodeName = 'symbollist' then
    begin
      nname := s.Attributes.GetNamedItem('name');
      nuniquename := s.Attributes.GetNamedItem('uniquename');

      if (nname = nil) or (nuniquename = nil) then continue;

      newsl := t_symbol_list_handler.Create(nname.NodeValue, nuniquename.NodeValue);

      if s is TDOMElement then
        newsl.loadFromXML(TDOMElement(s));

      setlength(symbollists, length(symbollists) + 1);
      symbollists[length(symbollists) - 1] := newsl;
    end;
  end;

  if has_been_updated_since_last_sync then
    Result := symhandler.sync_symbols(userdefined_symbols, symbollists,
      symsync_dont_delete_symbols_when_synchronizing, True)
  else
    Result := symhandler.sync_symbols(userdefined_symbols, symbollists, True, False);

  if Result then
  begin

    while n.ChildNodes.Count > 0 do
      n.ChildNodes[0].Free;

    for i := 0 to length(userdefined_symbols) - 1 do
    begin
      e := TDOMElement(n.AppendChild(n.OwnerDocument.CreateElement('symbol')));

      e.AttribStrings['name'] := userdefined_symbols[i].symbolname;
      e.AttribStrings['address'] := userdefined_symbols[i].address.ToString;
      if userdefined_symbols[i].do_not_save then
        e.AttribStrings['donotsave'] := '1';

      if userdefined_symbols[i].allocsize <> 0 then
        e.AttribStrings['size'] := userdefined_symbols[i].allocsize.ToString;
    end;

    for i := 0 to length(symbollists) - 1 do
    begin
      e := TDOMElement(n.AppendChild(n.OwnerDocument.CreateElement('symbollist')));
      e.AttribStrings['name'] := symbollists[i].Name;
      e.AttribStrings['uniquename'] := symbollists[i].internalname;

      symbollists[i].saveToXML(e);
    end;
  end;

  for i := 0 to length(symbollists) - 1 do
    symbollists[i].Free;
end;

function sync_symbols_now(retrieve_only: boolean = False): boolean;
var
  symbolpath: string;
  symbolfilepath: string;

  fs: TFilestream = nil;
  trycount: integer;

  d: TXMLDocument = nil;
  n, symbolsyncnode, processnode: TDomElement;
  usedtempdir: string;

  has_been_updated_since_last_sync: boolean;

  pname: string;
  t: string;
  mi: TMapIterator;

  i: integer;
  nodelist: TDOMNodeList;
  pidattrib: TDOMNode;
  pidstring: string;

  nameattrib: TDOMNode;
  namestring: string;
  pid: qword;
  deleteEntry: boolean;

  symfileage: longint;

  updated: boolean;
  made_changes: boolean = False;
  s: string;
  sa: TStringArray;
begin

  if (length(trim(tempdiralternative)) > 2) and dontusetempdir then
    usedtempdir := trim(tempdiralternative)
  else
    usedtempdir := GetTempDir;

  symbolpath := usedtempdir + strDebloatEngine + ' Symbols' + pathdelim;
  ForceDirectory(symbolpath);

  trycount := 0;

  symbolfilepath := symbolpath + 'cesymbols.xml';
  while trycount < 10 do
  begin
    try
      {$ifdef unix}
      fs:=TFileStream.Create(symbolfilepath+'.lock', fmOpenRead);
      try
        pid:=fs.ReadDWord;

        if (pid<>GetCurrentProcessId) and pidexists(pid) then raise EFilerError.create('Another process has a lock on the symbolfile. Waiting');
      finally
        fs.free;
      end;
      {$endif}

      fs := TFileStream.Create(symbolfilepath + '.lock', fmCreate, fmShareExclusive);
      fs.WriteDword(GetCurrentProcessId);
      break;
    except

      sleep(10 + random(100));
      Inc(trycount);
    end;
  end;

  if trycount >= 10 then
  begin
    outputdebugstring('symbolsync acquire lock failed');
    exit(False);
  end;

  has_been_updated_since_last_sync := False;

  d := nil;
  try
    symfileage := FileAge(symbolfilepath);
    XMLRead.ReadXMLFile(d, symbolfilepath);
    has_been_updated_since_last_sync := (lastsync <> 0) and (symfileage <> -1) and (symfileage > lastsync);
  except
    DeleteFileUTF8(symbolfilepath);

    d := TXMLDocument.Create;
    symbolsyncnode := TDOMElement(d.CreateElement('symbolsync'));
    d.AppendChild(symbolsyncnode);
  end;

  if retrieve_only then
  begin
    has_been_updated_since_last_sync := True;

    if symsync_clear_symbol_list_when_opening_a_different_process then
      symhandler.delete_all_userdefined_symbols;
  end;

  try

    pidlookup_init;

    updated := False;
    symbolsyncnode := TDomElement(d.FindNode('symbolsync'));
    if symbolsyncnode <> nil then
      nodelist := symbolsyncnode.ChildNodes
    else
      nodelist := nil;

    i := 0;
    if nodelist <> nil then
    begin

      while i < nodelist.Count do
      begin

        pidattrib := nodelist[i].Attributes.GetNamedItem('pid');
        nameattrib := nodelist[i].Attributes.GetNamedItem('name');
        if (pidattrib <> nil) and (nameattrib <> nil) then
        begin
          pidstring := pidattrib.NodeValue;
          namestring := nameattrib.NodeValue;
          if pidstring <> '' then
          begin
            pid := pidstring.ToInt64;
            deleteEntry := True;

            if namestring = getpidname(pid) then deleteEntry := False;

            if deleteEntry then
            begin
              nodelist[i].Free;
              made_changes := True;
              continue;
            end
            else
            begin
              if pid = processid then
              begin
                if sync_symbols_from_node(nodelist[i], has_been_updated_since_last_sync) then
                  made_changes := True;
                updated := True;
              end;
            end;
          end;

        end;
        Inc(i);
      end;
    end;

    if not updated then
    begin

      pid := processid;

      t := getpidname(pid);
      if t <> '' then
      begin
        processnode := TDOMElement(symbolsyncnode.AppendChild(d.CreateElement('process')));
        processnode.AttribStrings['pid'] := processid.ToString;
        processnode.AttribStrings['name'] := t;

        if sync_symbols_from_node(processnode, False) then
          made_changes := True;
      end;
    end;

    if (not retrieve_only) and made_changes then
    begin
      try
        WriteXMLFile(d, symbolfilepath);
      except
        on e: Exception do
        begin
          outputdebugstring('symbolsync failed write:' + e.message);
          exit;
        end;
      end;
    end;

    lastsync := FileAge(symbolfilepath);

  finally
    fs.Size := 0;
    fs.Free;

    DeleteFile(PChar(symbolfilepath + '.lock'));

    if d <> nil then
      FreeAndNil(d);

  end;

  if made_changes then
    symhandler.refresh_gui;
end;

finalization
  if symbol_sync_thread <> nil then
    FreeAndNil(symbol_sync_thread);

end.
