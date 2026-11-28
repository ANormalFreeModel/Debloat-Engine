unit pointeraddresslist;

{$mode delphi}

interface

uses
  Classes, SysUtils, maps, ComCtrls, bigmemallochandler, CEFuncProc;

resourcestring
  rs_pal_invalid_scandata_file = 'Invalid scandata file';
  rs_pal_invalid_scandata_version = 'Invalid scandata version';

type
  t_pointer_list_handler = class
  private
    bma: t_big_memory_alloc_handler;
    pmap: TMap;
    ModuleList: TStringList;
    modulebases: array of ptruint;
    is32bit: boolean;
  public

    procedure reorder_module_id_list(ml: TStrings);
    function get_address_from_module_index_plus_offset(moduleindex: integer;
      offset: integer): ptruint;
    function getPointer(address: ptruint): ptruint;
    constructor createFromStream(s: TStream; progressbar: tprogressbar = nil);
    destructor Destroy; override;
  end;

implementation

uses pointervaluelist;

function t_pointer_list_handler.get_address_from_module_index_plus_offset(moduleindex: integer;
  offset: integer): ptruint;
begin
  if moduleindex >= 0 then
    Result := modulebases[moduleindex] + offset
  else
    Result := offset;
end;

function t_pointer_list_handler.getPointer(address: ptruint): ptruint;
var
  base: ptruint;
  pbase: PByteArray;
begin
  base := address and qword(not qword($ffff));
  if pmap.GetData(base, pbase) then
  begin
    if is32bit then
      Result := pdword(@pbase[address - base])^
    else
      Result := pqword(@pbase[address - base])^;
  end
  else
    Result := 0;
end;

procedure t_pointer_list_handler.reorder_module_id_list(ml: TStrings);
var
  oldindex: integer;
  oldmodulename: string;
  old_address: ptruint;
  i: integer;
begin

  while ModuleList.Count < ml.Count do
  begin
    i := ModuleList.add('missing');
    setlength(modulebases, length(modulebases) + 1);
    modulebases[length(modulebases) - 1] := 0;
  end;

  for i := 0 to ml.Count - 1 do
  begin

    oldindex := ModuleList.IndexOf(ml[i]);

    if oldindex = -1 then
    begin
      oldindex := ModuleList.Add(ml[i]);
      setlength(modulebases, length(modulebases) + 1);
      modulebases[length(modulebases) - 1] := 0;
    end;

    if oldindex <> i then
    begin

      old_address := modulebases[oldindex];
      oldmodulename := ModuleList[oldindex];

      modulebases[oldindex] := modulebases[i];
      ModuleList[oldindex] := ModuleList[i];

      modulebases[i] := old_address;
      ModuleList[i] := oldmodulename;
    end;

  end;

end;

constructor t_pointer_list_handler.createFromStream(s: TStream; progressbar: tprogressbar = nil);
var
  i, x: integer;
  mlistlength: integer;
  mname: pchar;
  Count: qword;
  totalcount: qword;

  ml: dword;
  Value: ptruint;
  nrofpointers: integer;

  lastupdate: qword;
  address: qword;
  base: qword;
  offset: dword;
  pbase: pbytearray;
  limit: integer;
begin

  if s.ReadByte <> $ce then
    raise Exception.Create(rs_pal_invalid_scandata_file);

  if s.ReadByte <> ScanDataVersion then raise Exception.Create(rs_pal_invalid_scandata_version);

  bma := t_big_memory_alloc_handler.Create;
  pmap := TMap.Create(ituPtrSize, sizeof(ptruint));

  ModuleList := TStringList.Create;
  ModuleList.CaseSensitive := False;
  mlistlength := s.ReadDWord;
  setlength(modulebases, mlistlength);

  for i := 0 to mlistlength - 1 do
  begin
    x := s.ReadDWord;
    getmem(mname, x + 1);
    s.ReadBuffer(mname^, x);
    mname[x] := #0;

    modulebases[i] := s.ReadQWord;
    ModuleList.AddObject(mname, TObject(modulebases[i]));
    FreeMemAndNil(mname);
  end;

  if s.ReadByte = 1 then
  begin
    s.ReadQWord;
    s.ReadQWord;
  end;

  ml := s.ReadDWord;

  if ml = 7 then
  begin
    is32bit := True;
    limit := 65536 - sizeof(dword);
  end
  else
  begin
    is32bit := False;
    limit := 65536 - sizeof(qword);
  end;

  totalcount := s.ReadQWord;
  Count := 0;

  if progressbar <> nil then
  begin
    progressbar.position := 0;
    progressbar.Max := 100;
  end;

  lastupdate := GetTickCount64;

  while Count < totalcount do
  begin
    Value := ptruint(s.ReadQWord);

    nrofpointers := s.ReadDWord;
    for i := 0 to nrofpointers - 1 do
    begin
      address := s.ReadQWord;
      base := address and qword(not qword($ffff));

      if not pmap.GetData(base, pbase) then
      begin
        pbase := bma.alloc(65536);
        pmap.Add(base, pbase);
      end;

      if (address - base) < limit then
      begin
        if is32bit then
          PDWord(@pbase[address - base])^ := Value
        else
          PQWord(@pbase[address - base])^ := Value;
      end;

      if s.ReadByte = 1 then
        s.ReadQWord;
    end;

    Inc(Count, nrofpointers);

    if (progressbar <> nil) and (gettickcount64 > lastupdate + 1000) then
    begin
      progressbar.position := trunc(Count / totalcount * 100);
      lastupdate := GetTickCount64;
    end;
  end;

end;

destructor t_pointer_list_handler.Destroy;
begin
  if pmap <> nil then
    pmap.Free;

  bma.Free;

  inherited Destroy;
end;

end.
