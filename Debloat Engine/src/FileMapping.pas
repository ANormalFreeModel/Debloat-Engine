unit FileMapping;

{$MODE Delphi}

interface

uses {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Classes, SysUtils;

type
  e_file_map_error = class(Exception);

  t_file_mapping = class
  private
    FileHandle: THandle;
    FileMapping: THandle;
    f_file_content: pointer;
    FFileSize: Qword;
    FFilename: string;
  public
    property fileContent: pointer read f_file_content;
    property filesize: qword read FFileSize;
    property filename: string read FFilename;
    constructor Create(filename: string);
    destructor Destroy; override;
  end;

implementation

resourcestring
  rs_does_not_exist = '%s does not exist';
  rs_mapping_failed = 'Mapping failed';
  rs_failed_creating_a_proper_view = 'Failed creating a proper view';

destructor t_file_mapping.Destroy;
begin

  if f_file_content <> nil then
    UnmapViewOfFile(f_file_content);

  if FileMapping <> 0 then
    CloseHandle(FileMapping);

  if FileHandle <> 0 then
    CloseHandle(FileHandle);

  inherited Destroy;
end;

constructor t_file_mapping.Create(filename: string);
begin
  inherited Create;

  try

    FileHandle := CreateFile(PChar(filename), GENERIC_READ or GENERIC_WRITE,
      FILE_SHARE_READ, nil, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
    if (FileHandle = 0) or (FileHandle = INVALID_HANDLE_VALUE) then
      FileHandle := CreateFile(PChar(filename), GENERIC_READ, FILE_SHARE_READ,
        nil, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);

    if (FileHandle = 0) or (FileHandle = INVALID_HANDLE_VALUE) then
      raise e_file_map_error.Create(Format(rs_does_not_exist, [filename]));

    FFileSize := 0;
    FFileSize := GetFileSize(FileHandle, pointer(ptruint(@fileSize) + 4));

    if FFileSize = 0 then
      raise e_file_map_error.Create('Can not map an empty file');

    FileMapping := CreateFileMapping(FileHandle, nil, PAGE_WRITECOPY, 0, 0, nil);
    if (FileMapping = 0) or (FileMapping = INVALID_HANDLE_VALUE) then
      raise e_file_map_error.Create(rs_mapping_failed);

    f_file_content := MapViewOfFile(FileMapping, FILE_MAP_COPY, 0, 0, 0);
    if f_file_content = nil then raise e_file_map_error.Create(rs_failed_creating_a_proper_view);

    ffilename := filename;
  except
    on e: Exception do
    begin
      if (FileMapping <> 0) and (filemapping <> INVALID_HANDLE_VALUE) then
        CloseHandle(FileMapping);

      if (FileHandle <> 0) and (FileHandle <> INVALID_HANDLE_VALUE) then
        CloseHandle(FileHandle);

      raise e_file_map_error.Create(e.message);
    end;
  end;

end;

end.
