unit pointerparser;

{$mode delphi}

interface

uses
  Classes, SysUtils;

function get_pointer_address(address: ptruint; const offsets: array of integer;
  var hasError: boolean): ptruint;

implementation

{$ifdef windows}
uses newkernelhandler, ProcessHandlerUnit;
{$endif}

{$ifdef darwin}
uses macport,newkernelhandler, ProcessHandlerUnit;
{$endif}

{$ifdef jni}
uses unixporthelper, newkernelhandler, ProcessHandlerUnit;
{$endif}

function get_pointer_address(address: ptruint; const offsets: array of integer;
  var hasError: boolean): ptruint;
var
  real_address, realaddress2: PtrUInt;
  Count: PtrUInt;
  check: boolean;
  i: integer;
begin
  realaddress2 := address;
  for i := length(offsets) - 1 downto 0 do
  begin
    real_address := 0;
    check := readprocessmemory(processhandle, pointer(realaddress2), @real_address,
      processhandler.pointersize, Count);
    if check and (Count = processhandler.pointersize) then
      realaddress2 := real_address + offsets[i]
    else
    begin
      Result := 0;

      exit;
    end;
  end;

  Result := realAddress2;
  hasError := False;
end;

end.
