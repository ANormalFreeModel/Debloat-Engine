unit Filehandler;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  LCLIntf, syncobjs, SysUtils, Classes;

function read_process_memory_file(hProcess: THandle; const lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: ptruint): BOOL; stdcall;
function write_process_memory_file(hProcess: THandle; const lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: ptruint): BOOL; stdcall;
function virtual_query_ex_file(hProcess: THandle; lpAddress: Pointer;
  var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;
procedure CommitChanges(fn: string = '');

var
  filename: string;
  filedata: TMemorystream;
  filebaseaddress: ptruint;

  bigendianfileaccess: boolean = False;
  blockfilehandlerpopup: boolean = False;

implementation

uses Dialogs, Controls;

procedure CommitChanges(fn: string = '');
begin
  if filedata <> nil then
  begin
    if fn = '' then
      fn := filename;

    filedata.SaveToFile(fn);
  end;
end;

var
  filecs: tcriticalsection;

function read_process_memory_file(hProcess: THandle; const lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: ptruint): BOOL; stdcall;
var
  filesize, ignore: dword;

  i: integer;

  b: pdword;

  t: dword;

  ba: ptruint;

  s: integer;
begin

  if filedata = nil then
  begin
    exit(False);
    lpNumberOfBytesRead := 0;
  end;

  {$ifdef windows}

  if hprocess=GetCurrentProcess then
    exit(windows.ReadProcessMemory(hProcess, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesRead));
  {$endif}

  Result := False;
  ba := ptruint(lpBaseAddress);
  Inc(ba, ptruint(filedata.Memory));
  Dec(ba, filebaseaddress);

  filesize := filedata.Size;

  if ptruint(lpbaseaddress) < filebaseaddress then exit;
  if ptrUint(lpbaseaddress) >= filebaseaddress + filesize then exit;

  s := nsize;

  if ptrUint(lpbaseaddress) + s >= filebaseaddress + filesize then
  begin
    ZeroMemory(lpBuffer, nsize);
    Dec(s, ((ptrUint(lpbaseaddress) + s) - (filebaseaddress + filesize)));
  end;

  if s <= 0 then exit;

  nsize := s;

  CopyMemory(lpbuffer, pointer(ba), nsize);
  lpNumberOfBytesRead := nsize;

  Result := True;
  {$ifndef CPUAARCH64}
  if bigendianfileaccess then
  begin
    i := 0;
    while i < nSize do
    begin
      if (nsize - i) >= 4 then
      begin
        b := @PByteArray(lpBuffer)[i];
        t := b^;

        {$ifdef cpu64}
        asm
          push rax
          xor rax,rax
          mov eax,t
          bswap eax
          mov t,eax
          pop rax
        end;
        {$else}
        asm
          PUSH EAX
          XOR EAX,EAX
          MOV EAX,t
          BSWAP EAX
          MOV t,EAX
          POP EAX
        end;

        {$endif}

        b^ := t;
      end;

      Inc(i, 4);
    end;
  end;
  {$endif}
end;

function write_process_memory_file(hProcess: THandle; const lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: ptruint): BOOL; stdcall;
var
  filesize, ignore: dword;

  i, o: integer;

  b: pdword;

  t: dword;

  ba: ptruint;
  s: integer;
begin

  {$ifdef windows}
  if hprocess=GetCurrentProcess then
    exit(windows.WriteProcessMemory(hProcess, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesWritten));
  {$endif}

  if filedata = nil then
  begin
    exit(False);
    lpNumberOfBytesWritten := 0;
  end;

  Result := False;
  ba := ptruint(lpBaseAddress);
  Inc(ba, ptruint(filedata.Memory));
  Dec(ba, filebaseaddress);

  filesize := filedata.Size;

  s := nsize;

  if ptrUint(lpbaseaddress) < filebaseaddress then exit(False);

  if ptrUint(lpbaseaddress) + s > (filebaseaddress + filesize) then
  begin
    if (MainThreadID = GetCurrentThreadId) and (not blockfilehandlerpopup) then
    begin
      i := ptrUint(lpbaseaddress - filebaseaddress) + s;
      if MessageDlg('Change the file size to ' + IntToStr(i) + ' bytes?',
        mtConfirmation, [mbYes, mbNo], 0) = mrYes then
      begin
        filedata.SetSize(i);
        ZeroMemory(pointer(ptruint(filedata.Memory) + filesize), i - filesize);
        filesize := filedata.size;
      end
      else
        Dec(s, ((ptrUint(lpbaseaddress) + s) - filesize));
    end
    else
      Dec(s, ((ptrUint(lpbaseaddress) + s) - filesize));
  end;

  if s <= 0 then exit;

  nsize := s;

  CopyMemory(pointer(ba), lpbuffer, nsize);
  lpNumberOfBytesWritten := nsize;

  Result := True;

  {$ifndef CPUAARCH64}
  if bigendianfileaccess then
  begin
    i := 0;
    while i < nSize do
    begin
      if (nsize - i) >= 4 then
      begin
        b := @PByteArray(lpBuffer)[i];
        t := b^;

        {$ifdef cpu64}
        asm
          push rax
          xor rax,rax
          mov eax,t
          bswap eax
          mov t,eax
          pop rax
        end;
        {$else}
        asm
          PUSH EAX
          XOR EAX,EAX
          MOV EAX,t
          BSWAP EAX
          MOV t,EAX
          POP EAX
        end;

        {$endif}

        b^ := t;
      end;

      Inc(i, 4);
    end;
  end;
  {$endif}
end;

function virtual_query_ex_file(hProcess: THandle; lpAddress: Pointer;
  var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;
var
  ignore: dword;
  filesize: ptrUint;
begin
  lpBuffer.BaseAddress := pointer((ptrUint(lpAddress) div $1000) * $1000);

  if ptruint(lpAddress) < filebaseaddress then
  begin
    lpbuffer.AllocationBase := pointer(0);
    lpbuffer.AllocationProtect := 0;
    lpbuffer.State := MEM_FREE;
    lpbuffer.protect := PAGE_NOACCESS;
    lpbuffer._Type := 0;
    lpbuffer.RegionSize := filebaseaddress - ptruint(lpBuffer.BaseAddress);
    Result := dwlength;
  end
  else
  begin
    filesize := filedata.Size;
    lpbuffer.AllocationBase := pointer(filebaseaddress);
    lpbuffer.AllocationProtect := PAGE_EXECUTE_READWRITE;
    lpbuffer.RegionSize := filesize - ptruint(lpBuffer.BaseAddress - lpbuffer.AllocationBase);
    if (lpbuffer.RegionSize mod 4096) > 0 then
      lpbuffer.RegionSize := lpbuffer.RegionSize + ($1000 - lpbuffer.RegionSize mod $1000);

    lpbuffer.State := mem_commit;
    lpbuffer.Protect := PAGE_EXECUTE_READWRITE;
    lpbuffer._Type := MEM_PRIVATE;

    if (ptrUint(lpAddress) > filesize + filebaseaddress) then
    begin
      zeromemory(@lpbuffer, dwlength);
      Result := 0;
    end
    else
      Result := dwlength;
  end;

end;

initialization
  filecs := tcriticalsection.Create;

finalization
  filecs.Free;

end.
