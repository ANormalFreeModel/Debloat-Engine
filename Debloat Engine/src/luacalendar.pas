unit LuaCalendar;

{$mode delphi}

interface

uses
  Classes, SysUtils, lua, lualib, lauxlib, LuaHandler,
  pluginexports, Controls, ComCtrls, betterControls;

procedure initialize_lua_calendar;

implementation

uses luaclass, LuaWinControl, Calendar;

function create_calendar(L: Plua_State): integer; cdecl;
var
  Calendar: TCalendar;
  parameters: integer;
  owner: TWincontrol;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
    owner := lua_to_ce_user_data(L, -parameters)
  else
    owner := nil;

  lua_pop(L, lua_gettop(L));

  Calendar := TCalendar.Create(owner);
  if owner <> nil then
    Calendar.Parent := owner;

  luaclass_new_class(L, Calendar);
  Result := 1;
end;

function setFormat(s: string): string;
begin
  if (uppercase(s) = 'LOCALSHORT') or (s = '') then
    Result := FormatSettings.ShortDateFormat
  else if (uppercase(s) = 'LOCALLONG') then
    Result := FormatSettings.LongDateFormat
  else
    Result := s;
end;

function str_to_date_guess_sep(s, f: string): TDateTime;
var
  date: TDateTime;
begin
  try
    date := StrToDate(s, f, '-');
  except
    try
      date := StrToDate(s, f, '/');
    except
      date := StrToDate(s, f, '.');
    end;
  end;
  Result := date;
end;

function calendar_get_date_local_format(L: PLua_State): integer; cdecl;
var
  cal: TCalendar;
begin
  cal := luaclass_get_class_object(L);
  lua_pushstring(L, AnsiToUtf8(cal.Date));
  Result := 1;
end;

function calendar_get_date(L: PLua_State): integer; cdecl;
var
  cal: TCalendar;
  s: string;
begin
  cal := luaclass_get_class_object(L);
  DateTimeToString(s, 'yyyy-mm-dd', cal.DateTime);
  lua_pushstring(L, AnsiToUtf8(s));
  Result := 1;
end;

function calendar_set_date(L: PLua_State): integer; cdecl;
var
  cal: TCalendar;
  s: string;
begin
  Result := 0;
  cal := luaclass_get_class_object(L);
  if lua_gettop(l) >= 1 then
  begin
    s := Lua_ToString(L, -1);
    cal.DateTime := StrToDate(s, 'yyyy-mm-dd', '-');
  end;
end;

function calendar_diff_days(L: PLua_state): integer; cdecl;
var
  s, format: string;
  parameters: integer;
  number: integer;
begin
  Result := 1;
  parameters := lua_gettop(L);

  if parameters >= 2 then
  begin
    if parameters = 3 then format := setFormat(Lua_ToString(L, 3))
    else
      format := 'yyyy-mm-dd';

    s := Lua_ToString(L, 1);
    number := trunc(str_to_date_guess_sep(s, format));
    s := Lua_ToString(L, 2);
    number := number - trunc(str_to_date_guess_sep(s, format));
    lua_pushinteger(L, number);
  end
  else
    raise Exception.Create(rs_incorrect_number_of_parameters);
end;

function calendar_date_to_number(L: PLua_state): integer; cdecl;
var
  s, format: string;
  parameters: integer;
begin
  Result := 1;
  parameters := lua_gettop(L);

  if parameters >= 1 then
  begin
    if parameters = 2 then format := setFormat(Lua_ToString(L, 2))
    else
      format := 'yyyy-mm-dd';

    s := Lua_ToString(L, 1);
    lua_pushinteger(L, trunc(str_to_date_guess_sep(s, format)));
  end
  else
    raise Exception.Create(rs_incorrect_number_of_parameters);
end;

function calendar_number_to_date(L: PLua_state): integer; cdecl;
var
  s, format: string;
  parameters: integer;
begin
  Result := 1;
  parameters := lua_gettop(L);

  if parameters >= 1 then
  begin
    if parameters = 2 then format := setFormat(Lua_ToString(L, 2))
    else
      format := 'yyyy-mm-dd';

    DateTimeToString(s, format, Lua_ToInteger(L, 1));
    lua_pushstring(L, AnsiToUtf8(s));
  end
  else
    raise Exception.Create(rs_incorrect_number_of_parameters);
end;

procedure calendar_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  wincontrol_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getDateLocalFormat',
    calendar_get_date_local_format);
  luaclass_add_property_to_table(L, metatable, userdata, 'Date', calendar_get_date,
    calendar_set_date);
end;

procedure initialize_lua_calendar;
begin
  lua_register(lua_vm, 'createCalendar', create_calendar);
  lua_register(lua_vm, 'calendarDiffDays', calendar_diff_days);
  lua_register(lua_vm, 'calendarDateToNumber', calendar_date_to_number);
  lua_register(lua_vm, 'calendarNumberToDate', calendar_number_to_date);
end;

initialization
  luaclass_register(TCustomCalendar, calendar_add_meta_data);

end.
