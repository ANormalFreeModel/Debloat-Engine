unit SaveFirstScan;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, LCLType,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  SysUtils, fileutil, LCLIntf, Classes, CEFuncProc, commonTypeDefs;

type
  t_save_first_scan_thread = class(tthread)
  private

  public
    folder: string;
    newscanmethod: boolean;
    mem_region: p_memory_regions;
    pmem_region_pos: pinteger;
    buffer: pointer;
    procedure Execute; override;
    constructor Create(folder: string; suspended: boolean; mem_region: p_memory_regions;
      pmem_region_pos: pinteger; buffer: pointer); overload;
  end;

implementation

procedure t_save_first_scan_thread.Execute;
var
  datatype: string[6];
  i: integer;

  p: ^byte;
  regioncount: integer;

  old_address_file, old_memory_file, new_address_file, new_memory_file: Tfilestream;
begin
  if terminated then exit;

  regioncount := pmem_region_pos^;

  if newscanmethod then
    Dec(regioncount);

  old_address_file := nil;
  old_memory_file := nil;
  new_address_file := nil;
  new_memory_file := nil;

  try
    old_address_file := TFileStream.Create(folder + 'ADDRESSES.TMP', fmopenread or fmShareDenyNone);
    old_memory_file := TFileStream.Create(folder + 'MEMORY.TMP', fmopenread or fmShareDenyNone);

    if terminated then exit;

    old_address_file.ReadBuffer(datatype, sizeof(datatype));

    if datatype = 'REGION' then
    begin

      new_address_file := TFileStream.Create(folder + 'ADDRESSES.FIRST', fmCreate);
      new_memory_file := TFileStream.Create(folder + 'MEMORY.FIRST', fmCreate);

      new_address_file.WriteBuffer(datatype, sizeof(datatype));

      p := buffer;
      for i := 0 to regioncount do
      begin
        new_address_file.WriteBuffer(mem_region^[i], sizeof(mem_region^[i]));
        new_memory_file.WriteBuffer(p^, mem_region^[i].MemorySize);
        Inc(p, mem_region^[i].MemorySize);

        if terminated then exit;
      end;
    end
    else
    begin

      copyfile(PChar(folder + 'ADDRESSES.TMP'), PChar(folder + 'ADDRESSES.FIRST'), False);
      if terminated then exit;
      copyfile(PChar(folder + 'MEMORY.TMP'), PChar(folder + 'MEMORY.FIRST'), False);
    end;

  finally
    if old_address_file <> nil then
      old_address_file.Free;

    if old_memory_file <> nil then
      old_memory_file.Free;

    if new_address_file <> nil then
      new_address_file.Free;

    if new_memory_file <> nil then
      new_memory_file.Free;
  end;
end;

constructor t_save_first_scan_thread.Create(folder: string; suspended: boolean;
  mem_region: p_memory_regions; pmem_region_pos: pinteger; buffer: pointer);
begin
  self.folder := folder;
  newscanmethod := True;
  self.mem_region := mem_region;
  self.pmem_region_pos := pmem_region_pos;
  self.buffer := buffer;
  inherited Create(suspended);
end;

end.
