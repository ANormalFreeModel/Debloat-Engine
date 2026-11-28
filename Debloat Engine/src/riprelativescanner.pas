unit RipRelativeScanner;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  Windows,
  {$endif}
  Classes, SysUtils, disassembler, symbolhandler, symbolhandlerstructs,
  processhandlerunit, NewKernelHandler, CEFuncProc;

type
  trip_relative_scanner = class
  private
    modulebase: ptruint;
    modulesize: dword;

    executablelist: array of record
      base: ptruint;
      size: dword;
      end;

    addresslist: array of ptruint;
    valuelist: array of ptruint;
    addresslistpos: integer;
    addresslistsize: integer;
    function getAddress(i: integer): ptruint;
    procedure scan(startaddress, stop_address: ptruint; include_long_jumps_and_calls: boolean;
      modulebase: ptruint = 0; modulesize: ptruint = 0);
  public
    constructor Create(startaddress, stop_address: ptruint;
      include_long_jumps_and_calls: boolean); overload;
    constructor Create(modulename: string; include_long_jumps_and_calls: boolean); overload;
    property Address[i: integer]: ptruint read getAddress;
  published
    property Count: integer read addresslistpos;
  end;

implementation

function trip_relative_scanner.getAddress(i: integer): ptruint;
begin
  Result := 0;
  if (i < 0) or (i >= addresslistpos) then exit;

  Result := addresslist[i];
end;

procedure trip_relative_scanner.scan(startaddress, stop_address: ptruint;
  include_long_jumps_and_calls: boolean; modulebase: ptruint = 0; modulesize: ptruint = 0);
var
  current_base: ptruint;
  mbi: TMemoryBasicInformation;

  d: t_disassembler;
  a: ptruint;
  stop: ptruint;
  i: integer;
  desc: string;
begin

  current_base := startaddress;
  zeromemory(@mbi, sizeof(mbi));
  while (current_base < stop_address) and
    (VirtualQueryEx(processhandle, pointer(current_base), mbi, sizeof(mbi)) = sizeof(mbi)) do
  begin
    if (mbi.Protect and (PAGE_EXECUTE or PAGE_EXECUTE_READ or PAGE_EXECUTE_READWRITE or
      PAGE_EXECUTE_WRITECOPY)) <> 0 then
    begin
      setlength(executablelist, length(executablelist) + 1);
      executablelist[length(executablelist) - 1].base := ptruint(mbi.BaseAddress);
      executablelist[length(executablelist) - 1].size := mbi.RegionSize;
    end;

    current_base := ptruint(mbi.BaseAddress) + mbi.RegionSize;
  end;

  setlength(addresslist, 512);
  addresslistsize := 512;
  addresslistpos := 0;

  d := t_disassembler.Create;
  d.dataOnly := True;
  d.MarkIPRelativeInstructions := include_long_jumps_and_calls;

  try
    for i := 0 to length(executablelist) - 1 do
    begin
      a := maxx(startaddress, executablelist[i].base);
      stop := MinX(stop_address, executablelist[i].base + executablelist[i].size);

      while a < stop do
      begin
        d.disassemble(a, desc);

        if not ((length(d.LastDisassembleData.Bytes) = 2) and
          ((d.LastDisassembleData.Bytes[0] = 0) and (d.LastDisassembleData.Bytes[1] = 0))) then
        begin
          if (d.LastDisassembleData.riprelative > 0) and ((modulebase = 0) or
            InRangeX(d.LastDisassembleData.modrm_value, modulebase, modulebase + modulesize)) then
          begin

            addresslist[addresslistpos] :=
              d.LastDisassembleData.address + d.LastDisassembleData.riprelative;

            Inc(addresslistpos);
            if addresslistpos >= addresslistsize then
            begin
              addresslistsize := addresslistsize * 2;
              setlength(addresslist, addresslistsize);
            end;
          end;
        end
        else
          Inc(a, 8 - (a mod 8));

      end;
    end;
  finally
    d.Free;
  end;
end;

constructor trip_relative_scanner.Create(startaddress, stop_address: ptruint;
  include_long_jumps_and_calls: boolean);
begin
  scan(startaddress, stop_address, include_long_jumps_and_calls);
end;

constructor trip_relative_scanner.Create(modulename: string;
  include_long_jumps_and_calls: boolean);
var
  mi: TModuleInfo;
begin
  if (include_long_jumps_and_calls or processhandler.is64bit) and
    symhandler.getmodulebyname(modulename, mi) then
  begin
    modulebase := mi.baseaddress;
    modulesize := mi.basesize;
    scan(modulebase, modulebase + modulesize, include_long_jumps_and_calls, modulebase, modulesize);
  end;
end;

end.
