unit LuaSQL;

{$mode delphi}

interface

uses
  Classes, SysUtils, DB, sqldb, sqlite3, sqlite3conn, odbcconn, BufDataset,
  LuaComponent, LuaClass, luaobject, lua, lualib, lauxlib, typinfo;

procedure initialize_lua_sql;

implementation

uses LuaHandler, LuaCollection, LuaCollectionItem, LuaByteTable;

function createSQLQuery(L: Plua_State): integer; cdecl;
var
  owner: TComponent;
begin
  if lua_gettop(L) = 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  luaclass_new_class(L, TSQLQuery.Create(owner));
  Result := 1;

end;

function create_sql_transaction(L: Plua_State): integer; cdecl;
var
  owner: TComponent;
begin
  if lua_gettop(L) = 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  luaclass_new_class(L, TSQLTransaction.Create(owner));
  Result := 1;
end;

function create_sq_lite3_connection(L: Plua_State): integer; cdecl;
var
  owner: TComponent;
begin
  if lua_gettop(L) = 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  luaclass_new_class(L, TSQLite3Connection.Create(owner));
  Result := 1;
end;

function set_sq_lite_library_name(L: Plua_State): integer; cdecl;
begin
  if lua_gettop(L) = 1 then
    SQLiteLibraryName := Lua_ToString(L, 1);

  Result := 0;
end;

function sqlite3connection_create_db(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLite3Connection(luaclass_get_class_object(L)).CreateDB;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function sqlite3connection_drop_db(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLite3Connection(luaclass_get_class_object(L)).DropDB;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function sqlite3connection_get_insert_id(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, TSQLite3Connection(luaclass_get_class_object(L)).GetInsertID);
  Result := 1;
end;

function create_odbc_connection(L: Plua_State): integer; cdecl;
var
  owner: TComponent;
begin
  if lua_gettop(L) = 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  luaclass_new_class(L, TODBCConnection.Create(owner));
  Result := 1;
end;

function sqlconnection_start_transaction(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLConnection(luaclass_get_class_object(L)).StartTransaction;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function sqlconnection_end_transaction(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLConnection(luaclass_get_class_object(L)).EndTransaction;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function sqlconnection_execute_direct(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    try
      TSQLConnection(luaclass_get_class_object(L)).ExecuteDirect(Lua_ToString(L, 1));
    except
      on e: Exception do
      begin
        lua_pushstring(L, e.message);
        lua_error(L);
      end;
    end;
  end;
end;

function sqlconnection_get_field_names(L: Plua_State): integer; cdecl;
var
  tablename: string;
  s: TStringList;
  i: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    tablename := Lua_ToString(L, 1);
    try
      s := TStringList.Create;
      try
        TSQLConnection(luaclass_get_class_object(L)).GetFieldNames(tablename, s);

        Result := 1;
        lua_newtable(L);
        for i := 0 to s.Count - 1 do
        begin
          lua_pushinteger(L, i + 1);
          lua_pushstring(L, s[i]);
          lua_settable(L, -3);
        end;
      finally
        s.Free;
      end;
    except
      on e: Exception do
      begin
        lua_pushstring(L, e.message);
        lua_error(L);
      end;
    end;
  end;
end;

function sqlconnection_get_table_names(L: Plua_State): integer; cdecl;
var
  s: TStringList;
  i: integer;
begin
  Result := 0;

  try
    s := TStringList.Create;
    try
      TSQLConnection(luaclass_get_class_object(L)).GetTableNames(s);

      Result := 1;
      lua_newtable(L);
      for i := 0 to s.Count - 1 do
      begin
        lua_pushinteger(L, i + 1);
        lua_pushstring(L, s[i]);
        lua_settable(L, -3);
      end;
    finally
      s.Free;
    end;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;

end;

function database_get_transaction_count(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, TDatabase(luaclass_get_class_object(L)).TransactionCount);
  Result := 1;
end;

function customconnection_open(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TCustomConnection(luaclass_get_class_object(L)).Open;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function customconnection_close(L: Plua_State): integer; cdecl;
var
  force: boolean;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
    force := lua_toboolean(L, 1)
  else
    force := False;

  try
    TCustomConnection(luaclass_get_class_object(L)).Close(force);
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function dbtransaction_get_data_base(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, TDBTransaction(luaclass_get_class_object(L)).DataBase);
  Result := 1;
end;

function dbtransaction_set_data_base(L: Plua_State): integer; cdecl;
begin
  try
    TDBTransaction(luaclass_get_class_object(L)).DataBase := lua_to_ce_user_data(L, 1);
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;

  Result := 0;
end;

function dbtransaction_close_data_sets(L: Plua_State): integer; cdecl;
begin
  TDBTransaction(luaclass_get_class_object(L)).CloseDataSets;
  Result := 0;
end;

function sqltransaction_commit(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLTransaction(luaclass_get_class_object(L)).Commit;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function sqltransaction_commit_retaining(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLTransaction(luaclass_get_class_object(L)).CommitRetaining;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function sqltransaction_rollback(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLTransaction(luaclass_get_class_object(L)).rollback;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function sqltransaction_rollback_retaining(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLTransaction(luaclass_get_class_object(L)).rollbackRetaining;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function sqltransaction_start_transaction(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLTransaction(luaclass_get_class_object(L)).StartTransaction;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function sqltransaction_end_transaction(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  try
    TSQLTransaction(luaclass_get_class_object(L)).EndTransaction;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function dataset_get_block_read_size(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tdataset(luaclass_get_class_object(L)).BlockReadSize);
  Result := 1;
end;

function dataset_set_block_read_size(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  tdataset(luaclass_get_class_object(L)).BlockReadSize := lua_tointeger(L, 1);
end;

function dataset_get_bof(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).BOF);
  Result := 1;
end;

function dataset_get_can_modify(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).CanModify);
  Result := 1;
end;

function dataset_get_default_fields(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).DefaultFields);
  Result := 1;
end;

function dataset_get_eof(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).EOF);
  Result := 1;
end;

function dataset_get_field_count(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tdataset(luaclass_get_class_object(L)).FieldCount);
  Result := 1;
end;

function dataset_get_fields(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, tdataset(luaclass_get_class_object(L)).Fields);
  Result := 1;
end;

function dataset_get_found(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).Found);
  Result := 1;
end;

function dataset_get_modified(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).Modified);
  Result := 1;
end;

function dataset_get_is_uni_directional(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).IsUniDirectional);
  Result := 1;
end;

function dataset_get_record_count(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tdataset(luaclass_get_class_object(L)).RecordCount);
  Result := 1;
end;

function dataset_get_rec_no(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tdataset(luaclass_get_class_object(L)).RecNo);
  Result := 1;
end;

function dataset_set_rec_no(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  tdataset(luaclass_get_class_object(L)).RecNo := lua_tointeger(L, 1);
end;

function dataset_get_field_values(L: PLua_State): integer; cdecl;
var
  dataset: TDataSet;
  v: string;
begin
  Result := 0;
  dataset := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    v := Lua_ToString(L, 1);

    lua_pushvariant(L, dataset.FieldValues[v]);
    Result := 1;
  end;
end;

function dataset_get_filter(L: Plua_State): integer; cdecl;
begin
  lua_pushstring(L, tdataset(luaclass_get_class_object(L)).Filter);
  Result := 1;
end;

function dataset_set_filter(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  tdataset(luaclass_get_class_object(L)).Filter := Lua_ToString(L, 1);
end;

function dataset_get_filtered(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).Filtered);
  Result := 1;
end;

function dataset_set_filtered(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  tdataset(luaclass_get_class_object(L)).Filtered := lua_toboolean(L, 1);
end;

function dataset_set_field_values(L: PLua_State): integer; cdecl;
var
  dataset: TDataSet;
  v: string;
begin
  Result := 0;
  dataset := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    v := Lua_ToString(L, 1);
    dataset.FieldValues[v] := lua_tovariant(L, 2);
  end;
end;

function dataset_get_filter_options(L: Plua_State): integer; cdecl;
var
  ti: PTypeInfo;
begin
  ti := typeinfo(TFilterOptions);

  lua_pushstring(L, SetToString(ti,
    integer(tdataset(luaclass_get_class_object(L)).FilterOptions), True));
  Result := 1;
end;

function dataset_set_filter_options(L: Plua_State): integer; cdecl;
var
  ti: PTypeInfo;
begin
  ti := typeinfo(TFilterOptions);

  tdataset(luaclass_get_class_object(L)).FilterOptions :=
    TFilterOptions(StringToSet(ti, Lua_ToString(L, 1)));
  Result := 0;
end;

function dataset_get_active(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).Active);
  Result := 1;
end;

function dataset_set_active(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  tdataset(luaclass_get_class_object(L)).Active := lua_toboolean(L, 1);
end;

function dataset_get_auto_calc_fields(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).AutoCalcFields);
  Result := 1;
end;

function dataset_set_auto_calc_fields(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  tdataset(luaclass_get_class_object(L)).AutoCalcFields := lua_toboolean(L, 1);
end;

function dataset_append(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).Append;
  Result := 0;
end;

function dataset_cancel(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).cancel;
  Result := 0;
end;

function dataset_check_browse_mode(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).CheckBrowseMode;
  Result := 0;
end;

function dataset_clear_fields(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).ClearFields;
  Result := 0;
end;

function dataset_close(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).Close;
  Result := 0;
end;

function dataset_controls_disabled(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).ControlsDisabled);
  Result := 1;
end;

function dataset_cursor_pos_changed(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).CursorPosChanged;
  Result := 0;
end;

function dataset_delete(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).Delete;
  Result := 0;
end;

function dataset_disable_controls(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).DisableControls;
  Result := 0;
end;

function dataset_edit(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).Edit;
  Result := 0;
end;

function dataset_enable_controls(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).EnableControls;
  Result := 0;
end;

function dataset_field_by_name(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, tdataset(luaclass_get_class_object(L)).FieldByName(lua_tostring(L, 1)));
  Result := 1;
end;

function dataset_find_field(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, tdataset(luaclass_get_class_object(L)).FindField(lua_tostring(L, 1)));
  Result := 1;
end;

function dataset_find_first(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).FindFirst);
  Result := 1;
end;

function dataset_find_last(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).FindLast);
  Result := 1;
end;

function dataset_find_next(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).FindNext);
  Result := 1;
end;

function dataset_find_prior(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).FindPrior);
  Result := 1;
end;

function dataset_first(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).First;
  Result := 0;
end;

function dataset_insert(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).Insert;
  Result := 0;
end;

function dataset_is_empty(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).IsEmpty);
  Result := 1;
end;

function dataset_last(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).last;
  Result := 0;
end;

function dataset_locate(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tdataset(luaclass_get_class_object(L)).Locate(Lua_ToString(L, 1),
    lua_tovariant(L, 2), TLocateOptions(
    StringToSet(PTypeInfo(typeinfo(TLocateOptions)), lua_tovariant(L, 3)))));
  Result := 1;
end;

function dataset_lookup(L: Plua_State): integer; cdecl;
begin
  lua_pushvariant(L, tdataset(luaclass_get_class_object(L)).Lookup(Lua_ToString(L, 1),
    lua_tovariant(L, 2), lua_tostring(L, 3)));
  Result := 1;
end;

function dataset_move_by(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tdataset(luaclass_get_class_object(L)).MoveBy(lua_tointeger(L, 1)));
  Result := 1;
end;

function dataset_next(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).Next;
  Result := 0;
end;

function dataset_open(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).Open;
  Result := 0;
end;

function dataset_post(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).post;
  Result := 0;
end;

function dataset_prior(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).prior;
  Result := 0;
end;

function dataset_refresh(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).refresh;
  Result := 0;
end;

function dataset_update_cursor_pos(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).UpdateCursorPos;
  Result := 0;
end;

function dataset_update_record(L: Plua_State): integer; cdecl;
begin
  tdataset(luaclass_get_class_object(L)).UpdateRecord;
  Result := 0;
end;

procedure dataset_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  component_add_meta_data(L, metatable, userdata);

  luaclass_add_property_to_table(L, metatable, userdata, 'BlockReadSize',
    dataset_get_block_read_size, dataset_set_block_read_size);
  luaclass_add_property_to_table(L, metatable, userdata, 'BOF', dataset_get_bof, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'CanModify', dataset_get_can_modify, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'DefaultFields',
    dataset_get_default_fields, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'EOF', dataset_get_eof, nil);

  luaclass_add_property_to_table(L, metatable, userdata, 'FieldCount',
    dataset_get_field_count, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Fields', dataset_get_fields, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Found', dataset_get_found, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Modified', dataset_get_modified, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'IsUniDirectional',
    dataset_get_is_uni_directional, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'RecordCount',
    dataset_get_record_count, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'RecNo', dataset_get_rec_no,
    dataset_set_rec_no);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'FieldValues',
    dataset_get_field_values, dataset_set_field_values);
  luaclass_add_property_to_table(L, metatable, userdata, 'Filter', dataset_get_filter,
    dataset_set_filter);
  luaclass_add_property_to_table(L, metatable, userdata, 'Filtered',
    dataset_get_filtered, dataset_set_filtered);
  luaclass_add_property_to_table(L, metatable, userdata, 'FilterOptions',
    dataset_get_filter_options, dataset_set_filter_options);
  luaclass_add_property_to_table(L, metatable, userdata, 'Active', dataset_get_active,
    dataset_set_active);
  luaclass_add_property_to_table(L, metatable, userdata, 'AutoCalcFields',
    dataset_get_auto_calc_fields, dataset_set_auto_calc_fields);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'append', dataset_append);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'cancel', dataset_cancel);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'checkBrowseMode',
    dataset_check_browse_mode);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clearFields',
    dataset_clear_fields);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'close', dataset_close);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'controlsDisabled',
    dataset_controls_disabled);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'cursorPosChanged',
    dataset_cursor_pos_changed);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'delete', dataset_delete);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'disableControls',
    dataset_disable_controls);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'edit', dataset_edit);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'enableControls',
    dataset_enable_controls);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'fieldByName',
    dataset_field_by_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'findField', dataset_find_field);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'findFirst', dataset_find_first);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'findLast', dataset_find_last);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'findNext', dataset_find_next);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'findPrior', dataset_find_prior);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'first', dataset_First);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'insert', dataset_Insert);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'isEmpty', dataset_is_empty);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'last', dataset_Last);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'locate', dataset_locate);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'lookup', dataset_lookup);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'moveBy', dataset_move_by);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'next', dataset_next);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'open', dataset_open);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'post', dataset_post);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'prior', dataset_prior);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'refresh', dataset_refresh);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'updateCursorPos',
    dataset_update_cursor_pos);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'updateRecord',
    dataset_update_record);
end;

function dbdataset_get_database(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, tdbdataset(luaclass_get_class_object(L)).DataBase);
  Result := 1;
end;

function dbdataset_set_database(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  tdbdataset(luaclass_get_class_object(L)).DataBase := lua_to_ce_user_data(L, 1);
end;

function dbdataset_get_transaction(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, tdbdataset(luaclass_get_class_object(L)).Transaction);
  Result := 1;
end;

function dbdataset_set_transaction(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  tdbdataset(luaclass_get_class_object(L)).Transaction := lua_to_ce_user_data(L, 1);
end;

procedure dbdataset_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  dataset_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'Database',
    dbdataset_get_database, dbdataset_set_database);
  luaclass_add_property_to_table(L, metatable, userdata, 'Transaction',
    dbdataset_get_transaction, dbdataset_set_transaction);
end;

function custombufdataset_get_max_indexes_count(L: Plua_State): integer; cdecl;
begin
  Result := 1;
  lua_pushinteger(L, TCustomBufDataset(luaclass_get_class_object(L)).MaxIndexesCount);
end;

function custombufdataset_set_max_indexes_count(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  TCustomBufDataset(luaclass_get_class_object(L)).MaxIndexesCount := lua_tointeger(L, 1);
end;

function custombufdataset_get_change_count(L: Plua_State): integer; cdecl;
begin
  Result := 1;
  lua_pushinteger(L, TCustomBufDataset(luaclass_get_class_object(L)).ChangeCount);
end;

function custombufdataset_get_read_only(L: Plua_State): integer; cdecl;
begin
  Result := 1;
  lua_pushboolean(L, TCustomBufDataset(luaclass_get_class_object(L)).ReadOnly);
end;

function custombufdataset_set_read_only(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  TCustomBufDataset(luaclass_get_class_object(L)).ReadOnly := lua_toboolean(L, 1);
end;

procedure custombufdataset_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  dbdataset_add_meta_data(L, metatable, userdata);

  luaclass_add_property_to_table(L, metatable, userdata, 'MaxIndexesCount',
    custombufdataset_get_max_indexes_count, custombufdataset_set_max_indexes_count);
  luaclass_add_property_to_table(L, metatable, userdata, 'ChangeCount',
    custombufdataset_get_change_count, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'ReadOnly',
    custombufdataset_get_read_only, custombufdataset_set_read_only);
end;

function customsqlquery_get_prepared(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, TCustomSQLQuery(luaclass_get_class_object(L)).Prepared);
  Result := 1;
end;

function customsqlquery_get_sql_connection(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, TCustomSQLQuery(luaclass_get_class_object(L)).SQLConnection);
  Result := 1;
end;

function customsqlquery_set_sql_connection(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  TCustomSQLQuery(luaclass_get_class_object(L)).SQLConnection := lua_to_ce_user_data(L, 1);
end;

function customsqlquery_get_sql_transaction(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, TCustomSQLQuery(luaclass_get_class_object(L)).SQLTransaction);
  Result := 1;
end;

function customsqlquery_set_sql_transaction(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  TCustomSQLQuery(luaclass_get_class_object(L)).SQLTransaction := lua_to_ce_user_data(L, 1);
end;

function customsqlquery_get_change_count(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, TCustomSQLQuery(luaclass_get_class_object(L)).ChangeCount);
  Result := 1;
end;

function customsqlquery_prepare(L: Plua_State): integer; cdecl;
begin
  TCustomSQLQuery(luaclass_get_class_object(L)).Prepare;
  Result := 0;
end;

function customsqlquery_unprepare(L: Plua_State): integer; cdecl;
begin
  TCustomSQLQuery(luaclass_get_class_object(L)).unPrepare;
  Result := 0;
end;

function customsqlquery_exec_sql(L: Plua_State): integer; cdecl;
begin
  TCustomSQLQuery(luaclass_get_class_object(L)).ExecSQL;
  Result := 0;
end;

function customsqlquery_rows_affected(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, TCustomSQLQuery(luaclass_get_class_object(L)).rowsAffected);
  Result := 1;
end;

function customsqlquery_param_by_name(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, TCustomSQLQuery(luaclass_get_class_object(L)).ParamByName(
    Lua_ToString(L, 1)));
  Result := 1;
end;

procedure customsqlquery_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  custombufdataset_add_meta_data(L, metatable, userdata);

  luaclass_add_property_to_table(L, metatable, userdata, 'Prepared',
    customsqlquery_get_prepared, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'SQLConnection',
    customsqlquery_get_sql_connection, customsqlquery_set_sql_connection);
  luaclass_add_property_to_table(L, metatable, userdata, 'SQLTransaction',
    customsqlquery_get_sql_transaction, customsqlquery_set_sql_transaction);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'prepare', customsqlquery_prepare);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'unprepare',
    customsqlquery_unprepare);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'execSQL', customsqlquery_exec_sql);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'rowsAffected',
    customsqlquery_rows_affected);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'paramByName',
    customsqlquery_param_by_name);
end;

function sqlquery_get_schema_type(L: Plua_State): integer; cdecl;
begin
  lua_pushstring(L, GetEnumName(typeinfo(TSchemaType),
    integer(tsqlquery(luaclass_get_class_object(L)).SchemaType)));
  Result := 1;
end;

function sqlquery_get_statement_type(L: Plua_State): integer; cdecl;
begin
  lua_pushstring(L, GetEnumName(typeinfo(TStatementType),
    integer(tsqlquery(luaclass_get_class_object(L)).StatementType)));
  Result := 1;
end;

procedure sqlquery_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  customsqlquery_add_meta_data(L, metatable, userdata);

  luaclass_add_property_to_table(L, metatable, userdata, 'SchemaType',
    sqlquery_get_schema_type, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'StatementType',
    sqlquery_get_statement_type, nil);

end;

function param_get_as_boolean(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tparam(luaclass_get_class_object(L)).AsBoolean);
  Result := 1;
end;

function param_set_as_boolean(L: Plua_State): integer; cdecl;
begin
  tparam(luaclass_get_class_object(L)).AsBoolean := lua_toboolean(L, 1);
  Result := 0;
end;

function param_get_as_byte_table(L: Plua_State): integer; cdecl;
var
  tb: Tbytes;
begin
  tb := tparam(luaclass_get_class_object(L)).AsBytes;
  LuaByteTable.create_byte_table_from_pointer(L, @tb[0], length(tb));
  Result := 1;
end;

function param_set_as_byte_table(L: Plua_State): integer; cdecl;
var
  maxsize: integer;
  tb: Tbytes;
begin
  maxsize := lua_objlen(l, 1);
  setlength(tb, maxsize);
  LuaByteTable.read_bytes_from_table(L, 1, @tb[0], maxsize);
  tparam(luaclass_get_class_object(L)).AsBytes := tb;

  Result := 0;
end;

function param_get_as_integer(L: Plua_State): integer; cdecl;
begin
  lua_pushInteger(L, tparam(luaclass_get_class_object(L)).AsInteger);
  Result := 1;
end;

function param_set_as_integer(L: Plua_State): integer; cdecl;
begin
  tparam(luaclass_get_class_object(L)).AsInteger := lua_toInteger(L, 1);
  Result := 0;
end;

function param_get_as_number(L: Plua_State): integer; cdecl;
begin
  lua_pushNumber(L, tparam(luaclass_get_class_object(L)).AsFloat);
  Result := 1;
end;

function param_set_as_number(L: Plua_State): integer; cdecl;
begin
  tparam(luaclass_get_class_object(L)).AsFloat := lua_toNumber(L, 1);
  Result := 0;
end;

function param_get_as_string(L: Plua_State): integer; cdecl;
begin
  lua_pushString(L, tparam(luaclass_get_class_object(L)).AsString);
  Result := 1;
end;

function param_set_as_string(L: Plua_State): integer; cdecl;
begin
  tparam(luaclass_get_class_object(L)).AsString := lua_toString(L, 1);
  Result := 0;
end;

function param_get_text(L: Plua_State): integer; cdecl;
begin
  lua_pushString(L, tparam(luaclass_get_class_object(L)).Text);
  Result := 1;
end;

function param_set_text(L: Plua_State): integer; cdecl;
begin
  tparam(luaclass_get_class_object(L)).Text := lua_toString(L, 1);
  Result := 0;
end;

function param_is_null(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tparam(luaclass_get_class_object(L)).IsNull);
  Result := 1;
end;

function params_add_param(L: Plua_State): integer; cdecl;
begin
  tparams(luaclass_get_class_object(L)).AddParam(tparam(lua_to_ce_user_data(L, 1)));
  Result := 0;
end;

function params_get_item(L: PLua_State): integer; cdecl;
var
  params: TParams;
  index: integer;
begin
  Result := 0;
  params := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_toInteger(L, 1);
    luaclass_new_class(L, params.Items[index]);
    Result := 1;
  end;
end;

function params_set_item(L: PLua_State): integer; cdecl;
var
  params: TParams;
  index: integer;
begin
  Result := 0;
  params := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    index := lua_toInteger(L, 1);
    params.Items[index] := lua_to_ce_user_data(L, 2);
  end;
end;

function field_get_as_variant(L: Plua_State): integer; cdecl;
begin
  try
    lua_pushvariant(L, tfield(luaclass_get_class_object(L)).Value);
    Result := 1;
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
end;

function field_set_as_variant(L: Plua_State): integer; cdecl;
begin
  try
    tfield(luaclass_get_class_object(L)).Value := lua_tovariant(L, 1);
  except
    on e: Exception do
    begin
      lua_pushstring(L, e.message);
      lua_error(L);
    end;
  end;
  Result := 0;
end;

function field_get_data_type(L: Plua_State): integer; cdecl;
begin
  lua_pushstring(L, GetEnumName(typeinfo(TFieldType),
    integer(tfield(luaclass_get_class_object(L)).DataType)));
  Result := 1;
end;

function field_get_size(L: Plua_State): integer; cdecl;
begin
  lua_pushInteger(L, tfield(luaclass_get_class_object(L)).Size);
  Result := 1;
end;

function field_set_size(L: Plua_State): integer; cdecl;
begin
  tfield(luaclass_get_class_object(L)).Size := lua_toInteger(L, 1);
  Result := 0;
end;

function field_get_as_boolean(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tfield(luaclass_get_class_object(L)).AsBoolean);
  Result := 1;
end;

function field_set_as_boolean(L: Plua_State): integer; cdecl;
begin
  tfield(luaclass_get_class_object(L)).AsBoolean := lua_toboolean(L, 1);
  Result := 0;
end;

function field_get_as_byte_table(L: Plua_State): integer; cdecl;
var
  tb: Tbytes;
begin
  tb := tfield(luaclass_get_class_object(L)).AsBytes;
  LuaByteTable.create_byte_table_from_pointer(L, @tb[0], length(tb));
  Result := 1;
end;

function field_set_as_byte_table(L: Plua_State): integer; cdecl;
var
  maxsize: integer;
  tb: Tbytes;
begin
  maxsize := lua_objlen(l, 1);
  setlength(tb, maxsize);
  LuaByteTable.read_bytes_from_table(L, 1, @tb[0], maxsize);
  tfield(luaclass_get_class_object(L)).AsBytes := tb;

  Result := 0;
end;

function field_get_as_integer(L: Plua_State): integer; cdecl;
begin
  lua_pushInteger(L, tfield(luaclass_get_class_object(L)).AsInteger);
  Result := 1;
end;

function field_set_as_integer(L: Plua_State): integer; cdecl;
begin
  tfield(luaclass_get_class_object(L)).AsInteger := lua_toInteger(L, 1);
  Result := 0;
end;

function field_get_as_number(L: Plua_State): integer; cdecl;
begin
  lua_pushNumber(L, tfield(luaclass_get_class_object(L)).AsFloat);
  Result := 1;
end;

function field_set_as_number(L: Plua_State): integer; cdecl;
begin
  tfield(luaclass_get_class_object(L)).AsFloat := lua_toNumber(L, 1);
  Result := 0;
end;

function field_get_as_string(L: Plua_State): integer; cdecl;
begin
  lua_pushString(L, tfield(luaclass_get_class_object(L)).AsString);
  Result := 1;
end;

function field_set_as_string(L: Plua_State): integer; cdecl;
begin
  tfield(luaclass_get_class_object(L)).AsString := lua_toString(L, 1);
  Result := 0;
end;

function field_get_text(L: Plua_State): integer; cdecl;
begin
  lua_pushString(L, tfield(luaclass_get_class_object(L)).Text);
  Result := 1;
end;

function field_set_text(L: Plua_State): integer; cdecl;
begin
  tfield(luaclass_get_class_object(L)).Text := lua_toString(L, 1);
  Result := 0;
end;

function field_is_null(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, tfield(luaclass_get_class_object(L)).IsNull);
  Result := 1;
end;

procedure field_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  component_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'Value', field_get_as_variant,
    field_set_as_variant);
  luaclass_add_property_to_table(L, metatable, userdata, 'DataType', field_get_data_type, nil);
  luaclass_add_property_to_table(L, metatable, userdata, 'Size', field_get_size, field_set_size);

  luaclass_add_property_to_table(L, metatable, userdata, 'AsBoolean',
    field_get_as_boolean, field_set_as_boolean);
  luaclass_add_property_to_table(L, metatable, userdata, 'AsByteTable',
    field_get_as_byte_table, field_set_as_byte_table);
  luaclass_add_property_to_table(L, metatable, userdata, 'AsInteger',
    field_get_as_integer, field_set_as_integer);
  luaclass_add_property_to_table(L, metatable, userdata, 'AsNumber',
    field_get_as_number, field_set_as_number);
  luaclass_add_property_to_table(L, metatable, userdata, 'AsString',
    field_get_as_string, field_set_as_string);
  luaclass_add_property_to_table(L, metatable, userdata, 'Text', field_get_text, field_set_text);
  luaclass_add_property_to_table(L, metatable, userdata, 'IsNull', field_is_null, nil);
end;

function fields_get_count(L: Plua_State): integer; cdecl;
begin
  lua_pushInteger(L, tfields(luaclass_get_class_object(L)).Count);
  Result := 1;
end;

function fields_get_fields(L: PLua_State): integer; cdecl;
var
  fields: Tfields;
  index: integer;
begin
  Result := 0;
  fields := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    index := lua_toInteger(L, 1);
    luaclass_new_class(L, fields.Fields[index]);
    Result := 1;
  end;
end;

function fields_set_fields(L: PLua_State): integer; cdecl;
var
  fields: Tfields;
  index: integer;
begin
  Result := 0;
  fields := luaclass_get_class_object(L);
  if lua_gettop(L) = 2 then
  begin
    index := lua_toInteger(L, 1);
    fields.Fields[index] := lua_to_ce_user_data(L, 2);
  end;
end;

function fields_add(L: Plua_State): integer; cdecl;
begin
  tfields(luaclass_get_class_object(L)).Add(tfield(lua_to_ce_user_data(L, 1)));
  Result := 0;
end;

function fields_clear(L: Plua_State): integer; cdecl;
begin
  tfields(luaclass_get_class_object(L)).Clear;
  Result := 0;
end;

function fields_field_by_name(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, tfields(luaclass_get_class_object(L)).FieldByName(Lua_ToString(L, 1)));
  Result := 1;
end;

function fields_field_by_number(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, tfields(luaclass_get_class_object(L)).FieldByNumber(lua_tointeger(L, 1)));
  Result := 1;
end;

function fields_index_of(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, tfields(luaclass_get_class_object(L)).IndexOf(
    tfield(lua_to_ce_user_data(L, 1))));
  Result := 1;
end;

procedure fields_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  object_add_meta_data(L, metatable, userdata);

  luaclass_add_property_to_table(L, metatable, userdata, 'Count', fields_get_count, nil);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Fields',
    fields_get_fields, fields_set_fields);
  luaclass_set_default_array_property(L, metatable, userdata, fields_get_fields,
    fields_set_fields);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'add', fields_add);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'clear', fields_clear);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'fieldByName',
    fields_field_by_name);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'fieldByNumber',
    fields_field_by_number);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'indexOf', fields_index_of);
end;

procedure params_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  collection_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'addParam', params_add_param);
  luaclass_add_array_property_to_table(L, metatable, userdata, 'Items',
    params_get_item, params_set_item);
  luaclass_set_default_array_property(L, metatable, userdata, params_get_item, params_set_item);
end;

procedure param_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  collection_item_add_meta_data(L, metatable, userdata);

  luaclass_add_property_to_table(L, metatable, userdata, 'AsBoolean',
    param_get_as_boolean, param_set_as_boolean);
  luaclass_add_property_to_table(L, metatable, userdata, 'AsByteTable',
    param_get_as_byte_table, param_set_as_byte_table);
  luaclass_add_property_to_table(L, metatable, userdata, 'AsInteger',
    param_get_as_integer, param_set_as_integer);
  luaclass_add_property_to_table(L, metatable, userdata, 'AsNumber',
    param_get_as_number, param_set_as_number);
  luaclass_add_property_to_table(L, metatable, userdata, 'AsString',
    param_get_as_string, param_set_as_string);
  luaclass_add_property_to_table(L, metatable, userdata, 'Text', param_get_text, param_set_text);
  luaclass_add_property_to_table(L, metatable, userdata, 'IsNull', param_is_null, nil);
end;

procedure dbtransaction_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  component_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'closeDataSets',
    dbtransaction_close_data_sets);
  luaclass_add_property_to_table(L, metatable, userdata, 'DataBase',
    dbtransaction_get_data_base, dbtransaction_set_data_base);
end;

procedure sqltransaction_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  dbtransaction_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'commit', sqltransaction_commit);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'commitRetaining',
    sqltransaction_commit_retaining);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'rollback',
    sqltransaction_rollback);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'rollbackRetaining',
    sqltransaction_rollback_retaining);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'startTransaction',
    sqltransaction_start_transaction);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endTransaction',
    sqltransaction_end_transaction);

  luaclass_add_property_to_table(L, metatable, userdata, 'SQLConnection',
    dbtransaction_get_data_base, dbtransaction_set_data_base);
end;

procedure customconnection_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  component_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'open', customconnection_open);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'close', customconnection_close);
end;

procedure database_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  customconnection_add_meta_data(L, metatable, userdata);
  luaclass_add_property_to_table(L, metatable, userdata, 'TransactionCount',
    database_get_transaction_count, nil);
end;

procedure sqlconnection_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  database_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'startTransaction',
    sqlconnection_start_transaction);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'endTransaction',
    sqlconnection_end_transaction);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'executeDirect',
    sqlconnection_execute_direct);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getTableNames',
    sqlconnection_get_table_names);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getFieldNames',
    sqlconnection_get_field_names);

end;

procedure odbcconnection_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  sqlconnection_add_meta_data(L, metatable, userdata);
end;

procedure sqlite3connection_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  sqlconnection_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'createDB',
    sqlite3connection_create_db);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'dropDB',
    sqlite3connection_drop_db);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getInsertID',
    sqlite3connection_get_insert_id);

end;

procedure initialize_lua_sql;
begin
  lua_register(lua_vm, 'createSQLite3Connection', create_sq_lite3_connection);
  lua_register(lua_vm, 'createODBCConnection', create_odbc_connection);
  lua_register(lua_vm, 'createSQLTransaction', create_sql_transaction);

  lua_register(lua_vm, 'createSQLQuery', createSQLQuery);

  lua_register(lua_vm, 'setSQLiteLibraryName', set_sq_lite_library_name);

end;

initialization
  {$ifdef cpu64}
    SQLiteLibraryName:='.\win64\sqlite3.dll';
  {$else}
  SQLiteLibraryName := '.\win32\sqlite3.dll';
  {$endif}
  luaclass_register(TODBCConnection, odbcconnection_add_meta_data);
  luaclass_register(TSQLite3Connection, sqlite3connection_add_meta_data);
  luaclass_register(TSQLConnection, sqlconnection_add_meta_data);
  luaclass_register(TDatabase, database_add_meta_data);
  luaclass_register(TCustomConnection, customconnection_add_meta_data);
  luaclass_register(TSQLTransaction, sqltransaction_add_meta_data);
  luaclass_register(TDBTransaction, dbtransaction_add_meta_data);

  luaclass_register(TSQLQuery, sqlquery_add_meta_data);
  luaclass_register(TCustomSQLQuery, customsqlquery_add_meta_data);
  luaclass_register(TCustomBufDataset, custombufdataset_add_meta_data);
  luaclass_register(TDBDataSet, dbdataset_add_meta_data);
  luaclass_register(TDataset, dataset_add_meta_data);

  luaclass_register(TParam, param_add_meta_data);
  luaclass_register(TParams, params_add_meta_data);

  luaclass_register(TField, field_add_meta_data);
  luaclass_register(TFields, fields_add_meta_data);

  registerclass(TSQLConnection);
  registerclass(TSQLite3Connection);
  registerclass(TODBCConnection);
  registerclass(TSQLTransaction);
  registerclass(TSQLQuery);
end.
