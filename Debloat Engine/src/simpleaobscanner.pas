unit simpleaobscanner;

{$MODE Delphi}

interface

uses LCLIntf, memscan, SysUtils, CEFuncProc, Classes, foundlisthelper, commonTypeDefs;

function findaob_in_module(modulename: string; aob_string: string;
  protectionflags: string = ''; alignmenttype: t_fast_scan_method = fsm_not_aligned;
  alignmentparam: string = ''; isUnique: boolean = False): ptruint;
function findaob(aob_string: string; protectionflags: string = '';
  alignmenttype: t_fast_scan_method = fsm_not_aligned; alignmentparam: string = '';
  isUnique: boolean = False): ptruint;
function getaoblist(aob_string: string; list: TStrings; protectionflags: string = '';
  alignmenttype: t_fast_scan_method = fsm_not_aligned; alignmentparam: string = ''): boolean;

implementation

uses NewKernelHandler, symbolhandler, symbolhandlerstructs, ProcessHandlerUnit;

function getaoblist(aob_string: string; list: TStrings; protectionflags: string = '';
  alignmenttype: t_fast_scan_method = fsm_not_aligned; alignmentparam: string = ''): boolean;
var
  ms: t_mem_scan;
  x: ptruint;
  max: ptrUint;

  foundlist: t_found_list;
  Count: integer;
  i: integer;
begin
  list.Clear;
  ms := t_mem_scan.Create(nil);
  ms.parse_protectionflags(protectionflags);

  foundlist := t_found_list.Create(nil, ms);

  {$ifdef cpu64}
  if processhandler.is64Bit then
  begin
    {$ifdef darwin}
      max:=qword($ffffffffffffffff)
    {$else}
      max:=qword($7fffffffffffffff)
    {$endif}

  end
  else
  {$endif}
  begin
    if Is64bitOS then
      max := $ffffffff
    else
      max := $7fffffff;
  end;

  ms.first_scan(so_exact_value, vt_byte_array, rt_rounded, aob_string, '', 0,
    max, True, False, False, False, alignmenttype, alignmentparam);
  ms.waittillreallydone;

  Count := foundlist.Initialize(vt_byte_array, nil);

  for i := 0 to Count - 1 do
  begin
    x := foundlist.GetAddress(i);
    list.Add(inttohex(x, 8));
  end;

  foundlist.Deinitialize;

  foundlist.Free;
  ms.Free;

  Result := list.Count > 0;
end;

function async_aob_scan(modulename: string; aob_string: string; protectionflags: string = '';
  alignmenttype: t_fast_scan_method = fsm_not_aligned; alignmentparam: string = '';
  isunique: boolean = False): t_mem_scan;
var
  ms: t_mem_scan;
  minaddress: ptruint;
  maxaddress: ptrUint;
  mi: TModuleinfo;
begin
  Result := nil;
  ms := t_mem_scan.Create(nil);
  ms.parse_protectionflags(protectionflags);
  ms.isUnique := isunique;
  ms.onlyone := True;

  if modulename = '' then
  begin
    minaddress := 0;
    {$ifdef cpu64}
    if processhandler.is64Bit then
      maxaddress:=qword($7fffffffffffffff)
    else
    {$endif}
    begin
      if Is64bitOS then
        maxaddress := $ffffffff
      else
        maxaddress := $7fffffff;
    end;
  end
  else
  begin

    if symhandler.getmodulebyname(modulename, mi) then
    begin
      minaddress := mi.baseaddress;
      maxaddress := mi.baseaddress + mi.basesize;
    end
    else
      exit;
  end;

  ms.first_scan(so_exact_value, vt_byte_array, rt_rounded, aob_string, '',
    minaddress, maxaddress, True, False, False, False, fsm_not_aligned);
  Result := ms;
end;

function finish_aob_scan(ms: t_mem_scan): ptruint;
var
  x: ptruint;
begin
  Result := 0;
  ms.wait_till_done;
  if ms.get_only_one_result(x) then
    Result := x;

  ms.Free;
end;

function findaob_in_module(modulename: string; aob_string: string;
  protectionflags: string = ''; alignmenttype: t_fast_scan_method = fsm_not_aligned;
  alignmentparam: string = ''; isUnique: boolean = False): ptruint;
var
  ms: t_mem_scan;
begin
  ms := async_aob_scan(modulename, aob_string, protectionflags, alignmenttype,
    alignmentparam, isUnique);
  Result := finish_aob_scan(ms);
end;

function findaob(aob_string: string; protectionflags: string = '';
  alignmenttype: t_fast_scan_method = fsm_not_aligned; alignmentparam: string = '';
  isunique: boolean = False): ptruint;
begin
  Result := findaob_in_module('', aob_string, protectionflags, alignmenttype,
    alignmentparam, isunique);
end;

end.
