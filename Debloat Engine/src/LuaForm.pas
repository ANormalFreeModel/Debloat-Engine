unit LuaForm;

{$mode delphi}

interface

uses
  Classes, lua, betterControls;

procedure initialize_lua_form;

procedure custom_form_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);

implementation

uses
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  {$ifdef darwin}
  mactypes,
  {$endif}
  SysUtils, Controls, Menus, lualib, lauxlib, LuaHandler,
  LuaCaller, pluginexports, Forms, Dialogs, ceguicomponents, XMLWrite, XMLRead,
  Graphics, DOM, cefuncproc, newkernelhandler, typinfo, LCLIntf, LCLProc,
  LuaClass, LuaCustomControl;

resourcestring
  rs_the_given_form_is_not_compatible = 'The given form is not compatible. Formclass=';

function createForm(L: Plua_State): integer; cdecl;
var
  f: tcustomform;
  parameters: integer;
  Visible: boolean;
begin
  Result := 1;
  parameters := lua_gettop(L);

  if parameters = 1 then
    Visible := lua_toboolean(L, -1)
  else
    Visible := True;

  lua_pop(L, lua_gettop(L));

  f := ce_create_form(Visible);
  f.PopupMode := pmAuto;
  luaclass_new_class(L, f);
  Result := 1;

end;

function customform_fix_dpi(L: PLua_State): integer; cdecl;
var
  c: TCustomForm;
begin
  c := luaclass_get_class_object(L);
  c.AutoAdjustLayout(lapAutoAdjustForDPI, c.DesignTimePPI, screen.PixelsPerInch,
    c.Width, scaley(c.Width, c.DesignTimePPI));
  Result := 0;
end;

function customform_get_on_close(L: PLua_State): integer; cdecl;
var
  c: TCustomForm;
begin
  c := luaclass_get_class_object(L);
  lua_caller_push_method_property(L, TMethod(c.OnClose), 'TCloseEvent');
  Result := 1;
end;

function customform_set_on_close(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  control: TCustomForm;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  control := luaclass_get_class_object(L);
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    cleanup_lua_call(tmethod(control.onClose));
    control.onClose := nil;

    if lua_isfunction(L, 1) then
    begin
      routine := Lua_ToString(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      control.OnClose := lc.close_event;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      control.OnClose := lc.close_event;
    end;

  end;
end;

function customform_center_screen(L: Plua_State): integer; cdecl;
var
  f: TCustomForm;
begin
  f := luaclass_get_class_object(L);
  f.Position := poScreenCenter;
  Result := 0;
end;

function customform_hide(L: Plua_State): integer; cdecl;
var
  f: TCustomForm;
begin
  f := luaclass_get_class_object(L);
  f.Hide;
  Result := 0;
end;

function customform_close(L: Plua_State): integer; cdecl;
var
  f: Tcustomform;
begin
  Result := 0;
  f := luaclass_get_class_object(L);
  f.Close;
end;

function customform_bring_to_front(L: Plua_State): integer; cdecl;
var
  f: Tcustomform;
begin
  Result := 0;
  f := luaclass_get_class_object(L);
  f.BringToFront;
end;

function customform_show_modal(L: Plua_State): integer; cdecl;
var
  f: tcustomform;
begin
  Result := 1;
  f := luaclass_get_class_object(L);
  lua_pushinteger(L, f.ShowModal);
end;

function customform_is_foreground_window(L: Plua_State): integer; cdecl;
var
  f: tcustomform;
begin
  Result := 1;
  f := luaclass_get_class_object(L);
  lua_pushboolean(L, GetForegroundWindow = f.Handle);
end;

function customform_get_menu(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  form: TCustomForm;
begin
  Result := 1;
  form := luaclass_get_class_object(L);
  luaclass_new_class(L, form.menu);
end;

function customform_set_menu(L: PLua_State): integer; cdecl;
var
  form: TCustomForm;
  menu: TMainmenu;
begin
  Result := 0;
  form := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    menu := lua_to_ce_user_data(L, -1);
    form.Menu := menu;
  end;
end;

function customform_get_borderstyle(L: PLua_State): integer; cdecl;
var
  form: TCustomForm;
begin
  form := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(form.Borderstyle));
  Result := 1;
end;

function customform_set_borderstyle(L: PLua_State): integer; cdecl;
var
  form: TCustomForm;
  Borderstyle: TBorderStyle;
begin
  Result := 0;
  form := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    Borderstyle := TBorderstyle(lua_tointeger(L, -1));
    form.Borderstyle := Borderstyle;
  end;
end;

function customform_show(L: Plua_State): integer; cdecl;
var
  f: TCustomForm;
begin
  Result := 0;
  f := luaclass_get_class_object(L);
  f.Show;
end;

function customform_print_to_raster_image(L: Plua_State): integer; cdecl;
var
  f: TCustomForm;
  ri: TRasterImage;
begin
  Result := 0;
  {$ifdef windows}
  f:=luaclass_get_class_object(L);

  if lua_gettop(L)>=1 then
  begin
    ri:=lua_to_ce_user_data(L, -1);

    ri.Width:=f.ClientWidth;
    ri.Height:=f.ClientHeight;

    printwindow(f.handle, ri.Canvas.Handle, PW_CLIENTONLY);
  end;
  {$endif}
end;

function customform_drag_now(L: Plua_State): integer; cdecl;
var
  f: TCustomForm;
begin
  Result := 0;
  {$ifdef windows}
  f:=luaclass_get_class_object(L);
  ReleaseCapture;
  SendMessageA(f.Handle,WM_SYSCOMMAND,$F012,0);
  {$endif}
end;

function customform_save_form_position(L: Plua_State): integer; cdecl;
var
  f: TCustomForm;
  values: array of integer;
  al: size_t;
  i: integer;
begin
  Result := 0;
  f := luaclass_get_class_object(L);

  if f.Name = '' then exit(0);

  if (lua_gettop(L) >= 1) and (lua_istable(L, 1)) then
  begin
    al := lua_objlen(L, 1);
    setlength(values, al);

    for i := 1 to al do
    begin
      lua_pushinteger(L, i);
      lua_gettable(L, 1);
      values[i - 1] := lua_tointeger(L, -1);
      lua_pop(L, 1);
    end;

    SaveFormPosition(f, values);
  end
  else
    SaveFormPosition(f);
end;

function customform_load_form_position(L: Plua_State): integer; cdecl;
var
  f: TCustomForm;
  values: array of integer;
  i: integer;
begin
  Result := 0;
  f := luaclass_get_class_object(L);
  if f.Name = '' then exit(0);

  setlength(values, 0);
  if load_form_position(f, values) then
  begin
    lua_pushboolean(L, True);
    if length(values) > 0 then
    begin
      lua_createtable(L, length(values), 0);
      for i := 1 to length(values) do
      begin
        lua_pushinteger(L, i);
        lua_pushinteger(L, values[i - 1]);
        lua_settable(L, -3);
      end;

      exit(2);
    end
    else
      exit(1);
  end
  else
  begin
    lua_pushboolean(L, False);
    exit(1);
  end;

end;

function create_form_from_file(L: Plua_State): integer; cdecl;
var
  filename: string;
  f: tce_form;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    filename := Lua_ToString(L, -1);
    lua_pop(L, lua_gettop(L));

    f := tce_form.Createnew(nil);
    f.LoadFromFile(filename);

    luaclass_new_class(L, f);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function create_form_from_stream(L: Plua_State): integer; cdecl;
var
  stream: tstream;
  f: tce_form;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    stream := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(L));

    f := tce_form.Createnew(nil);
    f.LoadFromStream(stream);

    luaclass_new_class(L, f);
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function ceform_save_to_stream(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f: tce_form;
  s: TStream;
begin
  Result := 0;
  f := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    s := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(L));

    if (f is tce_form) then
    begin
      try
        f.SaveToStream(s);

        lua_pushboolean(L, True);
        Result := 1;
      except
        on e: Exception do
        begin
          lua_pushnil(L);
          lua_pushstring(L, e.Message);
          exit(2);
        end;
      end;
    end
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, rs_the_given_form_is_not_compatible + f.ClassName);
      exit(2);
    end;
  end
  else
    lua_pop(L, lua_gettop(L));

end;

function ceform_save_to_file(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f: tce_form;
  filename: string;
begin
  Result := 0;
  f := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
  begin
    filename := Lua_ToString(L, -1);
    lua_pop(L, lua_gettop(L));

    if (f is tce_form) then
    begin
      try
        f.SaveToFile(filename);

        lua_pushboolean(L, True);
        Result := 1;
      except
        on e: Exception do
        begin
          lua_pushnil(L);
          lua_pushstring(L, e.Message);
          exit(2);
        end;
      end;
    end
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, rs_the_given_form_is_not_compatible + f.ClassName);
      exit(2);
    end;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function ceform_get_do_not_save_in_table(L: PLua_State): integer; cdecl;
var
  form: tce_form;
begin
  form := luaclass_get_class_object(L);
  lua_pushboolean(L, form.do_not_save_in_table);
  Result := 1;
end;

function ceform_set_do_not_save_in_table(L: PLua_State): integer; cdecl;
var
  form: tce_form;
begin
  Result := 0;
  form := luaclass_get_class_object(L);

  if lua_gettop(L) >= 1 then
    form.do_not_save_in_table := lua_toboolean(L, -1);
end;

function ceform_save_current_state_as_design(L: PLua_State): integer; cdecl;
var
  form: tce_form;
begin
  Result := 0;
  form := luaclass_get_class_object(L);
  form.save_current_stateas_design;
end;

function customform_get_form_state(L: PLua_State): integer; cdecl;
var
  form: TCustomForm;
  ti: PTypeInfo;
begin
  form := luaclass_get_class_object(L);

  ti := typeinfo(TFormState);
  lua_pushstring(L, SetToString(ti, integer(form.FormState), True));
  Result := 1;
end;

function customform_get_modal_result(L: PLua_State): integer; cdecl;
var
  form: TCustomForm;
begin
  form := luaclass_get_class_object(L);
  lua_pushinteger(L, integer(form.ModalResult));
  Result := 1;
end;

function customform_set_modal_result(L: PLua_State): integer; cdecl;
var
  form: TCustomForm;
  ModalResult: TModalResult;
begin
  Result := 0;
  form := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    ModalResult := TModalResult(lua_tointeger(L, 1));
    form.ModalResult := ModalResult;
  end;
end;

function customform_unregister_create_callback(L: PLua_State): integer; cdecl;
var
  lc: t_lua_caller;
  form: TCustomForm;
begin
  Result := 0;
  form := luaclass_get_class_object(L);

  if lua_gettop(L) = 1 then
  begin
    lc := lua_to_ce_user_data(L, -1);
    if lc <> nil then
      form.RemoveHandlerCreate(lc.notify_event);

    lc.Free;
  end;
end;

function customform_register_create_callback(L: PLua_State): integer; cdecl;
var
  lc: t_lua_caller;
  f: integer;
  routine: string;
  form: TCustomForm;
begin
  Result := 0;
  form := luaclass_get_class_object(L);

  if lua_gettop(L) = 1 then
  begin
    lc := nil;

    if lua_isfunction(L, -1) then
    begin
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      form.AddHandlerCreate(lc.notify_event);
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      form.AddHandlerCreate(lc.notify_event);
    end;

    luaclass_new_class(L, lc);
    Result := 1;
  end;
end;

function customform_unregister_first_show_callback(L: PLua_State): integer; cdecl;
var
  lc: t_lua_caller;
  form: TCustomForm;

  m: TMethod;
  nr: TNotifyEvent;
begin
  Result := 0;
  form := luaclass_get_class_object(L);

  if lua_gettop(L) = 1 then
  begin
    lc := lua_to_ce_user_data(L, -1);
    if lc <> nil then
    begin
      nr := lc.notify_event;
      m := Tmethod(nr);
      if TObject(m.Data) is t_lua_caller then
      begin
        form.RemoveHandlerFirstShow(nr);
        lc.Free;
      end;
    end;

  end;
end;

function customform_register_first_show_callback(L: PLua_State): integer; cdecl;
var
  lc: t_lua_caller;
  f: integer;
  routine: string;
  form: TCustomForm;
begin
  Result := 0;
  form := luaclass_get_class_object(L);

  if lua_gettop(L) = 1 then
  begin
    lc := nil;

    if lua_isfunction(L, -1) then
    begin
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      form.AddHandlerFirstShow(lc.notify_event);
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      form.AddHandlerFirstShow(lc.notify_event);
    end;

    luaclass_new_class(L, lc);
    Result := 1;
  end;
end;

function customform_unregister_close_callback(L: PLua_State): integer; cdecl;
var
  lc: t_lua_caller;
  form: TCustomForm;
begin
  Result := 0;
  form := luaclass_get_class_object(L);

  if lua_gettop(L) = 1 then
  begin
    lc := lua_to_ce_user_data(L, -1);
    if lc <> nil then
      form.RemoveHandlerClose(lc.close_event);

    lc.Free;
  end;
end;

function customform_register_close_callback(L: PLua_State): integer; cdecl;
var
  lc: t_lua_caller;
  f: integer;
  routine: string;
  form: TCustomForm;
begin
  Result := 0;
  form := luaclass_get_class_object(L);

  if lua_gettop(L) = 1 then
  begin
    lc := nil;

    if lua_isfunction(L, -1) then
    begin
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      form.AddHandlerClose(lc.close_event);
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      form.AddHandlerClose(lc.close_event);
    end;

    luaclass_new_class(L, lc);
    Result := 1;
  end;
end;

procedure custom_form_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  customcontrol_add_meta_data(L, metatable, userdata);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'centerScreen',
    customform_center_screen);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setOnClose',
    customform_set_on_close);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getOnClose',
    customform_get_on_close);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'show', customform_show);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'hide', customform_hide);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'close', customform_close);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'bringToFront',
    customform_bring_to_front);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'showModal', customform_show_modal);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'isForegroundWindow',
    customform_is_foreground_window);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getMenu', customform_get_menu);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setMenu', customform_set_menu);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getBorderStyle',
    customform_get_borderstyle);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setBorderStyle',
    customform_set_borderstyle);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'printToRasterImage',
    customform_print_to_raster_image);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'dragNow', customform_drag_now);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'registerCreateCallback',
    customform_register_create_callback);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'registerFirstShowCallback',
    customform_register_first_show_callback);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'registerCloseCallback',
    customform_register_close_callback);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'unregisterCreateCallback',
    customform_unregister_create_callback);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'unregisterFirstShowCallback',
    customform_unregister_first_show_callback);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'unregisterCloseCallback',
    customform_unregister_close_callback);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveFormPosition',
    customform_save_form_position);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'loadFormPosition',
    customform_load_form_position);

  luaclass_add_class_function_to_table(L, metatable, userdata, 'fixDPI', customform_fix_dpi);

  luaclass_add_property_to_table(L, metatable, userdata, 'OnClose',
    customform_get_on_close, customform_set_on_close);
  luaclass_add_property_to_table(L, metatable, userdata, 'Menu', customform_get_menu,
    customform_set_menu);
  luaclass_add_property_to_table(L, metatable, userdata, 'ModalResult',
    customform_get_modal_result, customform_set_modal_result);
  luaclass_add_property_to_table(L, metatable, userdata, 'FormState',
    customform_get_form_state, nil);
end;

procedure ceform_add_meta_data(L: PLua_state; metatable: integer; userdata: integer);
begin
  custom_form_add_meta_data(L, metatable, userdata);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToFile', ceform_save_to_file);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveToStream',
    ceform_save_to_stream);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'setDoNotSaveInTable',
    ceform_set_do_not_save_in_table);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'getDoNotSaveInTable',
    ceform_get_do_not_save_in_table);
  luaclass_add_class_function_to_table(L, metatable, userdata, 'saveCurrentStateAsDesign',
    ceform_save_current_state_as_design);

  luaclass_add_property_to_table(L, metatable, userdata, 'DoNotSaveInTable',
    ceform_get_do_not_save_in_table, ceform_set_do_not_save_in_table);

end;

procedure initialize_lua_form;
begin
  lua_register(lua_vm, 'createForm', createForm);
  lua_register(lua_vm, 'createFormFromFile', create_form_from_file);
  lua_register(lua_vm, 'createFormFromStream', create_form_from_stream);

  lua_register(lua_vm, 'form_centerScreen', customform_center_screen);
  lua_register(lua_vm, 'form_onClose', customform_set_on_close);
  lua_register(lua_vm, 'form_show', customform_show);
  lua_register(lua_vm, 'form_hide', customform_hide);
  lua_register(lua_vm, 'form_close', customform_close);
  lua_register(lua_vm, 'form_showModal', customform_show_modal);
  lua_register(lua_vm, 'form_isForegroundWindow', customform_is_foreground_window);
  lua_register(lua_vm, 'form_getMenu', customform_get_menu);
  lua_register(lua_vm, 'form_setMenu', customform_set_menu);
  lua_register(lua_vm, 'form_saveToFile', ceform_save_to_file);
  lua_register(lua_vm, 'form_setDoNotSaveInTable', ceform_set_do_not_save_in_table);
  lua_register(lua_vm, 'form_getDoNotSaveInTable', ceform_get_do_not_save_in_table);
  lua_register(lua_vm, 'form_printToRasterImage', customform_print_to_raster_image);
  lua_register(lua_vm, 'form_dragNow', customform_drag_now);
end;

initialization
  luaclass_register(TCustomForm, custom_form_add_meta_data);
  luaclass_register(tce_form, ceform_add_meta_data);

end.
