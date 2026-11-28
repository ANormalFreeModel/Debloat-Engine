unit LuaMemoryView;

{$mode delphi}

interface

uses
  Forms, Classes, SysUtils, lua;

procedure initialize_lua_memory_view;

implementation

uses luahandler, luaclass, MemoryBrowserFormUnit;

function create_memory_view(L: PLua_state): integer; cdecl;
begin
  luaclass_new_class(L, t_memory_browser.Create(application));
  Result := 1;
end;

function memoryview_get_hexadecimal_view(L: PLua_state): integer; cdecl;
var
  m: t_memory_browser;
begin
  m := luaclass_get_class_object(L);
  luaclass_new_class(L, m.hexview);
  Result := 1;
end;

function memoryview_get_disassembler_view(L: PLua_state): integer; cdecl;
var
  m: t_memory_browser;
begin
  m := luaclass_get_class_object(L);
  luaclass_new_class(L, m.disassemblerview);
  Result := 1;
end;

procedure initialize_lua_memory_view;
begin
  lua_register(lua_vm, 'createMemoryView', create_memory_view);
  lua_register(lua_vm, 'memoryview_getDisassemblerView', memoryview_get_disassembler_view);
  lua_register(lua_vm, 'memoryview_getHexadecimalView', memoryview_get_hexadecimal_view);

end;

end.
