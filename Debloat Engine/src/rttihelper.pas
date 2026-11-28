unit rttihelper;

{$mode delphi}

interface

uses
  {$ifdef darwin}macport,{$endif}
  Classes, SysUtils;

function get_rtti_class_name(structure_base_address: ptruint; var ClassName: string): boolean;

implementation

uses newkernelhandler, ProcessHandlerUnit, symbolhandler, symbolhandlerstructs;

function isvalidstring(s: string): boolean;
var
  i: integer;
begin
  Result := length(s) > 0;
  for i := 1 to length(s) do
    if (Ord(s[i]) < 32) or (Ord(s[i]) > 126) then exit(False);
end;

function get_rtti_class_name_pascal(structure_base_address: ptruint;
  var ClassName: string): boolean;
var
  vtable: ptruint;
  classnameaddress: ptruint;
  cname: array [0..255] of byte;
  x: ptruint;
  i: integer;
  Count: integer;
begin
  Result := False;
  vtable := 0;

  if readprocessmemory(processhandle, pointer(structure_base_address),
    @vtable, processhandler.pointersize, x) then
  begin
    classnameaddress := 0;
    if readprocessmemory(processhandle, pointer(vtable + processhandler.pointersize * 3),
      @classnameaddress, processhandler.pointersize, x) then
    begin

      if readprocessmemory(processhandle, pointer(classnameaddress), @cname[0], 256, x) then
      begin
        Count := cname[0];
        if Count > 0 then
        begin
          for i := 1 to Count do
          begin
            if not (char(cname[i]) in ['0'..'9', 'a'..'z', 'A'..'Z']) then
              break;
          end;

          if (Count > 0) and (Count < 255) and (cname[Count + 1] = 0) then
          begin
            ClassName := PChar(@cname[1]);
            if length(ClassName) = Count then
              exit(isvalidstring(ClassName));
          end;
        end;
      end;
    end;
  end;
end;

function get_rtti_class_name_vs2017(structure_base_address: ptruint;
  var ClassName: string): boolean;
const
  UNDNAME_NAME_ONLY = $1000;
var
  vtable: ptruint;
  rttiinfo: ptruint;
  x: ptruint;
  mi: tmoduleinfo;

  something: packed record
    somethingtype: dword;
    dword1: dword;
    dword2: dword;
    dw_type_info: dword;
    end;

  type_info_address: ptruint;

  type_info32: packed record
    pointertosomethingelse: dword;
    undecoratednamepointer: dword;
    decoratedname: array [0..255] of char;
    end;

  type_info64: packed record
    pointertosomethingelse: qword;
    undecoratednamepointer: qword;
    decoratedname: array [0..255] of char;
    end;

  decoratedname: string;

  undecoratedstring: array [0..255] of byte;
  i: integer;

  s: string;

  cp: pchar;

  slen: integer;
begin
  Result := False;
  vtable := 0;
  if readprocessmemory(processhandle, pointer(structure_base_address),
    @vtable, processhandler.pointersize, x) then
  begin
    rttiinfo := 0;
    if readprocessmemory(processhandle, pointer(vtable - processhandler.pointersize),
      @rttiinfo, processhandler.pointersize, x) then
    begin
      if symhandler.get_module_by_address(rttiinfo, mi) then
      begin

        if readprocessmemory(processhandle, pointer(rttiinfo),
          @something, sizeof(something), x) then
        begin
          if something.somethingtype = 1 then
            type_info_address := mi.baseaddress + something.dw_type_info
          else
            type_info_address := something.dw_type_info;

          cp := nil;
          if processhandler.is64Bit then
          begin
            if readprocessmemory(processhandle, pointer(type_info_address),
              @type_info64, sizeof(type_info64), x) then
            begin
              type_info64.decoratedname[255] := #0;

              if copy(PChar(@type_info64.decoratedname[0]), 1, 4) = '.?AV' then
                cp := @type_info64.decoratedname[4];
            end;
          end
          else
          begin
            if readprocessmemory(processhandle, pointer(type_info_address),
              @type_info32, sizeof(type_info32), x) then
            begin
              type_info32.decoratedname[255] := #0;

              if copy(PChar(@type_info32.decoratedname[0]), 1, 4) = '.?AV' then
                cp := @type_info32.decoratedname[4];
            end;
          end;

          if cp <> nil then
          begin
            s := '?' + cp;

            {$ifdef windows}

            i:=UnDecorateSymbolName(pchar(s), @undecoratedstring[0],255,UNDNAME_NAME_ONLY);
            undecoratedstring[i]:=0;

            classname:=pchar(@undecoratedstring[0]);
            {$else}
            ClassName := cp;
            {$endif}

            if isvalidstring(ClassName) then exit(True);
            ClassName := cp;

            if isvalidstring(ClassName) then exit(True);

            ClassName := 'unknown classid ';
            for i := 0 to 15 do
            begin
              if Ord(cp[i]) = 0 then
                break;

              ClassName := ClassName + inttohex(Ord(cp[i]), 2);
            end;

            exit(True);
          end;
        end;
      end;

    end;
  end;
end;

function get_rtti_class_name(structure_base_address: ptruint; var ClassName: string): boolean;
begin
  Result := False;
  if get_rtti_class_name_vs2017(structure_base_address, ClassName) then exit(True);
  if get_rtti_class_name_pascal(structure_base_address, ClassName) then exit(True);

end;

end.
