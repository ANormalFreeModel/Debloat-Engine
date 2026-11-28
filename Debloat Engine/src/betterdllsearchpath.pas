unit BetterDLLSearchPath;

{$mode delphi}

interface

{$ifdef windows}

uses
  windows, sysutils;

const
  LOAD_LIBRARY_SEARCH_DEFAULT_DIRS=$1000;
  LOAD_LIBRARY_SEARCH_USER_DIRS=$400;

var
  add_dll_directory: function(dir: PWideChar):pointer; stdcall;
  remove_dll_directory: function(cookie: pointer): BOOL; stdcall;
  set_default_dll_directories: function(v: dword):BOOL; stdcall;

  dll_directory_cookie: pointer=nil;
{$endif}

implementation

{$ifdef windows}
function add_dll_directory_ni(dir: PWideChar):pointer; stdcall;
begin
  result:=nil;
end;

function remove_dll_directory_ni(cookie: pointer): BOOL; stdcall;
begin
  result:=true;
end;

function set_default_dll_directories_ni(v:dword):BOOL; stdcall;
begin
  result:=false;
end;

procedure better_dll_search_path_init;
var
  k: THandle;
  p: widestring;
begin
  k:=LoadLibrary('kernel32.dll');
  set_default_dll_directories:=GetProcAddress(k,'SetDefaultDllDirectories');
  add_dll_directory:=GetProcAddress(k,'AddDllDirectory');
  remove_dll_directory:=GetProcAddress(k,'AddDllDirectory');

  if assigned(set_default_dll_directories) then
    set_default_dll_directories(LOAD_LIBRARY_SEARCH_DEFAULT_DIRS or LOAD_LIBRARY_SEARCH_USER_DIRS)
  else
    set_default_dll_directories:=@set_default_dll_directories_ni;

{$warn 4104 off}
  if assigned(add_dll_directory) then
  begin
{$ifdef cpu32}
    p:=ExtractFilePath(ParamStr(0))+'win32';
{$else}
    p:=ExtractFilePath(ParamStr(0))+'win64';
{$endif}
    dll_directory_cookie:=add_dll_directory(@p[1]);
  end
  else
    add_dll_directory:=@add_dll_directory_ni;

  if not assigned(remove_dll_directory) then
    remove_dll_directory:=@remove_dll_directory_ni;

{$warn 4104 on}
end;

initialization
  better_dll_search_path_init;

{$endif}

end.
