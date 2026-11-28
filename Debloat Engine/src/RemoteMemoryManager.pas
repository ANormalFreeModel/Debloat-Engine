unit RemoteMemoryManager;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  syncobjs, Classes, SysUtils, cefuncproc, newkernelhandler;

type
  t_allocs = record
    address: ptruint;
    size: dword;
  end;
  p_allocs = ^t_allocs;

type
  t_allocated_region = record
    remotebase: ptruint;
    allocs: TList;
  end;
  p_allocated_region = ^t_allocated_region;

type
  t_remote_memory_manager = class(TObject)
  private
    cs: TCriticalsection;
    allocated_regions: TList;
    big_allocs: TList;
    function find_free_region(size: dword): ptruint;
    procedure add_new_alloc(address: ptruint; size: integer);
  public

    function alloc(size: dword): ptruint;
    procedure dealloc(address: ptruint);
    constructor Create;
    destructor Destroy; override;
  end;

implementation

uses ProcessHandlerUnit;

procedure t_remote_memory_manager.add_new_alloc(address: ptruint; size: integer);
var
  i, j: integer;
  a, b: p_allocs;
  ar: p_allocated_region;
begin
  getmem(a, sizeof(t_allocs));
  a.address := address;
  a.size := size;

  for i := 0 to allocated_regions.Count - 1 do
  begin
    ar := p_allocated_region(allocated_regions[i]);
    if in_range_q(address, ar.remotebase, ar.remotebase + systeminfo.dwAllocationGranularity) then
    begin
      for j := 0 to ar.allocs.Count - 1 do
      begin
        b := p_allocs(ar.allocs[j]);
        if b.address > address then
        begin
          ar.allocs.Insert(j, a);
          exit;
        end;
      end;

      ar.allocs.Add(a);
      break;
    end;
  end;
end;

function t_remote_memory_manager.find_free_region(size: dword): ptruint;
var
  i, j: integer;
  current_try: ptruint;
  a: p_allocs;
  ar: p_allocated_region;
begin
  Result := 0;

  for i := 0 to allocated_regions.Count - 1 do
  begin
    ar := p_allocated_region(allocated_regions[i]);
    current_try := ar.remotebase;
    for j := 0 to ar.allocs.Count - 1 do
    begin
      a := p_allocs(ar.allocs[j]);
      if ((current_try + size) >= a.address) then
        current_try := qword(a.address) + a.size
      else
        break;

    end;

    if (current_try + size) < (ar.remotebase + systeminfo.dwAllocationGranularity) then
    begin
      Result := current_try;
      break;
    end;
  end;

end;

function t_remote_memory_manager.alloc(size: dword): ptruint;
var
  i: integer;
  ar: p_allocated_region;
begin
  Result := 0;
  if size = 0 then exit;

  i := size mod 4;
  if i > 0 then
    size := size + (4 - i);

  if size >= systeminfo.dwAllocationGranularity then
  begin
    Result := ptruint(VirtualAllocEx(processhandle, nil, size, MEM_COMMIT or
      MEM_RESERVE, PAGE_EXECUTE_READWRITE));
    if Result <> 0 then
    begin
      cs.enter;
      big_allocs.Add(pointer(Result));
      cs.leave;
    end;
  end
  else
  begin

    cs.enter;
    try
      Result := find_free_region(size);

      if Result = 0 then
      begin

        Result := ptruint(VirtualAllocEx(processhandle, nil, systeminfo.dwAllocationGranularity,
          MEM_COMMIT or MEM_RESERVE, PAGE_EXECUTE_READWRITE));
        if Result <> 0 then
        begin
          ar := getmem(sizeof(t_allocated_region));
          ar.remotebase := Result;
          ar.allocs := TList.Create;
          allocated_regions.Add(ar);
        end;
      end;

      add_new_alloc(Result, size);

    finally
      cs.leave;
    end;
  end;

end;

procedure t_remote_memory_manager.dealloc(address: ptruint);
var
  i, j: integer;
  ar: p_allocated_region;
  b: p_allocs;
begin
  cs.enter;
  try
    for i := 0 to allocated_regions.Count - 1 do
    begin
      ar := p_allocated_region(allocated_regions[i]);
      if in_range_q(address, ar.remotebase, ar.remotebase + systeminfo.dwAllocationGranularity) then
      begin
        for j := 0 to ar.allocs.Count - 1 do
        begin
          b := p_allocs(ar.allocs[j]);
          if address = b.address then
          begin

            FreeMemAndNil(b);
            ar.allocs.Delete(j);

            if ar.allocs.Count = 0 then
            begin
              virtualfreeex(processhandle, pointer(ar.remotebase), 0, MEM_RELEASE);
              FreeAndNil(ar.allocs);
              FreeMemAndNil(ar);
              allocated_regions.Delete(i);
            end;

            exit;
          end;
        end;
      end;
    end;

    i := big_allocs.IndexOf(pointer(address));
    if i <> -1 then
    begin
      virtualfreeex(processhandle, pointer(address), 0, MEM_RELEASE);
      big_allocs.Delete(i);
    end;

  finally
    cs.leave;
  end;
end;

constructor t_remote_memory_manager.Create;
begin
  cs := TCriticalsection.Create;
  allocated_regions := TList.Create;
  big_allocs := TList.Create;
end;

destructor t_remote_memory_manager.Destroy;
var
  i, j: integer;
begin

  for i := 0 to allocated_regions.Count - 1 do
  begin
    for j := 0 to p_allocated_region(allocated_regions[i]).allocs.Count - 1 do
      FreeMem(p_allocated_region(allocated_regions[i]).allocs[j]);

    p_allocated_region(allocated_regions[i]).allocs.Free;
    FreeMem(allocated_regions[i]);
  end;

  FreeAndNil(allocated_regions);
  FreeAndNil(big_allocs);
  FreeAndNil(cs);
end;

end.
