unit VirtualQueryExCache;

{$mode objfpc}{$H+}

interface

uses
  {$ifdef JNI}
  Classes, SysUtils, ctypes,syncobjs, newkernelhandler, unixporthelper;
  {$else}
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,
  {$endif} Classes, SysUtils, newkernelhandler, Math;
  {$endif}

type
  t_virtual_query_ex_cache = class
  private
    last_accessed: integer;
    fhandle: THandle;
    regions: TList;
  public
    function getRegion(BaseAddress: ptruint; out mbi: TMEMORYBASICINFORMATION): boolean;
    procedure add_region(mbi: TMemoryBasicInformation);
    constructor Create(phandle: THandle);
    destructor Destroy; override;
    property Handle: THandle read fHandle;
  end;

implementation

destructor t_virtual_query_ex_cache.Destroy;
begin
  if regions <> nil then
    FreeAndNil(regions);

  inherited Destroy;
end;

constructor t_virtual_query_ex_cache.Create(phandle: THandle);
begin
  fhandle := phandle;
  last_accessed := -1;

  regions := TList.Create;
end;

function t_virtual_query_ex_cache.getRegion(BaseAddress: ptruint;
  out mbi: TMEMORYBASICINFORMATION): boolean;
var
  i: integer;
begin
  Result := False;
  if regions.Count > 0 then
  begin

    for i := last_accessed + 1 to regions.Count - 1 do
    begin
      if BaseAddress < ptruint(PMEMORYBASICINFORMATION(regions[i])^.BaseAddress) then break;

      if BaseAddress >= ptruint(PMEMORYBASICINFORMATION(regions[i])^.BaseAddress) then
      begin
        if baseaddress < ptruint(PMEMORYBASICINFORMATION(regions[i])^.BaseAddress) +
        PMEMORYBASICINFORMATION(regions[i])^.RegionSize then
        begin
          mbi := PMEMORYBASICINFORMATION(regions[i])^;

          mbi.BaseAddress := pointer(ptruint(baseaddress) and qword($fffffffffffff000));
          Result := True;
          last_accessed := i;
          exit;
        end;
      end;
    end;

    if last_accessed <> -1 then
    begin
      for i := last_accessed downto 0 do
      begin
        if BaseAddress > ptruint(PMEMORYBASICINFORMATION(regions[i])^.BaseAddress) +
        PMEMORYBASICINFORMATION(regions[i])^.RegionSize then break;

        if BaseAddress >= ptruint(PMEMORYBASICINFORMATION(regions[i])^.BaseAddress) then
        begin
          if baseaddress < ptruint(PMEMORYBASICINFORMATION(regions[i])^.BaseAddress) +
          PMEMORYBASICINFORMATION(regions[i])^.RegionSize then
          begin
            mbi := PMEMORYBASICINFORMATION(regions[i])^;
            mbi.BaseAddress := pointer(ptruint(baseaddress) and qword($fffffffffffff000));
            Result := True;
            last_accessed := i;
            exit;
          end;
        end;
      end;

    end;

    for i := regions.Count - 1 downto 0 do
    begin
      if baseaddress > ptruint(PMEMORYBASICINFORMATION(regions[i])^.BaseAddress) then
      begin
        mbi := PMEMORYBASICINFORMATION(regions[i])^;

        if baseaddress > ptruint(mbi.BaseAddress) + mbi.RegionSize then
        begin

          if i = regions.Count - 1 then
            exit;

          mbi.BaseAddress := pointer(ptruint(baseaddress) and qword($fffffffffffff000));
          if i > 0 then
            mbi.AllocationBase :=
              pointer(ptruint(PMEMORYBASICINFORMATION(regions[i - 1])^.BaseAddress) +
              PMEMORYBASICINFORMATION(regions[i - 1])^.RegionSize)
          else
            mbi.AllocationBase := nil;

          if i < regions.Count - 1 then
          begin
            mbi.RegionSize := ptruint(PMEMORYBASICINFORMATION(regions[i])^.BaseAddress) -
              ptruint(mbi.BaseAddress);
            Result := True;
          end;

          exit;
        end
        else
        begin
          mbi.BaseAddress := pointer(ptruint(baseaddress) and qword($fffffffffffff000));
          Result := True;
          last_accessed := i;
          exit;
        end;
      end;
    end;

  end;
end;

procedure t_virtual_query_ex_cache.add_region(mbi: TMemoryBasicInformation);
var
  p: PMEMORYBASICINFORMATION;
  i: integer;
begin
  getmem(p, sizeof(TMemoryBasicInformation));
  p^ := mbi;

  if (regions.Count > 0) and (ptruint(PMEMORYBASICINFORMATION(
    regions[regions.Count - 1])^.BaseAddress) > ptruint(mbi.BaseAddress)) then
  begin

    for i := 0 to regions.Count - 1 do
      if ptruint(PMEMORYBASICINFORMATION(regions[regions.Count - 1])^.BaseAddress) >
        ptruint(mbi.BaseAddress) then
      begin
        regions.Insert(i, p);
        exit;
      end;

  end
  else
    regions.add(p);
end;

end.
