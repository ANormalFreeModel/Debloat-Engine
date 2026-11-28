unit bigmemallochandler;

{$MODE Delphi}

interface

uses {$ifdef darwin}macport,mactypes,math,{$endif}{$ifdef windows}windows,{$endif}Classes, SysUtils, newkernelhandler, LCLIntf;

type
  t_big_memory_alloc_handler = class
  private
    allocs: array of pointer;
    allocspos: integer;
    allocssize: integer;

    currentBuffer: pointer;
    lastsize: integer;
    memoryleft: integer;
  public
    constructor Create;
    destructor Destroy; override;
    function alloc(size: integer): pointer;
    function realloc(old_address: pointer; oldsize: integer; size: integer): pointer;
  end;

implementation

resourcestring
  rs_alloc_error = 'VirtualAlloc failed to allocate %d bytes. You probably don''t have enough system '
    + 'memory free. Either install more RAM, or increase the maximum allowed ' + 'paging size';
  rs_ce_pointerscan_memory_manager = 'CE Pointerscan memory manager';
  rs_bma_virtual_alloc_failed_you_probably_dont_have_enought_virtual_memory_free_etc =
    'VirtualAlloc failed. You probably don''t have enough virtual memory free. Use the 64-bit version instead';

constructor t_big_memory_alloc_handler.Create;
begin
  currentbuffer := nil;
  memoryleft := 0;
  lastsize := 1;

  allocssize := 32;
  allocspos := 0;
  setlength(allocs, 32);
end;

destructor t_big_memory_alloc_handler.Destroy;
var
  i: integer;
begin
  for i := 0 to length(allocs) - 1 do
    VirtualFree(allocs[i], 0, MEM_RELEASE);

  setlength(allocs, 0);

  inherited Destroy;
end;

function t_big_memory_alloc_handler.alloc(size: integer): pointer;
var
  newsize: size_t;
  flAllocationType: dword;
  lpm: size_t;
  e: integer;
begin
  try
    if size > memoryleft then
    begin

      lpm := GetLargePageMinimum;
      newsize := lpm;
      if newsize = 0 then
        newsize := 2 * 1024 * 1024;

      newsize := newsize * lastsize;
      if newsize < 16 * 1024 * 1024 then
        Inc(lastsize);

      while newsize < size do
      begin
        newsize := newsize * lastsize;
        if newsize < 16 * 1024 * 1024 then
          Inc(lastsize);

      end;

      flAllocationType := MEM_COMMIT or MEM_RESERVE;
      if lpm > 0 then
        flAllocationType := flAllocationType or MEM_LARGE_PAGES;

      currentbuffer := VirtualAlloc(nil, newsize, flAllocationType, PAGE_READWRITE);
      while (currentbuffer = nil) and (newsize > size) do
      begin
        currentbuffer := VirtualAlloc(nil, newsize, MEM_COMMIT or MEM_RESERVE, PAGE_READWRITE);
        if currentbuffer = nil then
          newsize := newsize div 2;
      end;

      if currentbuffer = nil then
      begin
        {$ifdef cpu64}
          raise exception.create(format(rs_alloc_error,[newsize]));
        {$else}
        raise Exception.Create(
          rs_bma_virtual_alloc_failed_you_probably_dont_have_enought_virtual_memory_free_etc);
        {$endif}
      end;

      allocs[allocspos] := currentbuffer;
      Inc(allocspos);
      if allocspos >= allocssize then
      begin
        allocssize := min(allocssize * 2, allocssize + 4096);
        setlength(allocs, allocssize);
      end;

      memoryleft := newsize;
    end;

    Result := currentBuffer;
    Inc(pbyte(currentbuffer), size);
    Dec(memoryleft, size);
  except
    on e: Exception do
    begin
      messagebox(0, PChar(e.message), PChar(rs_ce_pointerscan_memory_manager), 0);
      raise Exception.Create(e.message);
    end;
  end;

end;

function t_big_memory_alloc_handler.realloc(old_address: pointer; oldsize: integer;
  size: integer): pointer;
begin
  Result := alloc(size);
  CopyMemory(Result, old_address, oldsize);
end;

end.
