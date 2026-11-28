unit UnexpectedExceptionsHelper;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  Classes, SysUtils;

type
  t_unexpected_exception_action = (uea_ignore, uea_break, uea_break_if_in_region);

var
  unexpected_exception_action: t_unexpected_exception_action = uea_ignore;

function is_in_unexpected_exception_region(Address: ptruint): boolean;
procedure add_unexpected_exception_region(Address: ptruint; size: integer);
function remove_unexpected_exception_region(Address: ptruint; size: integer): boolean;
procedure get_unexpected_exception_region_list(l: TStrings);
procedure clear_unexpected_exception_regions;

function is_ignored_exception_code(code: DWORD): boolean;
function add_ignored_exception_code(code: DWORD): boolean;
function remove_ignored_exception_code(code: DWORD): boolean;
procedure get_ignored_exception_code_list(l: TStrings);

procedure save_ignored_exception_code_list;
procedure load_ignored_exception_code_list;

function exception_code_to_string(code: dword): string;

implementation

uses syncobjs, CEFuncProc, commonTypeDefs, maps, registry,
  frmExceptionRegionListUnit, frmExceptionIgnoreListUnit, mainunit2;

var
  unexpected_exception_list_cs: TCriticalsection;
  unexpected_exception_list: array of t_memory_region_small;

  ignored_exception_code_list_cs: TCriticalsection;
  ignored_exception_code_list: TMap;

procedure clear_unexpected_exception_regions;
begin
  unexpected_exception_list_cs.enter;
  setlength(unexpected_exception_list, 0);
  unexpected_exception_list_cs.leave;
end;

function is_in_unexpected_exception_region(Address: ptruint): boolean;
var
  i: integer;
begin
  unexpected_exception_list_cs.enter;

  try
    for i := 0 to length(unexpected_exception_list) - 1 do
      if InRangeX(address, unexpected_exception_list[i].address,
        unexpected_exception_list[i].address + unexpected_exception_list[i].size) then
        exit(True);
  finally
    unexpected_exception_list_cs.leave;
  end;
end;

procedure get_unexpected_exception_region_list(l: TStrings);
var
  i: integer;
begin
  l.Clear;
  unexpected_exception_list_cs.enter;
  try
    for i := 0 to length(unexpected_exception_list) - 1 do
      l.add(inttohex(unexpected_exception_list[i].Address, 8) + ' - ' + inttohex(
        unexpected_exception_list[i].Address + unexpected_exception_list[i].size, 8));
  finally
    unexpected_exception_list_cs.leave;
  end;
end;

procedure add_unexpected_exception_region(Address: ptruint; size: integer);
var
  i: integer;
begin
  unexpected_exception_list_cs.enter;
  try
    for i := 0 to length(unexpected_exception_list) - 1 do
    begin
      if (address = unexpected_exception_list[i].address) and
        (size = unexpected_exception_list[i].size) then
        exit;
    end;

    setlength(unexpected_exception_list, length(unexpected_exception_list) + 1);
    unexpected_exception_list[length(unexpected_exception_list) - 1].address := address;
    unexpected_exception_list[length(unexpected_exception_list) - 1].size := size;
  finally
    unexpected_exception_list_cs.leave;
  end;

  if (GetCurrentThreadId = MainThreadID) and (frm_exception_region_list <> nil) then
    frm_exception_region_list.UpdateList;
end;

function remove_unexpected_exception_region(Address: ptruint; size: integer): boolean;
var
  i, j: integer;
begin
  Result := False;
  unexpected_exception_list_cs.enter;
  try
    for i := 0 to length(unexpected_exception_list) - 1 do
      if (address = unexpected_exception_list[i].address) and
        ((size = 0) or (size = unexpected_exception_list[i].size)) then
      begin
        for j := i to length(unexpected_exception_list) - 2 do
          unexpected_exception_list[i] := unexpected_exception_list[i + 1];

        setlength(unexpected_exception_list, length(unexpected_exception_list) - 1);
        Result := True;
        exit;
      end;
  finally
    unexpected_exception_list_cs.leave;
  end;

  if (GetCurrentThreadId = MainThreadID) and (frm_exception_region_list <> nil) then
    frm_exception_region_list.UpdateList;
end;

function is_ignored_exception_code(code: DWORD): boolean;
begin
  ignored_exception_code_list_cs.enter;
  try
    Result := ignored_exception_code_list.HasId(code);
  finally
    ignored_exception_code_list_cs.Leave;
  end;
end;

function add_ignored_exception_code(code: DWORD): boolean;
var
  t: byte = 1;
begin
  Result := False;
  ignored_exception_code_list_cs.enter;
  try
    if not is_ignored_exception_code(code) then
    begin
      ignored_exception_code_list.Add(code, t);
      Result := True;
    end;
  finally
    ignored_exception_code_list_cs.Leave;
  end;

  if (GetCurrentThreadId = MainThreadID) and (frm_exception_ignore_list <> nil) then
    frm_exception_ignore_list.UpdateList;
end;

function remove_ignored_exception_code(code: DWORD): boolean;
begin
  Result := False;
  ignored_exception_code_list_cs.enter;
  try
    if ignored_exception_code_list.HasId(code) then
    begin
      ignored_exception_code_list.Delete(code);
      Result := True;
    end;
  finally
    ignored_exception_code_list_cs.Leave;
  end;

  if (GetCurrentThreadId = MainThreadID) and (frm_exception_ignore_list <> nil) then
    frm_exception_ignore_list.UpdateList;
end;

procedure get_ignored_exception_code_list(l: TStrings);
var
  mi: TMapIterator;
  c: dword;
begin
  l.Clear;
  ignored_exception_code_list_cs.Enter;
  try
    mi := TMapIterator.Create(ignored_exception_code_list);
    mi.First;
    while not mi.EOM do
    begin
      mi.GetID(c);
      l.Add(exception_code_to_string(c));
      mi.Next;
    end;
  finally
    ignored_exception_code_list_cs.leave;
  end;

end;

procedure save_ignored_exception_code_list;
var
  reg: tregistry;
  l: TStringList;
  i: integer;
begin
  reg := Tregistry.Create;
  try
    if reg.OpenKey('\Software\' + strDebloatEngine + '\Ignored Exceptions\', True) then
    begin
      try
        l := TStringList.Create;

        try
          reg.GetValueNames(l);

          for i := 0 to l.Count - 1 do
            reg.DeleteValue(l[i]);
        except
        end;

        l.Clear;

        get_ignored_exception_code_list(l);
        for i := 0 to l.Count - 1 do
          reg.WriteBool(l[i], True);

      except
      end;

      l.Free;
    end;
  finally
    reg.Free;
  end;
end;

procedure load_ignored_exception_code_list;
var
  reg: tregistry;
  l: TStringList;
  i: integer;
begin
  {$ifdef darwin}
  macPortFixRegPath;
  {$endif}
  reg := Tregistry.Create;
  try
    if reg.OpenKey('\Software\' + strDebloatEngine + '\Ignored Exceptions\', False) then
    begin
      l := TStringList.Create;

      try
        reg.GetValueNames(l);

        for i := 0 to l.Count - 1 do
        begin
          try
            add_ignored_exception_code(StrToInt('0x' + copy(l[i], 1, 8)));
          except
          end;
        end;
      except
        OutputDebugString('No exceptioncode ignore list');
      end;

    end;
  finally
    reg.Free;
  end;

end;

function exception_code_to_string(code: dword): string;
begin
  Result := inttohex(code, 8);
  case code of
    EXCEPTION_ACCESS_VIOLATION: Result := Result + ' (EXCEPTION_ACCESS_VIOLATION)';
    EXCEPTION_SINGLE_STEP: Result := Result + ' (EXCEPTION_SINGLE_STEP)';
    STATUS_WX86_SINGLE_STEP: Result := Result + ' (STATUS_WX86_SINGLE_STEP)';
    EXCEPTION_BREAKPOINT: Result := Result + ' (EXCEPTION_BREAKPOINT)';
    STATUS_WX86_BREAKPOINT: Result := Result + ' (STATUS_WX86_BREAKPOINT)';
    EXCEPTION_ILLEGAL_INSTRUCTION: Result := Result + ' (EXCEPTION_ILLEGAL_INSTRUCTION)';
    EXCEPTION_PRIV_INSTRUCTION: Result := Result + ' (EXCEPTION_ILLEGAL_INSTRUCTION)';
  end;
end;

initialization
  unexpected_exception_list_cs := Tcriticalsection.Create;
  ignored_exception_code_list_cs := TCriticalSection.Create;
  ignored_exception_code_list := TMap.Create(itu4, 1);

  load_ignored_exception_code_list;

finalization
  save_ignored_exception_code_list;

  unexpected_exception_list_cs.Free;
  ignored_exception_code_list_cs.Free;

end.
