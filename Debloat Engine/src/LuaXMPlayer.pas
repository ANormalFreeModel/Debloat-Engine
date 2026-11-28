unit LuaXMPlayer;

{$mode delphi}

interface

uses
  Classes, SysUtils, xmplayer_defines, xmplayer_server, lua, lauxlib, lualib, luafile, LuaHandler;

procedure initialize_lua_xm_player;

implementation

uses luaclass, LuaObject;

function xmplayer_playXM(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  lf: t_luafile;
  f: string;
  i: integer;
  o: TObject;
  s: TStream;
  no_loop: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if (xmplayer <> nil) and (parameters >= 1) then
  begin
    if parameters >= 2 then
      no_loop := lua_toboolean(L, 2)
    else
      no_loop := False;

    if lua_isuserdata(L, 1) then
    begin
      o := lua_to_ce_user_data(L, 1);
      if o is TStream then
        s := TStream(o)
      else
      if o is t_luafile then
        s := t_luafile(o).stream
      else
        exit;

      xmplayer.play_xm(s, no_loop);
    end
    else
      xmplayer.play_xm(Lua_ToString(L, 1), no_loop);
  end;

  lua_pop(L, lua_gettop(L));
end;

function xmplayer_pause(L: Plua_State): integer; cdecl;
var
  parameters: integer;
begin
  if xmplayer = nil then
    xmplayer := txm_player.Create;

  Result := 0;
  lua_pop(L, lua_gettop(L));

  if xmplayer <> nil then
    xmplayer.pause;
end;

function xmplayer_resume(L: Plua_State): integer; cdecl;
var
  parameters: integer;
begin
  if xmplayer = nil then
    xmplayer := txm_player.Create;

  Result := 0;
  lua_pop(L, lua_gettop(L));

  if xmplayer <> nil then
    xmplayer.resume;
end;

function xmplayer_stop(L: Plua_State): integer; cdecl;
var
  parameters: integer;
begin
  if xmplayer = nil then
    xmplayer := txm_player.Create;

  Result := 0;
  lua_pop(L, lua_gettop(L));

  if (xmplayer <> nil) then
    xmplayer.stop();
end;

function xmplayer_is_playing(L: Plua_State): integer; cdecl;
var
  parameters: integer;
begin
  if xmplayer = nil then
    xmplayer := txm_player.Create;

  Result := 0;
  lua_pop(L, lua_gettop(L));

  if xmplayer <> nil then
  begin
    Result := 1;
    lua_pushboolean(L, xmplayer.isPlaying);
  end;
end;

function xmplayer_setVolume(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  v: integer;
begin
  if xmplayer = nil then
    xmplayer := txm_player.Create;

  Result := 0;
  parameters := lua_gettop(L);
  if (xmplayer <> nil) and (parameters = 1) then
  begin
    v := lua_tointeger(L, -1);
    xmplayer.setVolume(v);
  end;

  lua_pop(L, lua_gettop(L));
end;

procedure xmplayer_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'setVolume', xmplayer_setVolume);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'isPlaying', xmplayer_is_playing);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'playXM', xmplayer_playXM);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'pause', xmplayer_pause);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'resume', xmplayer_resume);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'stop', xmplayer_stop);
end;

procedure initialize_lua_xm_player;
begin
  lua_register_object('xmplayer', xmplayer);
  Lua_register(lua_vm, 'xmplayer_playXM', xmplayer_playXM);
  Lua_register(lua_vm, 'xmplayer_pause', xmplayer_pause);
  Lua_register(lua_vm, 'xmplayer_resume', xmplayer_resume);
  Lua_register(lua_vm, 'xmplayer_stop', xmplayer_stop);
  Lua_register(lua_vm, 'xmplayer_isPlaying', xmplayer_is_playing);
end;

initialization
  luaclass_register(txm_player, xmplayer_add_meta_data);

end.
