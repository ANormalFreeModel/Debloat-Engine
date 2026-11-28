unit userbytedisassembler;

{$mode ObjFPC}{$H+}

interface

uses
  {$ifdef darwin}
  macport,
  {$else}
  Windows,
  {$endif}
  Classes, SysUtils, disassembler, Math;

type
  t_user_byte_disassembler = class(t_disassembler)
  private
    bytes: pointer;
    bytecount: integer;
  protected
    function readMemory(address: ptruint; destination: pointer; size: integer): integer; override;
  public
    procedure setBytes(b: pointer; size: integer);
    destructor Destroy; override;
  end;

implementation

function t_user_byte_disassembler.readMemory(address: ptruint; destination: pointer;
  size: integer): integer;
begin
  if bytes = nil then exit(0);

  Result := min(size, bytecount);
  CopyMemory(destination, bytes, Result);
end;

procedure t_user_byte_disassembler.setBytes(b: pointer; size: integer);
begin
  bytecount := size;

  if bytes <> nil then FreeMemAndNil(bytes);

  if size > 0 then
  begin
    getmem(bytes, size);
    copymemory(bytes, b, size);
  end;
end;

destructor t_user_byte_disassembler.Destroy;
begin
  if bytes <> nil then
    freememandnil(bytes);

  inherited Destroy;
end;

end.
