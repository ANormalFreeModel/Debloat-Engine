unit LuaHandler;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  mactypes, macport, LCLIntf, LCLType, macCreateRemoteThread, dynlibs,
{$endif}
  {$ifdef windows}
  jwawindows, windows, ShellApi,
{$endif}
  vmxfunctions, Classes, Dialogs, SysUtils, lua, lualib,
  lauxlib, syncobjs, syncobjs2, CEFuncProc, NewKernelHandler, Graphics,
  Controls, LuaCaller, Forms, ExtCtrls, StdCtrls, ComCtrls, ceguicomponents,
  genericHotkey, luafile, xmplayer_server, ExtraTrainerComponents, customtimer,
  Menus, XMLRead, XMLWrite, DOM, Clipbrd, typinfo, PEInfoFunctions,
  LCLProc, strutils, registry, md5, commonTypeDefs, LResources, Translations,
  variants, LazUTF8, zstream, MemoryQuery, LCLVersion
  {$ifdef darwin}
  ,macportdefines
{$endif},
  LazFileUtils,
  betterControls;

const
  MAXTABLERECURSIONLOOKUP = 2;

var
  _lua_vm: Plua_State;
  _lua_cs: Tcriticalsection;

threadvar
  thread_lua_vm: PLua_State;
  thread_lua_ref: integer;

function lua_strtofloat(s: string): double;
function lua_strtoint(s: string): integer;

procedure lua_register(L: Plua_State; const n: pchar; f: lua_CFunction);
function lua_pcall(L: Plua_State; nargs, nresults, errf: integer): integer; cdecl;
function lua_dostring(L: Plua_State; const str: pchar): integer;

function luaL_ref(L: Plua_State; t: integer): integer; cdecl;
procedure luaL_unref(L: Plua_State; t, ref: integer); cdecl;

procedure lua_register_object(Name: string; o: TObject);
function check_if_condition_is_met_context(threadid: dword; context: pointer;
  script: string): boolean;
procedure lua_do_script(s: string);
function LUA_functioncall(routinetocall: string; parameters: array of const): integer;
procedure LUA_memrec_callback(memrec: pointer; routine: string);
procedure lua_set_current_context_state(tid: dword; context: pointer; extraregs: boolean = False);
procedure lua_get_new_context_state(context: pointer; extraregs: boolean = False);

function lua_on_breakpoint(threadid: dword; context: PContext;
  function_already_pushed: boolean = False): boolean;
procedure lua_on_notify(functionid: integer; Sender: TObject);
function Lua_ToString(L: Plua_State; i: integer): string;
function lua_to_ce_user_data(L: PLua_state; i: integer): pointer;
function lua_tovariant(L: PLua_state; i: integer): variant;
procedure lua_pushvariant(L: PLua_state; v: variant);
procedure lua_pushrect(L: PLua_state; r: TRect);
procedure lua_pushpoint(L: PLua_state; r: TPoint);
function lua_to_rect(L: PLua_State; index: integer): TRect;
function lua_to_point(L: PLua_State; index: integer): TPoint;
function lua_toaddress(L: PLua_state; i: integer; self: boolean = False): ptruint;
procedure lua_pushcontext(L: PLua_state; context: PContext);
procedure initialize_lua_scripts(noautorun: boolean = False);
procedure initialize_lua;
procedure init_limited_luastate(L: Plua_State);

function lua_value_to_description(L: PLua_state; i: integer;
  recursivetablecount: integer = 0): string;

function get_lua_state: PLUA_State; inline;
function lua_vm: PLUA_State; inline;

function lua_oldprintoutput: TStrings;
procedure lua_set_print_output(output: TStrings);

function lua_synchronize(L: Plua_State): integer; cdecl;

resourcestring
  rs_plugin_address = 'Plugin Address';
  rs_this_type_is_not_supported_here = 'This type is not supported here';
  rs_incorrect_number_of_parameters = 'Incorrect number of parameters';

implementation

uses autoassembler, MainUnit, MainUnit2, LuaClass, frmluaengineunit, plugin, pluginexports,
  formsettingsunit, MemoryRecordUnit, debuggertypedefinitions, symbolhandler,
  symbolhandlerstructs, types,
  frmautoinjectunit, simpleaobscanner, addresslist, memscan, foundlisthelper,
  cesupport, DBK32functions, sharedMemory, disassemblerComments, disassembler,
  LuaCanvas, LuaPen, LuaFont, LuaBrush, LuaPicture, LuaMenu, LuaDebug, LuaThread,
  LuaGraphic, LuaProgressBar, LuaOldD3DHook, LuaWinControl, LuaMemoryRecord,
  LuaForm, MemoryBrowserFormUnit, disassemblerviewunit, hexviewunit,
  CustomTypeHandler, LuaStructure, LuaRegion, LuaXMPlayer, LuaMemscan, LuaFoundlist,
  LuaRadioGroup, LuaRasterImage, LuaDebloatComponent, LuaAddresslist, byteinterpreter,
  OpenSave, CEDebugger, DebugHelper, StructuresFrm2, Assemblerunit, LuaObject,
  LuaComponent, LuaControl, LuaStrings, LuaStringlist, LuaCustomControl,
  LuaGraphicControl, LuaPanel, LuaImage, LuaButton, LuaCheckbox, LuaGroupbox,
  LuaListbox, LuaCombobox, LuaTrackbar, LuaListcolumn, LuaEdit, LuaMemo, LuaCollection,
  LuaListColumns, LuaListItem, LuaListItems, LuaTimer, LuaListview, LuaGenericHotkey,
  LuaTableFile, LuaMemoryRecordHotkey, LuaMemoryView, LuaD3DHook, LuaDisassembler,
  LuaDissectCode, LuaByteTable, LuaBinary, lua_server, HotkeyHandler, LuaPipeClient,
  LuaPipeServer, LuaTreeview, LuaTreeNodes, LuaTreeNode, LuaCalendar, LuaSymbolListHandler,
  LuaCommonDialog, LuaFindDialog, LuaSettings, LuaPageControl, LuaStructureFrm,
  LuaInternet, SymbolListHandler, ProcessHandlerUnit, processlist,
  DebuggerInterface, anormalusermodedebuggerinterface,
  DebuggerInterfaceAPIWrapper, Globals, Math, speedhack2, CETranslator, binutils,
  xinput, winsapi, frmExeTrainerGeneratorUnit, CustomBase85, FileUtil, networkConfig,
  LuaCustomType, Filehandler, LuaSQL, frmSelectionlistunit, cpuidUnit, LuaRemoteThread,
  LuaManualModuleLoader, pointervaluelist, frmEditHistoryUnit, LuaCheckListBox,
  LuaDiagram, frmUltimap2Unit, frmcodefilterunit, BreakpointTypeDef, LuaSyntax,
  LazLogger, LuaSynedit, LuaRIPRelativeScanner, LuaCustomImageList, ColorBox,
  rttihelper, LuaDotNetPipe, LuaRemoteExecutor, windows7taskbar, debugeventhandler,
  tcclib, dotnethost, CSharpCompiler, LuaCECustomButton, feces, process,
  networkInterface, networkInterfaceApi, LuaVirtualStringTree, userbytedisassembler,
  parsers, LuaNetworkInterface, symbolsync, GDBServerDebuggerInterface, contexthandler;

  {$warn 5044 off}

resourcestring
  rs_lua_do_script_was_not_called_rom_the_main_thread =
    'LUA_DoScript was not called ' + 'from the main thread';
  rs_undefined_lua_error = 'Undefined lua error';
  rs_debloatengine_is_being_a_fag = 'Debloatengine is being a fag';

  rs_invalid_float = 'Invalid floating point string:%s';
  rs_invalid_int = 'Invalid integer:%s';
  rsError = 'Error:';
  rs_conditional_breakpoint_error = 'Conditional breakpoint error';
  rs_non_mainthread_lua_error = 'Lua error in a secondary thread';
  rs_main_lua_error = 'main.lua error:';
  rs_main_lua_error2 = 'main.lua error';
  rs_error2 = ' error:';
  rs_error3 = ' error';
  rs_lua_panic = 'LUA panic!';
  rs_debugset_breakpoint_needs_at_least_an_address =
    'debug_setBreakpoint needs at least an address';
  rs_create_mem_scan_needs_a_progressbar_or_nil = 'createMemScan needs a progressbar or nil. ';
  rs_is_not_a_progressbar = ' is not a progressbar';
  rs_deallocate_shared_memory_is_not_implemented =
    'deallocateSharedMemory is not implemented (It''s not even in the list of available functions)';
  rs_get_process_list_the_provided_list_object_is_not_valid =
    'getProcessList: the provided List object is not valid';
  rs_get_threadlist_the_provided_list_object_is_not_valid =
    'getThreadlist: the provided List object is not valid';
  rs_play_sound_the_parameter_must_be_a_table_file_or_a_memory_stream =
    'playSound: The parameter must be a table file or a memory stream. Nothing else';
  rs_number_required = 'Number required';
  rs_script_corrupted_var =
    '%s has corrupted the global %s variable. Many scripts will fail to load now';

var
  printoutput: TStrings;

  waitforsymbols: boolean = True;

  autorunpath: string;

function lua_oldprintoutput: TStrings;
begin
  Result := printoutput;
end;

procedure lua_set_print_output(output: TStrings);
begin
  printoutput := output;
end;

function get_lua_state: PLUA_State; inline;
begin
  if thread_lua_vm = nil then
  begin
    if (_lua_cs <> nil) and (_lua_vm <> nil) then
    begin
      _lua_cs.Enter;
      try
        if _lua_vm <> nil then
        begin
          thread_lua_vm := lua_newthread(_lua_vm);
          thread_lua_ref := luaL_ref(_lua_vm, LUA_REGISTRYINDEX);
        end;
      finally
        _lua_cs.leave;
      end;
    end;
  end;

  Result := thread_lua_vm;
end;

function lua_vm: PLUA_State; inline;
begin
  Result := get_lua_state;
end;

procedure lua_register(L: Plua_State; const n: pchar; f: lua_CFunction);
var
  s: string;
begin
  if luasyntax_string_hash_list <> nil then
    luasyntax_string_hash_list.Add(n);

  lua.lua_register(L, n, f);
  s := n;
  s[1] := chr(Ord(s[1]) xor $20);

  lua.lua_register(L, PChar(s), f);

  if luasyntax_string_hash_list <> nil then
    luasyntax_string_hash_list.Add(s);
end;

var
  luarefcs: TCriticalSection;

function luaL_ref(L: Plua_State; t: integer): integer; cdecl;
begin
  luarefcs.Enter;
  Result := lauxlib.luaL_ref(l, t);
  luarefcs.leave;
end;

procedure luaL_unref(L: Plua_State; t, ref: integer); cdecl;
begin
  luarefcs.enter;
  lauxlib.luaL_unref(l, t, ref);
  luarefcs.leave;
end;

threadvar
  inside_error_handler: boolean;

function lua_defaulterrorhandler(L: Plua_State): integer; cdecl;
var
  e: string;
  traceresult: string;
begin
  Result := 0;
  inside_error_handler := True;

  try
    lua_getglobal(L, 'onLuaError');
    if lua_isfunction(L, -1) then
    begin
      lua_pushvalue(L, 1);
      lua_pcall(L, 1, 1, 0);
      exit(1);
    end;

    lua_pop(L, 1);

    lua_getglobal(L, 'debug');
    if not lua_istable(L, -1) then
    begin
      lua_pop(L, 1);
      exit(1);
    end;

    lua_pushstring(L, 'traceback');
    lua_gettable(L, -2);

    if not lua_isfunction(L, -1) then
    begin
      lua_pop(L, 2);
      exit(1);
    end;

    e := lua_value_to_description(L, 1);

    lua_pushstring(L, e);
    lua_pushinteger(L, 2);
    lua_pcall(L, 2, 1, 0);
    traceresult := Lua_ToString(L, -1);

    lua_pop(L, 1);
    lua_pushstring(L, traceresult);
    Result := 1;
  finally
    inside_error_handler := False;
  end;
end;

function lua_pcall(L: Plua_State; nargs, nresults, errf: integer): integer; cdecl;
var
  error: string;
  usesluaengineform: boolean;
  addedexceptionhandler: boolean;
begin
  try
    if not lua_isfunction(L, (-nargs) - 1) then
    begin
      lua_pop(L, nargs + 1);

      outputdebugstring(PChar('lua_pcall with invalid parameter'));
      exit(LUA_ERRRUN);
    end;

    if (errf = 0) and (not inside_error_handler) then
    begin
      errf := lua_gettop(L) - nargs;
      lua_pushcfunction(L, @lua_defaulterrorhandler);
      lua_insert(L, errf);

      addedexceptionhandler := True;
    end
    else
      addedexceptionhandler := False;

    Result := lua.lua_pcall(L, nargs, nresults, errf);

    if addedexceptionhandler then
    begin
      lua_remove(L, errf);
      errf := 0;
    end;

  except
    on e: Exception do
    begin
      lua_pop(L, lua_gettop(L));
      Result := LUA_ERRRUN;
      if addedexceptionhandler then
        errf := 0;

      lua_pushstring(l, e.Message);

      if (GetCurrentThreadId = MainThreadID) and mainform.mi_enable_lcl_debug.Checked then
      begin
        DebugLn('Lua Exception: ' + e.Message);
        lazlogger.DumpExceptionBackTrace;
      end;
    end;
  end;

  if (Result = LUA_ERRRUN) and (errf = 0) then
  begin
    if GetCurrentThreadId = MainThreadID then
    begin
      error := Lua_ToString(l, -1);
      if (error <> '') then
      begin
        usesluaengineform := False;
        if printoutput = nil then
        begin
          if frm_lua_engine = nil then
            frm_lua_engine := tfrm_lua_engine.Create(application);

          printoutput := frm_lua_engine.m_output.Lines;
          usesluaengineform := True;
        end;

        if printoutput = nil then
        begin
          OutputDebugString('printoutput=nil');
          exit;
        end;

        printoutput.AddText(rsError + error);

        if (frm_lua_engine <> nil) and usesluaengineform and
          (frm_lua_engine.cb_show_on_print.Checked) then
          frm_lua_engine.Show;

        if usesluaengineform then
          printoutput := nil;

        lua_pop(L, lua_gettop(L));
      end;
    end
    else
    begin
    end;
  end;
end;

function lua_dostring(L: Plua_State; const str: pchar): integer;
begin
  Result := luaL_loadstring(L, str);

  if Result = 0 then
    Result := lua_pcall(L, 0, LUA_MULTRET, 0);
end;

function lua_isstring(L: PLua_state; i: integer): boolean;
begin
  Result := lua_type(L, i) = LUA_TSTRING;
end;

function Lua_ToString(L: Plua_State; i: integer): string;
var
  r: pchar;
begin
  if lua_islightuserdata(L, i) then
    Result := inttohex(ptruint(lua_touserdata(L, i)), 1)
  else
  begin
    r := lua.lua_tostring(l, i);
    if r <> nil then
      Result := r
    else
      Result := '';
  end;

end;

function lua_to_rect(L: PLua_State; index: integer): TRect;
var
  i: integer;
begin
  ZeroMemory(@Result, sizeof(trect));

  i := lua_absindex(L, index);

  if lua_istable(L, i) then
  begin
    lua_pushstring(L, 'Left');
    lua_gettable(L, i);
    Result.Left := lua_tointeger(L, -1);
    lua_pop(L, 1);

    lua_pushstring(L, 'Top');
    lua_gettable(L, i);
    Result.Top := lua_tointeger(L, -1);
    lua_pop(L, 1);

    lua_pushstring(L, 'Right');
    lua_gettable(L, i);
    Result.Right := lua_tointeger(L, -1);
    lua_pop(L, 1);

    lua_pushstring(L, 'Bottom');
    lua_gettable(L, i);
    Result.Bottom := lua_tointeger(L, -1);
    lua_pop(L, 1);
  end;

end;

procedure lua_pushrect(L: PLua_state; r: TRect);
begin
  lua_createtable(L, 0, 4);
  lua_pushstring(L, 'Left');
  lua_pushinteger(L, r.left);
  lua_settable(L, -3);

  lua_pushstring(L, 'Top');
  lua_pushinteger(L, r.top);
  lua_settable(L, -3);

  lua_pushstring(L, 'Right');
  lua_pushinteger(L, r.right);
  lua_settable(L, -3);

  lua_pushstring(L, 'Bottom');
  lua_pushinteger(L, r.bottom);
  lua_settable(L, -3);
end;

function lua_to_point(L: PLua_State; index: integer): TPoint;
var
  i: integer;
begin
  Result.x := 0;
  Result.y := 0;

  i := lua_absindex(L, index);
  if lua_istable(L, i) then
  begin
    lua_pushstring(L, 'x');
    lua_gettable(L, i);

    if lua_isnil(L, -1) then
    begin
      lua_pop(L, 1);
      lua_pushinteger(L, 1);
      lua_gettable(L, i);
    end;

    Result.x := lua_tointeger(L, -1);
    lua_pop(L, 1);

    lua_pushstring(L, 'y');
    lua_gettable(L, i);
    if lua_isnil(L, -1) then
    begin
      lua_pop(L, 1);
      lua_pushinteger(L, 1);
      lua_gettable(L, i);
    end;

    Result.y := lua_tointeger(L, -1);
    lua_pop(L, 1);
  end;
end;

procedure lua_pushpoint(L: PLua_state; r: TPoint);
begin
  lua_createtable(L, 0, 2);
  lua_pushstring(L, 'x');
  lua_pushinteger(L, r.x);
  lua_settable(L, -3);

  lua_pushstring(L, 'y');
  lua_pushinteger(L, r.y);
  lua_settable(L, -3);
end;

procedure lua_pushvariant(L: PLua_state; v: variant);
begin
  case (tvardata(v).vtype and vartypemask) of
    varempty: lua_pushnil(L);
    varnull: lua_pushnil(L);
    varsmallint, varinteger, vardecimal, varshortint, varbyte, varword,
    varlongword, varint64, varqword: lua_pushinteger(L, v);
    varsingle, vardouble: lua_pushnumber(L, v);
    varboolean: lua_pushboolean(L, v);
    varstring, varustring: lua_pushstring(L, v);
    else
      lua_pushstring(L, v);
  end;
end;

function lua_tovariant(L: PLua_state; i: integer): variant;
begin
  case lua_type(L, i) of
    LUA_TNONE: Result := nil;
    LUA_TNIL: Result := nil;
    LUA_TBOOLEAN: Result := lua_toboolean(L, i);
    LUA_TNUMBER: Result := lua_tonumber(L, i);
    LUA_TSTRING: Result := Lua_ToString(L, i);
    else
      raise Exception.Create(rs_this_type_is_not_supported_here);

  end;
end;

function lua_to_ce_user_data(L: PLua_state; i: integer): pointer;
begin
  Result := lua_touserdata(L, i);

  if (Result <> nil) and (lua_isheavyuserdata(L, i)) then
    Result := ppointer(Result)^;
end;

function lua_toaddress(L: PLua_state; i: integer; self: boolean = False): ptruint; inline;
begin
  if lua_type(L, i) = LUA_TSTRING then
  begin
    if self then
      Result := selfsymhandler.get_address_from_name_l(lua_tostring(L, i), waitforsymbols)
    else
      Result := symhandler.get_address_from_name_l(lua_tostring(L, i), waitforsymbols);
  end
  else
    Result := lua_tointeger(L, i);
end;

function lua_value_to_description(L: PLua_state; i: integer;
  recursivetablecount: integer = 0): string;
var
  index, Count: integer;
  fieldname: string;
  valuedesc: string;
  o: TObject;

  tablepad: string;

  stackstart: integer;
begin
  Result := '';

  if not lua_isnil(L, i) then
  begin
    if lua_isheavyuserdata(L, i) then
    begin
      stackstart := lua_gettop(L);

      o := lua_to_ce_user_data(L, i);

      try
        if o is TObject then
        begin
          Result := 'Object of type ' + o.ClassName;
          if o is TControl then
            Result := Result + ' (Name=' + tcontrol(o).Name + ')';
        end;
      except
      end;

      index := lua_gettop(l);
      lua_settop(l, stackstart);
    end
    else
    if lua_isuserdata(L, i) then
      Result := 'Pointer: ' + inttohex(ptruint(lua_topointer(L, i)), 8)
    else
    if lua_iscfunction(L, i) then
      Result := 'native function'
    else
    if lua_isfunction(L, i) then
      Result := 'function'
    else
    if lua_istable(L, i) then
    begin
      Result := 'table';

      if recursivetablecount < MAXTABLERECURSIONLOOKUP then
      begin
        tablepad := DupeString('   ', recursivetablecount);

        stackstart := lua_gettop(l);

        Result := Result + #13#10 + tablepad + '[' + #13#10;
        ;
        Count := 10;
        lua_pushvalue(L, i);
        index := lua_gettop(L);
        lua_pushnil(L);
        while lua_next(L, index) <> 0 do
        begin
          Count := Count - 1;
          if Count < 0 then
          begin
            Result := Result + tablepad + '...' + #13#10;
            ;
            break;
          end;

          if lua_type(L, -2) = LUA_TSTRING then
            fieldname := Lua_ToString(L, -2)
          else if lua_type(L, -2) = LUA_TLIGHTUSERDATA then
            fieldname := 'pointert: ' + inttohex(lua_tointeger(L, -2), 8)
          else
            fieldname := IntToStr(lua_tointeger(L, -2));

          valuedesc := lua_value_to_description(L, -1, recursivetablecount + 1);

          Result := Result + tablepad + '   ' + fieldname + ' = ' + valuedesc + #13#10;

          lua_pop(L, 1);
        end;

        lua_settop(l, stackstart);

        Result := Result + tablepad + ']';
      end;
    end
    else
    if lua_isboolean(L, i) then
      Result := BoolToStr(lua_toboolean(L, i), 'true', 'false')
    else
      Result := Lua_ToString(L, i);
  end
  else
    Result := 'nil';
end;

procedure load_lua_scripts_from_path(path: string; var mainformwasset: boolean;
  var addresslistwasset: boolean);
var
  DirInfo: TSearchRec;
  i, r: integer;
  pc: pchar;
begin
  ZeroMemory(@DirInfo, sizeof(TSearchRec));
  r := FindFirst(path + '*.lua', FaAnyfile, DirInfo);

  while (r = 0) do
  begin
    if (DirInfo.Attr and FaVolumeId <> FaVolumeID) then
    begin
      if ((DirInfo.Attr and FaDirectory) <> FaDirectory) then
      begin
        i := lua_dofile(lua_vm, PChar(UTF8ToWinCP(autorunpath + DirInfo.Name)));
        if i <> 0 then
        begin
          i := lua_gettop(lua_vm);
          if i > 0 then
          begin
            pc := lua_tolstring(lua_vm, -1, nil);
            if pc <> nil then
              ShowMessage(DirInfo.Name + rs_error2 + pc)
            else
              ShowMessage(DirInfo.Name + rs_error3);
          end
          else
            ShowMessage(DirInfo.Name + rs_error3);
        end;

        lua_pop(lua_vm, lua_gettop(lua_vm));

        if mainformwasset then
        begin
          lua_getglobal(lua_vm, 'MainForm');
          if lua_isnil(lua_vm, -1) then
          begin
            MessageDlg(format(rs_script_corrupted_var, [autorunpath + DirInfo.Name, 'MainForm']),
              mtError, [mbOK], 0);
            mainformwasset := False;
          end;
          lua_pop(lua_vm, 1);
        end;

        if addresslistwasset then
        begin
          lua_getglobal(lua_vm, 'AddressList');
          if lua_isnil(lua_vm, -1) then
          begin
            MessageDlg(format(rs_script_corrupted_var, [autorunpath + DirInfo.Name, 'AddressList']),
              mtError, [mbOK], 0);
            addresslistwasset := False;
          end;
          lua_pop(lua_vm, 1);
        end;

      end;
    end;
    r := FindNext(DirInfo);
  end;
  FindClose(DirInfo);
end;

procedure initialize_lua_scripts(noautorun: boolean = False);
var
  f: string;
  i, r: integer;

  pc: pchar;
  mainformwasset: boolean = True;
  addresslistwasset: boolean = False;
begin
  lua_getglobal(lua_vm, 'MainForm');
  if lua_isnil(lua_vm, -1) then
  begin
    MessageDlg('MainForm is undefined. Invalid CE Build', mtError, [mbOK], 0);
    mainformwasset := False;
  end;
  lua_pop(lua_vm, 1);

  lua_getglobal(lua_vm, 'AddressList');
  if lua_isnil(lua_vm, -1) then
  begin
    MessageDlg('AddressList is undefined. Invalid CE Build', mtError, [mbOK], 0);
    addresslistwasset := False;
  end;
  lua_pop(lua_vm, 1);

  f := 'main.lua';
  {$ifdef darwin}
  f:=extractfiledir(extractfiledir(Application.ExeName))+'/Lua/main.lua';
{$endif}
  if not FileExists(f) then
  begin
    f := debloat_engine_dir + 'main.lua';
    if not FileExists(f) then
    begin
      f := 'defines.lua';
      if not FileExists(f) then
      begin
        f := debloat_engine_dir + 'defines.lua';
        if not FileExists(f) then
          exit;
      end;
    end;
  end;

  try
    if lua_dofile(lua_vm, PChar(f)) <> 0 then
    begin
      i := lua_gettop(lua_vm);
      if i > 0 then
      begin
        pc := lua_tolstring(lua_vm, -1, nil);
        if pc <> nil then
          ShowMessage(rs_main_lua_error + pc)
        else
          ShowMessage(rs_main_lua_error2);
      end
      else
        ShowMessage(rs_main_lua_error2);

    end;

  finally
    lua_pop(lua_vm, lua_gettop(lua_vm));
  end;

  if not noautorun then
  begin
    load_lua_scripts_from_path(autorunpath, mainformwasset, addresslistwasset);
    load_lua_scripts_from_path(autorunpath + 'custom' + PathDelim, mainformwasset, addresslistwasset);
  end;

  if translationfilepath <> '' then
  begin
    if FileExists(translationfilepath + 'init.lua') then
    begin
      lua_dofile(lua_vm, PChar(translationfilepath + 'init.lua'));
      lua_pop(lua_vm, lua_gettop(lua_vm));

      if mainformwasset then
      begin
        lua_getglobal(lua_vm, 'MainForm');
        if lua_isnil(lua_vm, -1) then
        begin
          MessageDlg(format(rs_script_corrupted_var, [translationfilepath + 'init.lua', 'MainForm']),
            mtError, [mbOK], 0);
          mainformwasset := False;
        end;
        lua_pop(lua_vm, 1);
      end;

      if addresslistwasset then
      begin
        lua_getglobal(lua_vm, 'AddressList');
        if lua_isnil(lua_vm, -1) then
        begin
          MessageDlg(format(rs_script_corrupted_var,
            [translationfilepath + 'init.lua', 'AddressList']), mtError, [mbOK], 0);
          addresslistwasset := False;
        end;
        lua_pop(lua_vm, 1);
      end;
    end;
  end;

  lua_settop(lua_vm, 0);
end;

function lua_strtofloat(s: string): double;
var
  stackpos: integer;
  s2: integer;
begin

  try
    stackpos := lua_gettop(lua_vm);
    if lua_dostring(lua_vm, PChar('return ' + s)) = 0 then
    begin
      s2 := lua_gettop(lua_vm);
      if (s2 - stackpos) > 0 then
        Result := lua_tonumber(lua_vm, stackpos - s2)
      else
        raise Exception.Create(Format(rs_invalid_float, [s]));
    end
    else
      raise Exception.Create(Format(rs_invalid_float, [s]));

  finally
    lua_settop(lua_vm, stackpos);
  end;
end;

function lua_strtoint(s: string): integer;
var
  stackpos: integer;
  s2: integer;
begin
  try
    stackpos := lua_gettop(lua_vm);
    if lua_dostring(lua_vm, PChar('return ' + s)) = 0 then
    begin
      s2 := lua_gettop(lua_vm);
      if (s2 - stackpos) > 0 then
      begin
        if not lua_isnil(lua_vm, -1) then
          Result := lua_tointeger(lua_vm, stackpos - s2)
        else
          raise Exception.Create(rs_invalid_int);
      end
      else
        raise Exception.Create(Format(rs_invalid_int, [s]));
    end
    else
      raise Exception.Create(Format(rs_invalid_int, [s]));

  finally
    lua_settop(lua_vm, stackpos);
  end;

end;

procedure lua_register_object(Name: string; o: TObject);
var
  s: integer;
begin
  s := lua_gettop(lua_vm);
  luaclass_new_class(lua_vm, o);
  lua_setglobal(lua_vm, PChar(Name));

  lua_settop(lua_vm, s);
end;

function lua_on_breakpoint(threadid: dword; context: PContext;
  function_already_pushed: boolean = False): boolean;
var
  p: integer;
begin
  Result := False;
  if context = nil then exit;

  try
    try
      lua_set_current_context_state(threadid, context);

      if not function_already_pushed then
      begin
        lua_pop(lua_vm, lua_gettop(lua_vm));

        lua_getglobal(lua_vm, PChar('debugger_onBreakpoint'));
        p := lua_gettop(lua_vm);
        if p = 0 then exit;
      end;

      if lua_isfunction(lua_vm, -1) then
      begin
        if lua_pcall(lua_vm, 0, 1, 0) = 0 then
        begin
          p := lua_gettop(lua_vm);

          if (p = 1) then
            Result := lua_tointeger(lua_vm, -1) <> 0;

          lua_pop(lua_vm, lua_gettop(lua_vm));

          lua_get_new_context_state(context);
        end;
      end;
    except
    end;
  finally
    lua_pop(lua_vm, lua_gettop(lua_vm));
  end;
end;

procedure lua_pushcontext(L: PLua_state; context: PContext);
var
  t: integer;
  i: integer;
begin
  lua_newtable(L);
  t := lua_gettop(L);

  lua_pushstring(L, 'ContextFlags');
  lua_pushinteger(L, context^.ContextFlags);
  lua_settable(L, t);

  lua_pushstring(L, 'CS');
  lua_pushinteger(L, context^.SegCs);
  lua_settable(L, t);

  lua_pushstring(L, 'DS');
  lua_pushinteger(L, context^.SegDs);
  lua_settable(L, t);

  lua_pushstring(L, 'ES');
  lua_pushinteger(L, context^.SegEs);
  lua_settable(L, t);

  lua_pushstring(L, 'FS');
  lua_pushinteger(L, context^.SegFs);
  lua_settable(L, t);

  lua_pushstring(L, 'GS');
  lua_pushinteger(L, context^.SegGs);
  lua_settable(L, t);

  lua_pushstring(L, 'SS');
  lua_pushinteger(L, context^.SegSs);
  lua_settable(L, t);

  lua_pushstring(L, 'EFlags');
  lua_pushinteger(L, context^.EFlags);
  lua_settable(L, t);

  {$ifdef cpu64}
  lua_pushstring(L, 'RAX');
  lua_pushinteger(L,context^.Rax);
  lua_settable(L,t);

  lua_pushstring(L, 'RBX');
  lua_pushinteger(L,context^.Rbx);
  lua_settable(L,t);

  lua_pushstring(L, 'RCX');
  lua_pushinteger(L,context^.Rcx);
  lua_settable(L,t);

  lua_pushstring(L, 'RDX');
  lua_pushinteger(L,context^.Rdx);
  lua_settable(L,t);

  lua_pushstring(L, 'RSI');
  lua_pushinteger(L,context^.Rsi);
  lua_settable(L,t);

  lua_pushstring(L, 'RDI');
  lua_pushinteger(L,context^.Rdi);
  lua_settable(L,t);

  lua_pushstring(L, 'RBP');
  lua_pushinteger(L,context^.Rbp);
  lua_settable(L,t);

  lua_pushstring(L, 'RSP');
  lua_pushinteger(L,context^.Rsp);
  lua_settable(L,t);

  lua_pushstring(L, 'RIP');
  lua_pushinteger(L,context^.Rip);
  lua_settable(L,t);

  lua_pushstring(L, 'R8');
  lua_pushinteger(L,context^.R8);
  lua_settable(L,t);

  lua_pushstring(L, 'R9');
  lua_pushinteger(L,context^.R9);
  lua_settable(L,t);

  lua_pushstring(L, 'R10');
  lua_pushinteger(L,context^.R10);
  lua_settable(L,t);

  lua_pushstring(L, 'R11');
  lua_pushinteger(L,context^.R11);
  lua_settable(L,t);

  lua_pushstring(L, 'R12');
  lua_pushinteger(L,context^.R12);
  lua_settable(L,t);

  lua_pushstring(L, 'R13');
  lua_pushinteger(L,context^.R13);
  lua_settable(L,t);

  lua_pushstring(L, 'R14');
  lua_pushinteger(L,context^.R14);
  lua_settable(L,t);

  lua_pushstring(L, 'R15');
  lua_pushinteger(L,context^.R15);
  lua_settable(L,t);
{$endif}

  if not processhandler.is64Bit then
  begin
    lua_pushstring(L, 'EAX');
    lua_pushinteger(L, context^.
      {$ifdef cpu64}
Rax
      {$else}
      eax
      {$endif}
      and $ffffffff);
    lua_settable(L, t);

    lua_pushstring(L, 'EBX');
    lua_pushinteger(L, context^.
      {$ifdef cpu64}
Rbx
      {$else}
      ebx
      {$endif}
      and $ffffffff);
    lua_settable(L, t);

    lua_pushstring(L, 'ECX');
    lua_pushinteger(L, context^.
      {$ifdef cpu64}
Rcx
      {$else}
      ecx
      {$endif}
      and $ffffffff);
    lua_settable(L, t);

    lua_pushstring(L, 'EDX');
    lua_pushinteger(L, context^.
      {$ifdef cpu64}
Rdx
      {$else}
      edx
      {$endif}
      and $ffffffff);
    lua_settable(L, t);

    lua_pushstring(L, 'ESI');
    lua_pushinteger(L, context^.
      {$ifdef cpu64}
Rsi
      {$else}
      esi
      {$endif}
      and $ffffffff);
    lua_settable(L, t);

    lua_pushstring(L, 'EDI');
    lua_pushinteger(L, context^.
      {$ifdef cpu64}
Rdi
      {$else}
      edi
      {$endif}
      and $ffffffff);
    lua_settable(L, t);

    lua_pushstring(L, 'EBP');
    lua_pushinteger(L, context^.
      {$ifdef cpu64}
Rbp
      {$else}
      ebp
      {$endif}
      and $ffffffff);
    lua_settable(L, t);

    lua_pushstring(L, 'ESP');
    lua_pushinteger(L, context^.
      {$ifdef cpu64}
Rsp
      {$else}
      esp
      {$endif}
      and $ffffffff);
    lua_settable(L, t);

    lua_pushstring(L, 'EIP');
    lua_pushinteger(L, context^.
      {$ifdef cpu64}
Rip
      {$else}
      eip
      {$endif}
      and $ffffffff);
    lua_settable(L, t);
  end;

  lua_pushstring(L, 'DR0');
  lua_pushinteger(L, context^.DR0);
  lua_settable(L, t);

  lua_pushstring(L, 'DR1');
  lua_pushinteger(L, context^.DR1);
  lua_settable(L, t);

  lua_pushstring(L, 'DR2');
  lua_pushinteger(L, context^.DR2);
  lua_settable(L, t);

  lua_pushstring(L, 'DR3');
  lua_pushinteger(L, context^.DR3);
  lua_settable(L, t);

  lua_pushstring(L, 'DR6');
  lua_pushinteger(L, context^.DR6);
  lua_settable(L, t);

  lua_pushstring(L, 'DR7');
  lua_pushinteger(L, context^.DR7);
  lua_settable(L, t);

  for i := 0 to 7 do
  begin
    lua_pushstring(L, 'FP' + IntToStr(i));
    {$ifdef cpu32}
    create_byte_table_from_pointer(L, @context^.FloatSave.RegisterArea[10*i], 10);
{$else}
    create_byte_table_from_pointer(L, @context^.FltSave.FloatRegisters[i], 10);
    {$endif}
    lua_settable(L, t);
  end;

  for i := 0 to 15 do
  begin
    if (i >= 8) and (not processhandler.is64Bit) then break;

    lua_pushstring(L, 'XMM' + IntToStr(i));

    {$ifdef cpu32}
    create_byte_table_from_pointer(lua_vm, @context^.ext.XMMRegisters[i], 16);
{$else}
    create_byte_table_from_pointer(lua_vm, @context^.FltSave.XmmRegisters[i], 16);
    {$endif}
    lua_settable(L, t);
  end;

end;

procedure lua_set_current_context_state(tid: dword; context: pointer; extraregs: boolean = False);
var
  i: integer;
  ch: t_context_info;
  gpr: p_context_element_register_list;

  fpu, fpu2: p_context_element_register_list;
begin
  lua_pushinteger(lua_vm, tid);
  lua_setglobal(lua_vm, 'THREADID');
  ch := get_best_context_handler;

  gpr := ch.get_general_purpose_registers;
  for i := 0 to length(gpr^) - 1 do
  begin
    lua_pushinteger(lua_vm, gpr^[i].getValue(context));
    lua_setglobal(lua_vm, PChar(uppercase(gpr^[i].Name)));
  end;

  if (processhandler.system_architecture = arch_x86) and (ch.get_general_purpose_flags <> nil) then
  begin
    lua_pushinteger(lua_vm, pdword(ch.get_general_purpose_flags^[0].getPointer(context))^);
    lua_setglobal(lua_vm, 'EFLAGS');
  end;

  if extraregs then
  begin
    fpu2 := ch.get_alternate_floating_point_registers;
    if fpu2 <> nil then
    begin
      for i := 0 to length(fpu2^) - 1 do
      begin
        create_byte_table_from_pointer(lua_vm, fpu2^[i].getPointer(context), fpu2^[i].size);
        lua_setglobal(lua_vm, PChar(fpu2^[i].Name));
      end;
    end;

    fpu := ch.get_floating_point_registers;
    for i := 0 to length(fpu^) - 1 do
    begin
      create_byte_table_from_pointer(lua_vm, fpu^[i].getPointer(context), fpu^[i].size);
      lua_setglobal(lua_vm, PChar(fpu^[i].Name));
    end;
  end;

end;

procedure lua_get_new_context_state(context: pointer; extraregs: boolean = False);
var
  i: integer;
  t: integer;
  ch: t_context_info;
  gpr: p_context_element_register_list;
  fpu, fpu2: p_context_element_register_list;
begin
  ch := get_best_context_handler;

  if (processhandler.system_architecture = arch_x86) and (ch.get_general_purpose_flags <> nil) then
  begin
    lua_getglobal(lua_vm, 'EFLAGS');
    pdword(ch.get_general_purpose_flags^[0].getPointer(context))^ := lua_tointeger(lua_vm, -1);
    lua_pop(lua_vm, 1);
  end;

  gpr := ch.get_general_purpose_registers;
  for i := 0 to length(gpr^) - 1 do
  begin
    lua_getglobal(lua_vm, PChar(uppercase(gpr^[i].Name)));
    gpr^[i].setValue(context, lua_tointeger(lua_vm, -1));
  end;

  if extraregs then
  begin
    fpu2 := ch.get_alternate_floating_point_registers;
    for i := 0 to length(fpu2^) - 1 do
    begin
      lua_getglobal(lua_vm, PChar(uppercase(fpu2^[i].Name)));
      if not lua_isnil(lua_vm, -1) then
      begin
        t := lua_gettop(lua_vm);
        read_bytes_from_table(lua_vm, t, fpu2^[i].getPointer(context), fpu2^[i].size);
      end;
      lua_pop(lua_vm, 1);
    end;

    fpu := ch.get_floating_point_registers;
    for i := 0 to length(fpu^) - 1 do
    begin
      lua_getglobal(lua_vm, PChar(uppercase(fpu^[i].Name)));
      if not lua_isnil(lua_vm, -1) then
      begin
        t := lua_gettop(lua_vm);
        read_bytes_from_table(lua_vm, t, fpu^[i].getPointer(context), fpu^[i].size);
      end;
      lua_pop(lua_vm, 1);
    end;
  end;
end;

procedure lua_do_script(s: string);
var
  i: integer;
  pc: pchar;

  stack: integer;
begin

  stack := lua_gettop(lua_vm);
  try

    i := lua_dostring(lua_vm, PChar(s));
    if i <> 0 then
    begin
      pc := lua.lua_tostring(lua_vm, -1);
      if pc <> nil then
        raise Exception.Create(pc)
      else
        raise Exception.Create(rs_undefined_lua_error);

    end;
  finally
    lua_settop(lua_vm, stack);
  end;
end;

procedure lua_on_notify(functionid: integer; Sender: TObject);
begin
  try
    lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, functionid);

    lua_pushlightuserdata(lua_vm, Sender);
    lua_pcall(lua_vm, 1, 0, 0);
  finally
    lua_pop(lua_vm, lua_gettop(lua_vm));
  end;
end;

procedure LUA_memrec_callback(memrec: pointer; routine: string);
var
  m: t_memory_record;
  p: integer;
begin
  try
    m := memrec;

    lua_getglobal(lua_vm, PChar(routine));

    p := lua_gettop(lua_vm);
    if p <> 0 then
    begin
      if lua_isfunction(lua_vm, -1) then
      begin
        lua_pushlightuserdata(lua_vm, memrec);
        lua_pcall(lua_vm, 1, 0, 0);
      end;

    end;
  finally
    lua_pop(lua_vm, lua_gettop(lua_vm));
  end;
end;

procedure lua_setbasictableentry(L: Plua_State; tableindex: integer;
  entryname: string; Data: variant);
var
  x: integer;
begin
  lua_pushstring(L, entryname);

  x := vartype(Data) and vartypemask;
  case x of
    varsmallint, varinteger, varint64, varqword, varlongword, varword, varbyte,
    varshortint: lua_pushinteger(L, Data);
    varsingle, vardouble: lua_pushnumber(L, Data);
    varboolean: lua_pushboolean(L, Data);
    varstring, varustring, varolestr: lua_pushstring(L, Data);

  end;

  lua_settable(L, tableindex);
end;

function LUA_functioncall(routinetocall: string; parameters: array of const): integer;
var
  i, e: integer;
  c: string;
  p: integer;
  oldstack: integer;
  l: Plua_State;
begin
  l := lua_vm;

  Result := -1;
  oldstack := lua_gettop(l);

  try
    lua_getglobal(l, PChar(routinetocall));
    p := lua_gettop(l);

    if p <> oldstack then
    begin
      if lua_isfunction(l, -1) then
      begin
        for i := 0 to length(parameters) - 1 do
        begin
          case parameters[i].VType of
            system.vtInteger: lua_pushinteger(L, parameters[i].VInteger);
            system.vtBoolean: lua_pushboolean(L, parameters[i].VBoolean);
            system.vtChar:
            begin
              c := parameters[i].VChar;
              lua_pushstring(L, c);
            end;
            system.vtExtended: lua_pushnumber(L, parameters[i].VExtended^);
            system.vtString: lua_pushstring(L, PChar(parameters[i].VString));
            system.vtPointer: lua_pushlightuserdata(L, parameters[i].VPointer);
            system.vtPChar: lua_pushstring(L, parameters[i].VPChar);
            system.vtObject: luaclass_new_class(L, parameters[i].VObject);
            system.vtClass: lua_pushlightuserdata(L, pointer(parameters[i].VClass));
            system.vtWideChar, vtPWideChar, vtVariant, vtInterface,
            vtWideString: lua_pushstring(L, rs_debloatengine_is_being_a_fag);
            system.vtAnsiString: lua_pushstring(L, PChar(parameters[i].VAnsiString));
            system.vtCurrency: lua_pushnumber(L, parameters[i].VCurrency^);
            system.vtInt64:
            begin
              if (parameters[i].VInt64^ <= $ffffffff) then
                lua_pushinteger(L, parameters[i].VInt64^)
              else
                lua_pushlightuserdata(L, pointer(parameters[i].VInt64^));
            end;
            system.vtQWord:
            begin
              if (parameters[i].VQWord^ <= $ffffffff) then
                lua_pushinteger(L, parameters[i].VQWord^)
              else
                lua_pushlightuserdata(L, pointer(parameters[i].VQWord^));
            end;
          end;

        end;
        lua_pcall(L, length(parameters), 1, 0);

        i := lua_gettop(L);
        if i > 0 then
          Result := lua_tointeger(L, -1);
      end;
    end;
  finally
    lua_settop(L, oldstack);
  end;
end;

function check_if_condition_is_met_context(threadid: dword; context: pointer;
  script: string): boolean;
var
  i: integer;
  s: string;
begin
  Result := False;
  try
    lua_set_current_context_state(threadid, context);

    if lua_dostring(lua_vm, PChar(script)) = 0 then
    begin
      i := lua_gettop(lua_vm);
      if i = 1 then
        Result := lua_toboolean(lua_vm, -1);
    end
    else
    begin
      s := Lua_ToString(lua_vm, -1);
      outputdebugstring('CheckIfConditionIsMetContext error:' + s);
    end;
  finally
    lua_pop(lua_vm, lua_gettop(lua_vm));
  end;
end;

function lua_panic(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  lua_pop(L, lua_gettop(L));
  raise Exception.Create(rs_lua_panic);
end;

function lua_sleep(L: PLua_State): integer; cdecl;
var
  parameters: integer;
begin
  parameters := lua_gettop(L);

  Result := 0;

  if parameters = 1 then
    sleep(lua_tointeger(L, -1));

  lua_pop(L, parameters);
end;

function print2(param: pointer): pointer;
var
  usesluaengineform: boolean;
  l: TStringList;
  i: integer;
begin
  if application.Terminated then exit;
  usesluaengineform := False;

  if printoutput = nil then
  begin
    if frm_lua_engine = nil then
      frm_lua_engine := tfrm_lua_engine.Create(memory_browser);

    printoutput := frm_lua_engine.m_output.Lines;
    usesluaengineform := True;
  end;

  l := TStringList.Create;
  l.Text := PChar(param);
  for i := 0 to l.Count - 1 do
    printoutput.add(l[i]);

  l.Free;

  if (frm_lua_engine <> nil) and usesluaengineform and (frm_lua_engine.cb_show_on_print.Checked) then
    frm_lua_engine.Show;

  if usesluaengineform then
    printoutput := nil;

  Result := nil;
end;

function print(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  s: string;

  str: string;
  i: integer;
begin
  if MainThreadID <> GetCurrentThreadId then
  begin
    lua_pushcfunction(L, @print);
    lua_insert(L, 1);
    exit(lua_synchronize(L));
  end;

  parameters := lua_gettop(L);
  if parameters = 0 then exit(0);

  str := '';
  for i := -parameters to -1 do
  begin
    if lua_isuserdata(L, i) then
      s := inttohex(ptruint(lua_to_ce_user_data(L, i)), 8)
    else
      s := lua_tostring(L, i);

    str := str + s + ' ';
  end;

  if str <> '' then
  begin
    print2(@str[1]);
  end;

  lua_pop(L, parameters);
  lua_pushstring(L, str);
  Result := 1;
end;

function input_query_lua(L: PLua_State): integer; cdecl;
var
  Caption, prompt, Value: string;
  parameters: integer;
begin
  Result := 0;
  parameters := lua_gettop(l);
  if parameters = 3 then
  begin
    Caption := Lua_ToString(L, 1);
    prompt := Lua_ToString(L, 2);
    Value := Lua_ToString(L, 3);
    if InputQuery(Caption, prompt, Value) then
    begin
      Result := 1;
      lua_pushstring(L, Value);
    end;
  end;

end;

function show_message_lua(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  s: string;
begin
  parameters := lua_gettop(L);
  if parameters = 0 then exit(0);

  if lua_islightuserdata(l, -1) then
    s := inttohex(ptruint(lua_touserdata(L, -1)), 8)
  else
    s := lua_tostring(L, -1);

  ShowMessage(s);

  lua_pop(L, parameters);
  Result := 0;
end;

function read_small_integer_ex(L: PLua_State; processhandle: thandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
  signed: boolean;

  v: smallint;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters >= 1 then
    begin

      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      if parameters >= 2 then
        signed := lua_toboolean(L, 2)
      else
        signed := False;

      lua_pop(L, parameters);

      v := 0;
      if ReadProcessMemory(processhandle, pointer(address), @v, sizeof(v), r) then
      begin
        if signed then
          lua_pushinteger(L, v)
        else
          lua_pushinteger(L, word(v));

        Result := 1;
      end;

    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function read_small_integer_local(L: PLua_State): integer; cdecl;
begin
  Result := read_small_integer_ex(L, GetCurrentProcess);
end;

function read_small_integer(L: PLua_State): integer; cdecl;
begin
  Result := read_small_integer_ex(L, ProcessHandle);
end;

function read_short_integer_ex(L: PLua_State; processhandle: thandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
  signed: boolean;

  v: shortint;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters >= 1 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      if parameters >= 2 then
        signed := lua_toboolean(L, 2)
      else
        signed := False;

      lua_pop(L, parameters);

      v := 0;
      if ReadProcessMemory(processhandle, pointer(address), @v, sizeof(v), r) then
      begin
        if signed then
          lua_pushinteger(L, v)
        else
          lua_pushinteger(L, byte(v));

        Result := 1;
      end;

    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function read_short_integer_local(L: PLua_State): integer; cdecl;
begin
  Result := read_short_integer_ex(L, GetCurrentProcess);
end;

function read_short_integer(L: PLua_State): integer; cdecl;
begin
  Result := read_short_integer_ex(L, ProcessHandle);
end;

function read_integer_ex(L: PLua_State; processhandle: thandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
  signed: boolean;

  v: integer;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters >= 1 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      if parameters >= 2 then
        signed := lua_toboolean(L, 2)
      else
        signed := False;

      lua_pop(L, parameters);

      v := 0;
      if ReadProcessMemory(processhandle, pointer(address), @v, sizeof(v), r) then
      begin
        if signed then
          lua_pushinteger(L, v)
        else
          lua_pushinteger(L, dword(v));

        Result := 1;
      end;

    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function read_integer_local(L: PLua_State): integer; cdecl;
begin
  Result := read_integer_ex(L, GetCurrentProcess);
end;

function readInteger(L: PLua_State): integer; cdecl;
begin
  Result := read_integer_ex(L, ProcessHandle);
end;

function read_qword_ex(L: PLua_State; processhandle: thandle): integer; cdecl;
var
  parameters: Qword;
  address: ptruint;

  v: Qword;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters = 1 then
    begin

      address := lua_toaddress(L, -1, processhandle = GetCurrentProcess);

      lua_pop(L, parameters);

      v := 0;
      if ReadProcessMemory(processhandle, pointer(address), @v, sizeof(v), r) then
      begin
        lua_pushinteger(L, v);
        Result := 1;
      end;

    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function read_qword_local(L: PLua_State): integer; cdecl;
begin
  Result := read_qword_ex(L, GetCurrentProcess);
end;

function readQword(L: PLua_State): integer; cdecl;
begin
  Result := read_qword_ex(L, ProcessHandle);
end;

function read_pointer_local(L: PLua_State): integer; cdecl;
begin
  {$ifdef cpu64}
  result:=read_qword_local(L);
{$else}
  Result := read_integer_local(L);
  {$endif}
end;

function read_pointer(L: PLua_State): integer; cdecl;
begin
  if processhandler.is64Bit then
    Result := readQword(L)
  else
    Result := readInteger(L);
end;

function read_float_ex(L: PLua_State; ProcessHandle: THandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;

  v: single;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters = 1 then
    begin
      address := lua_toaddress(L, -1, processhandle = GetCurrentProcess);

      lua_pop(L, parameters);

      v := 0;
      if ReadProcessMemory(processhandle, pointer(address), @v, sizeof(v), r) then
      begin
        lua_pushnumber(L, v);
        Result := 1;
      end;

    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function read_float_local(L: PLua_State): integer; cdecl;
begin
  Result := read_float_ex(L, GetCurrentProcess);
end;

function readFloat(L: PLua_State): integer; cdecl;
begin
  Result := read_float_ex(L, ProcessHandle);
end;

function read_double_ex(L: PLua_State; ProcessHandle: THandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;

  v: double;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters = 1 then
    begin
      address := lua_toaddress(L, -1, processhandle = GetCurrentProcess);

      lua_pop(L, parameters);

      v := 0;
      if ReadProcessMemory(processhandle, pointer(address), @v, sizeof(v), r) then
      begin
        lua_pushnumber(L, v);
        Result := 1;
      end;

    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function read_double_local(L: PLua_State): integer; cdecl;
begin
  Result := read_double_ex(L, GetCurrentProcess);
end;

function readDouble(L: PLua_State): integer; cdecl;
begin
  Result := read_double_ex(L, processhandle);
end;

function read_string_ex(L: PLua_State; ProcessHandle: THandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;

  v: pchar;
  w: pwidechar absolute v;
  s: string;
  r: PtrUInt;
  maxsize: integer;

  usewidechar: boolean;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters >= 1 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      if parameters >= 2 then
        maxsize := lua_tointeger(L, 2)
      else
        maxsize := 50;

      if parameters >= 3 then
      begin
        usewidechar := lua_toboolean(L, 3);
        maxsize := maxsize + 1;
      end
      else
        usewidechar := False;

      lua_pop(L, parameters);

      getmem(v, maxsize + 1);
      try
        r := 0;
        ReadProcessMemory(processhandle, pointer(address), v, maxsize, r);

        if (r > 0) and (r <= maxsize) then
        begin
          v[maxsize] := #0;

          if (r + 1) <= maxsize then
            v[r + 1] := #0;

          if usewidechar then
          begin
            v[maxsize - 1] := #0;
            if (r + 2) <= maxsize then
              v[r + 2] := #0;

            s := w;
          end
          else
            s := v;

          lua_pushstring(L, s);
          Result := 1;
        end;

      finally
        freememandnil(v);
      end;

    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function read_string_local(L: PLua_State): integer; cdecl;
begin
  Result := read_string_ex(L, GetCurrentProcess);
end;

function readString(L: PLua_State): integer; cdecl;
begin
  Result := read_string_ex(L, processhandle);
end;

function write_short_integer_ex(L: PLua_State; processhandle: THandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;

  v: shortint;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters = 2 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      v := lua_tointeger(L, 2);

      lua_pop(L, parameters);
      lua_pushboolean(L, WriteProcessMemory(processhandle, pointer(address), @v, sizeof(v), r));
      Result := 1;
    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function write_short_integer_local(L: PLua_State): integer; cdecl;
begin
  Result := write_short_integer_ex(L, GetCurrentProcess);
end;

function write_short_integer(L: PLua_State): integer; cdecl;
begin
  Result := write_short_integer_ex(L, processhandle);
end;

function write_small_integer_ex(L: PLua_State; processhandle: THandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;

  v: smallint;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters = 2 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      v := lua_tointeger(L, 2);

      lua_pop(L, parameters);
      lua_pushboolean(L, WriteProcessMemory(processhandle, pointer(address), @v, sizeof(v), r));
      Result := 1;
    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function write_small_integer_local(L: PLua_State): integer; cdecl;
begin
  Result := write_small_integer_ex(L, GetCurrentProcess);
end;

function write_small_integer(L: PLua_State): integer; cdecl;
begin
  Result := write_small_integer_ex(L, processhandle);
end;

function write_integer_ex(L: PLua_State; processhandle: THandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;

  v: integer;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters = 2 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      v := lua_tointeger(L, 2);

      lua_pop(L, parameters);
      lua_pushboolean(L, WriteProcessMemory(processhandle, pointer(address), @v, sizeof(v), r));
      Result := 1;
    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function write_integer_local(L: PLua_State): integer; cdecl;
begin
  Result := write_integer_ex(L, GetCurrentProcess);
end;

function writeInteger(L: PLua_State): integer; cdecl;
begin
  Result := write_integer_ex(L, processhandle);
end;

function write_qword_ex(L: PLua_State; processhandle: THandle): integer; cdecl;
var
  parameters: Qword;
  address: ptruint;

  v: Qword;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters = 2 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      v := lua_tointeger(L, 2);

      lua_pop(L, parameters);
      lua_pushboolean(L, WriteProcessMemory(processhandle, pointer(address), @v, sizeof(v), r));
      Result := 1;
    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function write_qword_local(L: PLua_State): integer; cdecl;
begin
  Result := write_qword_ex(L, GetCurrentProcess);
end;

function writeQword(L: PLua_State): integer; cdecl;
begin
  Result := write_qword_ex(L, processhandle);
end;

function write_pointer_local(L: PLua_State): integer; cdecl;
begin
  {$ifdef cpu64}
  result:=write_qword_local(L);
{$else}
  Result := write_integer_local(L);
  {$endif}
end;

function write_pointer(L: PLua_State): integer; cdecl;
begin
  if processhandler.is64bit then
    Result := writeQword(L)
  else
    Result := writeInteger(L);
end;

function write_float_ex(L: PLua_State; processhandle: THandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;

  v: single;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters >= 2 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      v := lua_tonumber(L, 2);

      lua_pop(L, parameters);

      lua_pushboolean(L, WriteProcessMemory(processhandle, pointer(address), @v, sizeof(v), r));
      Result := 1;
    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function write_float_local(L: PLua_State): integer; cdecl;
begin
  Result := write_float_ex(L, GetCurrentProcess);
end;

function writeFloat(L: PLua_State): integer; cdecl;
begin
  Result := write_float_ex(L, processhandle);
end;

function write_double_ex(L: PLua_State; processhandle: THandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;

  v: double;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters = 2 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      v := lua_tonumber(L, 2);

      lua_pop(L, parameters);

      lua_pushboolean(L, WriteProcessMemory(processhandle, pointer(address), @v, sizeof(v), r));
      Result := 1;
    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function write_double_local(L: PLua_State): integer; cdecl;
begin
  Result := write_double_ex(L, GetCurrentProcess);
end;

function writeDouble(L: PLua_State): integer; cdecl;
begin
  Result := write_double_ex(L, processhandle);
end;

function write_string_ex(L: PLua_State; processhandle: THandle): integer; cdecl;
var
  parameters: integer;
  address: ptruint;

  v: pchar;
  usewidechar: boolean;

  w: widestring;
  r: PtrUInt;
begin
  Result := 0;
  try
    parameters := lua_gettop(L);
    if parameters >= 2 then
    begin
      address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

      v := lua.lua_tostring(L, 2);

      if parameters >= 3 then
        usewidechar := lua.lua_toboolean(L, 3)
      else
        usewidechar := False;

      lua_pop(L, parameters);

      if usewidechar then
      begin
        w := v;
        lua_pushboolean(L, WriteProcessMemory(processhandle, pointer(address),
          @w[1], length(w) * 2, r));
      end
      else
        lua_pushboolean(L, WriteProcessMemory(processhandle, pointer(address), v, length(v), r));

      Result := 1;
    end;
  except
    Result := 0;
    lua_pop(L, lua_gettop(L));
  end;
end;

function write_string_local(L: PLua_State): integer; cdecl;
begin
  Result := write_string_ex(L, GetCurrentProcess);
end;

function writeString(L: PLua_State): integer; cdecl;
begin
  Result := write_string_ex(L, processhandle);
end;

function read_bytes_ex(processhandle: THandle; L: PLua_State): integer; cdecl;
var
  parameters: integer;
  addresstoread: ptruint;
  bytestoread: integer;
  i: integer;
  bytes: array of byte;
  x: PtrUInt;
  tableversion: boolean;
begin
  tableversion := False;
  Result := 0;
  parameters := lua_gettop(L);

  if lua_isstring(L, 1) then
  begin
    if processhandle = GetCurrentProcess then
      addresstoread := selfsymhandler.get_address_from_name_l(lua_tostring(L, 1), waitforsymbols)
    else
      addresstoread := symhandler.get_address_from_name_l(lua_tostring(L, 1), waitforsymbols);
  end
  else
    addresstoread := lua_tointeger(L, 1);

  if parameters > 1 then
  begin
    bytestoread := lua_tointeger(L, 2);

    if parameters > 2 then
      tableversion := lua_toboolean(L, 3);
  end
  else
    bytestoread := 1;

  lua_pop(L, parameters);

  setlength(bytes, bytestoread);
  ZeroMemory(@bytes[0], bytestoread);
  x := 0;
  ReadProcessMemory(processhandle, pointer(addresstoread), @bytes[0], bytestoread, x);

  if (x > 0) and (x <= bytestoread) then
  begin
    if tableversion then
    begin
      lua_createtable(L, x, 0);
      for i := 0 to x - 1 do
      begin
        lua_pushinteger(L, i + 1);
        lua_pushinteger(L, bytes[i]);
        lua_settable(L, -3);
      end;
      Result := 1;
    end
    else
    begin
      while not lua_checkstack(L, x) do
        x := x div 2;

      for i := 0 to x - 1 do
        lua_pushinteger(L, bytes[i]);

      Result := x;
    end;
  end;
end;

function write_bytes_ex(processhandle: THandle; L: PLua_State): integer;
var
  parameters, parameters2: integer;
  bytes: array of byte;
  i, j: integer;
  bytecount: integer;
  address: ptruint;
  x: PtrUInt;
  oldprotect: dword;
  b: byte;
  vpe: boolean;
begin
  parameters := lua_gettop(L);
  if parameters = 0 then exit(0);

  address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);

  bytecount := 0;
  if lua_istable(L, 2) then
  begin
    parameters2 := lua_objlen(L, 2);
    setlength(bytes, parameters2);

    for i := 1 to parameters2 do
    begin
      lua_pushinteger(L, i);
      lua_gettable(L, 2);

      if lua_isnumber(L, -1) then
      begin
        j := lua_tointeger(L, -1);
        bytes[bytecount] := j;
        Inc(bytecount);
      end;
      lua_pop(L, 1);
    end;

  end
  else
  begin
    setlength(bytes, parameters - 1);

    bytecount := 0;
    for i := (-parameters) + 1 to -1 do
    begin
      b := lua_tointeger(L, i);
      bytes[bytecount] := b;
      Inc(bytecount);
    end;

  end;

  x := 0;
  if system_supports_writable_executable_memory or skip_virtual_protect_ex then
    vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
      pointer(address), bytecount, PAGE_EXECUTE_READWRITE, oldprotect)
  else
  begin
    if processid <> GetCurrentProcessId then
      ntsuspendProcess(processhandle);
    vpe := (not skip_virtual_protect_ex) and VirtualProtectEx(processhandle,
      pointer(address), bytecount, PAGE_READWRITE, oldprotect);
  end;
  WriteProcessMemory(processhandle, pointer(address), @bytes[0], bytecount, x);
  if vpe then VirtualProtectEx(processhandle, pointer(address), bytecount, oldprotect, oldprotect);

  if (not (system_supports_writable_executable_memory or skip_virtual_protect_ex)) and
    (processid <> GetCurrentProcessId) then
    ntresumeProcess(processhandle);

  lua_pop(L, parameters);
  lua_pushinteger(L, x);

  Result := 1;
end;

function writeBytes(L: PLua_state): integer; cdecl;
begin
  Result := write_bytes_ex(processhandle, L);
end;

function readBytes(L: PLua_State): integer; cdecl;
begin
  Result := read_bytes_ex(processhandle, L);
end;

function write_bytes_local(L: PLua_state): integer; cdecl;
begin
  Result := write_bytes_ex(getcurrentprocess, L);
end;

function read_bytes_local(L: PLua_State): integer; cdecl;
begin
  Result := read_bytes_ex(getcurrentprocess, L);
end;

function lua_create_section(L: PLua_State): integer; cdecl;
  {$IFDEF windows}
var
  n: NTSTATUS;
  s: THandle;
  size: LARGE_INTEGER;
{$ENDIF}
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=1 then
  begin
    size.QuadPart:=lua_tointeger(L,1);
    s:=0;
    n:=ZwCreateSection(@s,SECTION_ALL_ACCESS,nil, @size, PAGE_EXECUTE_READWRITE,SEC_COMMIT,0);

    if Succeeded(n) then
    begin
      lua_pushinteger(L,s);
      result:=1;
    end
    else
    begin
      lua_pushnil(L);
      lua_pushinteger(L,n);
      result:=2;
    end;
  end;
{$ENDIF}
end;

function lua_map_view_of_section(L: PLua_State): integer; cdecl;
  {$IFDEF windows}
var
  basep: pointer;
  sh: thandle;
  base: pointer;

  offset: LARGE_INTEGER;
  n: NTSTATUS;
  si: SECTION_INHERIT;
  viewsize: LARGE_INTEGER;
{$ENDIF}
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=1 then
  begin
    sh:=lua_tointeger(L,1);

    if lua_Gettop(L)>=2 then
    begin
      if lua_isstring(L, 2) then
        base:=pointer(symhandler.get_address_from_name_l(lua_tostring(L,2), waitforsymbols))
      else
        base:=pointer(lua_tointeger(L,2));
    end
    else
      base:=nil;

    basep:=@base;

    offset.QuadPart:=0;
    viewsize.QuadPart:=0;

    n:=ZwMapViewOfSection(sh,processhandle, @base,0,0,nil,@viewsize,2,0,PAGE_EXECUTE_READWRITE);
    if succeeded(n) then
    begin
      lua_pushinteger(L,ptruint(base));
      result:=1;
    end
    else
    begin
      lua_pushnil(L);
      lua_pushinteger(L, n);
      result:=2;
    end;
  end;
{$ENDIF}

end;

function lua_un_map_view_of_section(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
begin
  {$IFDEF windows}
  result:=1;
  parameters:=lua_gettop(L);
  if parameters=0 then begin lua_pushboolean(L, false); exit; end;

  address:=lua_toaddress(L,1);

  lua_pop(L, parameters);
  lua_pushinteger(L, ZwUnmapViewOfSection(processhandle, pointer(address)));
{$ELSE}
  Result := 0;
  {$ENDIF}
end;

function de_alloc_ex(processhandle: THandle; L: PLua_State): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
  size: integer;
begin
  Result := 1;
  parameters := lua_gettop(L);
  if parameters = 0 then begin
    lua_pushboolean(L, False);
    exit;
  end;

  address := lua_toaddress(L, 1, processhandle = GetCurrentProcess);
  size := lua_tointeger(L, 2);

  lua_pop(L, parameters);
  lua_pushboolean(L, virtualfreeex(processhandle, pointer(address), 0, MEM_RELEASE));
end;

function de_alloc_lua(L: PLua_State): integer; cdecl;
begin
  Result := de_alloc_ex(processhandle, L);
end;

function de_alloc_local_lua(L: PLua_State): integer; cdecl;
begin
  Result := de_alloc_ex(getcurrentprocess, L);
end;

function auto_assemble_check_lua(L: PLua_State): integer; cdecl;
var
  script: TStringList;
  enable: boolean;
  targetself: boolean;
begin
  if lua_gettop(L) = 0 then
  begin
    lua_pushboolean(L, False);
    lua_pushstring(L, 'No parameters given');
    exit(2);
  end;

  script := TStringList.Create;
  try
    script.Text := Lua_ToString(L, 1);
    if lua_gettop(L) >= 2 then
      enable := lua_toboolean(L, 2)
    else
      enable := True;

    if lua_gettop(L) >= 3 then
      targetself := lua_toboolean(L, 3)
    else
      targetself := False;

    try
      lua_pushboolean(L, auto_assemble(script, False, enable, True, targetself));
      exit(1);
    except
      on e: Exception do
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L, e.message);
        exit(2);
      end;
    end;

  finally
    script.Free;
  end;
end;

function auto_assemble_lua(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  code: TStringList = nil;

  disableinfo: t_disable_info;

  r: boolean;
  targetself: boolean;

  i: integer;

  secondary_result_table: integer;
  tableIndex, table_index2: integer;
  disable_info_index: integer;
  enable: boolean;

  Name: string;
  address: ptruint;
begin
  Result := 1;
  enable := True;

  parameters := lua_gettop(L);
  if parameters = 0 then
  begin
    lua_pushboolean(L, False);
    exit;
  end;

  code := TStringList.Create;

  disableinfo := t_disable_info.Create;

  try
    code.Text := lua_tostring(L, 1);
    if (parameters > 1) and lua_isboolean(L, 2) then
      targetself := lua_toboolean(L, 2)
    else
      targetself := False;

    disable_info_index := 0;
    if (parameters > 1) and lua_istable(L, 2) then
      disable_info_index := 2
    else
    if (parameters > 2) and lua_istable(L, 3) then
      disable_info_index := 3;

    if disable_info_index > 0 then
    begin
      try
        if lua_istable(L, disable_info_index) then
        begin
          enable := False;
          lua_pushstring(L, 'allocs');
          lua_gettable(L, disable_info_index);
          if not lua_isnil(L, -1) then
          begin
            if not lua_istable(L, -1) then
              raise Exception.Create('Corrupt disableInfo section at the allocs side');

            lua_pushnil(L);
            while lua_next(L, -2) <> 0 do
            begin
              i := length(disableinfo.allocs);
              setlength(disableinfo.allocs, i + 1);

              disableinfo.Allocs[i].varname := Lua_ToString(L, -2);

              tableindex := lua_gettop(L);

              lua_pushstring(L, 'address');
              lua_gettable(L, tableindex);
              if not lua_isnumber(L, -1) then
                raise Exception.Create('Corrupt disableInfo section at ' + disableinfo.allocs[i].varname +
                  '.address');
              disableinfo.allocs[i].address := lua_tointeger(L, -1);
              lua_pop(L, 1);

              lua_pushstring(L, 'size');
              lua_gettable(L, tableindex);
              if not lua_isnumber(L, -1) then
                raise Exception.Create('Corrupt disableInfo section at ' + disableinfo.Allocs[i].varname + '.size');
              disableinfo.Allocs[i].size := lua_tointeger(L, -1);
              lua_pop(L, 1);

              lua_pushstring(L, 'prefered');
              lua_gettable(L, tableindex);
              if not lua_isnil(L, -1) then
              begin
                if not lua_isnumber(L, -1) then
                  raise Exception.Create('Corrupt disableInfo section at ' + disableinfo.Allocs[i].varname +
                    '.prefered');
                disableinfo.Allocs[i].prefered := lua_tointeger(L, -1);
              end;
              lua_pop(L, 1);

              lua_pop(L, 1);
            end;
          end;
          lua_pop(L, 1);

          lua_pushstring(L, 'registeredsymbols');
          lua_gettable(L, disable_info_index);
          if not lua_isnil(L, -1) then
          begin
            if not lua_istable(L, -1) then
              raise Exception.Create('Corrupt disableInfo section at the registeredsymbols side');
            lua_pushnil(L);
            while lua_next(L, disable_info_index + 1) <> 0 do
            begin
              disableinfo.registeredsymbols.Add(Lua_ToString(L, -1));
              lua_pop(L, 1);
            end;
          end;
          lua_pop(L, 1);

          lua_pushstring(L, 'ccodesymbols');
          lua_gettable(L, disable_info_index);
          if not lua_isnil(L, -1) then
          begin
            disableinfo.ccodesymbols.Free;
            disableinfo.ccodesymbols := lua_to_ce_user_data(L, -1);
            lua_pop(L, 1);
          end;

          lua_pushstring(L, 'exceptionlist');
          lua_gettable(L, disable_info_index);
          if not lua_isnil(L, -1) then
          begin
            if not lua_istable(L, -1) then
              raise Exception.Create('Corrupt disableInfo section at the exceptionlist side');

            setlength(disableinfo.exceptions, lua_objlen(L, -1));

            for i := 1 to length(disableinfo.exceptions) do
            begin
              lua_pushinteger(L, i);
              lua_gettable(L, -2);
              disableinfo.exceptions[i - 1] := lua_tointeger(L, -1);
              lua_pop(L, 1);
            end;
          end;
          lua_pop(L, 1);

          lua_pushstring(L, 'symbols');
          lua_gettable(l, disable_info_index);
          if not lua_isnil(L, -1) then
          begin
            if not lua_istable(L, -1) then
              raise Exception.Create('Corrupt disableInfo section at the symbols side');
            lua_pushnil(L);
            while lua_next(L, -2) <> 0 do
            begin
              Name := Lua_ToString(L, -2);
              address := lua_tointeger(L, -1);
              disableinfo.allsymbols.AddObject(Name, TObject(address));
              lua_pop(L, 1);
            end;
          end;
          lua_pop(L, 1);
        end
        else
          raise Exception.Create('Not a valid disableInfo variable');

      except
        on e: Exception do
        begin
          lua_pushboolean(L, False);
          lua_pushstring(L, e.Message);
          exit(2);
        end;
      end;
    end;

    try
      r := auto_assemble(code, False, enable, False, targetself, disableinfo);
    except
      on e: Exception do
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L, e.Message);
        exit(2);
      end;
    end;

    lua_pop(L, parameters);
    lua_pushboolean(L, r);

    if r and enable then
    begin
      Result := 2;
      lua_newtable(L);
      secondary_result_table := lua_gettop(L);

      lua_pushstring(L, 'allocs');
      lua_newtable(L);
      tableIndex := lua_gettop(L);

      for i := 0 to length(disableinfo.Allocs) - 1 do
      begin
        lua_pushstring(L, disableinfo.Allocs[i].varname);
        lua_newtable(L);
        table_index2 := lua_gettop(L);

        lua_setbasictableentry(L, table_index2, 'address', disableinfo.Allocs[i].address);
        lua_setbasictableentry(L, table_index2, 'size', disableinfo.Allocs[i].size);
        if disableinfo.Allocs[i].prefered <> 0 then
          lua_setbasictableentry(L, table_index2, 'prefered', disableinfo.Allocs[i].prefered);

        lua_settable(L, tableindex);
      end;
      lua_settable(l, secondary_result_table);

      lua_pushstring(L, 'registeredsymbols');
      lua_newtable(L);
      tableIndex := lua_gettop(L);

      for i := 0 to disableinfo.registeredsymbols.Count - 1 do
      begin
        lua_pushinteger(L, i + 1);
        lua_pushstring(L, disableinfo.registeredsymbols[i]);
        lua_settable(L, tableIndex);
      end;

      lua_settable(L, secondary_result_table);

      if (disableinfo.ccodesymbols.Count > 0) then
      begin
        disableinfo.donotfreeccodedata := True;
        lua_pushstring(L, 'ccodesymbols');
        luaclass_new_class(L, disableinfo.ccodesymbols);
        lua_settable(L, secondary_result_table);
      end;

      lua_pushstring(L, 'exceptionlist');
      lua_newtable(L);
      tableIndex := lua_gettop(L);

      for i := 0 to length(disableinfo.exceptions) - 1 do
      begin
        lua_pushinteger(L, i + 1);
        lua_pushinteger(L, disableinfo.exceptions[i]);
        lua_settable(L, tableIndex);
      end;
      lua_settable(L, secondary_result_table);

      lua_pushstring(L, 'symbols');
      lua_newtable(L);
      tableindex := lua_gettop(L);
      for i := 0 to disableinfo.allsymbols.Count - 1 do
      begin
        Name := disableinfo.allsymbols[i];
        address := ptruint(disableinfo.allsymbols.Objects[i]);
        lua_pushstring(L, Name);
        lua_pushinteger(L, address);
        lua_settable(L, tableindex);
      end;

      lua_settable(L, secondary_result_table);
    end;
  finally
    if code <> nil then
      code.Free;

    if disableinfo <> nil then
      disableinfo.Free;
  end;

end;

function lua_assemble(L: PLua_State): integer; cdecl;
var
  address: ptruint;
  line: string;
  pref: tassembler_preference;
  skiprangecheck: boolean;

  r: t_assembler_bytes;
begin
  if lua_gettop(L) >= 1 then
  begin
    try
      line := Lua_ToString(L, 1);
      if lua_gettop(L) >= 2 then
        address := lua_toaddress(L, 2)
      else
        address := 0;

      if lua_gettop(L) >= 3 then
        pref := tassembler_preference(lua_tointeger(L, 3))
      else
        pref := apNone;

      if lua_gettop(L) >= 4 then
        skiprangecheck := lua_toboolean(L, 4)
      else
        skiprangecheck := False;

      if Assemble(line, address, r, pref, skiprangecheck) then
      begin
        create_byte_table_from_pointer(L, @r[0], length(r));
        exit(1);
      end
      else
      begin
        lua_pushnil(L);
        exit(1);
      end;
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
    lua_pushstring(L, 'invalid parameters');
    exit(2);
  end;

end;

function getPixel(L: PLua_State): integer; cdecl;
var
  t: TCanvas;
  parameters: integer;
  r: dword;
  x, y: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    x := lua_tointeger(L, -2);
    y := lua_tointeger(L, -1);
    lua_pop(L, 2);

    try
      t := TCanvas.Create;
      try
        t.Handle := getdc(0);
        r := t.Pixels[x, y];

        lua_pushinteger(L, r);
        Result := 1;

        ReleaseDC(0, t.handle);
      finally
        t.Free;
      end;
    except
    end;
  end else
    lua_pop(L, parameters);
end;

function getMousePos(L: PLua_State): integer; cdecl;
var
  t: TCanvas;
  parameters: integer;
  cp: Tpoint;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 0 then
  begin
    cp := mouse.CursorPos;
    lua_pushinteger(L, cp.x);
    lua_pushinteger(L, cp.y);
    Result := 2;
  end else
    lua_pop(L, parameters);
end;

function setMousePos(L: PLua_State): integer; cdecl;
var
  t: TCanvas;
  parameters: integer;
  cp: Tpoint;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    cp.x := lua_tointeger(L, -2);
    cp.y := lua_tointeger(L, -1);
    lua_pop(L, 2);

    mouse.CursorPos := cp;
  end else
    lua_pop(L, parameters);
end;

function create_table_entry(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  r: pointer;
begin
  lua_pop(L, lua_gettop(L));

  r := ce_create_table_entry;
  luaclass_new_class(L, r);
  Result := 1;
end;

function get_table_entry(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  description: pchar;
  r: pointer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    description := lua.lua_tostring(L, -1);

    lua_pop(L, parameters);

    r := ce_get_table_entry(description);
    if r <> nil then
    begin
      luaclass_new_class(L, r);
      Result := 1;
    end;
  end else
    lua_pop(L, parameters);
end;

function is_key_pressed(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  keyinput: pchar;
  key: integer;
  w: word;
  r: boolean;
begin
  Result := 0;
  r := False;
  key := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    if lua_isstring(L, -1) then
    begin
      keyinput := lua.lua_tostring(L, -1);
      if keyinput <> nil then
        key := Ord(keyinput[0]);
    end
    else

    if lua_isnumber(L, -1) then
      key := lua_tointeger(L, -1);

    lua_pop(L, parameters);

    if key <> 0 then
    begin
      {$IFDEF windows}
      if key>=VK_PAD_A then
      begin
        lua_pushboolean(L, HotkeyHandler.is_key_pressed(key));
        exit(1);
      end;
{$ENDIF}

      w := GetAsyncKeyState(key);
      r := (w and 1) = 1;

      if not r then
        r := ((w shr 15) and 1) = 1;

      lua_pushboolean(L, r);
      Result := 1;
    end;

  end else
    lua_pop(L, parameters);

end;

function lua_mouse_event(L: PLua_State): integer; cdecl;
var
  flags, x, y, Data: dword;
  extrainfo: ptruint;
  c: integer;
begin
  Result := 0;

  {$IFDEF windows}
  c:=lua_gettop(L);
  if c=0 then exit(0);

  flags:=lua_tointeger(L, 1);
  x:=lua_tointeger(L, 2);
  y:=lua_tointeger(L, 3);
  data:=lua_tointeger(L, 4);
  extrainfo:=lua_tointeger(L, 5);

  mouse_event(flags, x, y, data, extrainfo);
{$ENDIF}

end;

function keyDown(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  keyinput: pchar;
  key: integer;
  w: word;
  r: boolean;
begin
  Result := 0;
  {$IFDEF windows}
  r:=false;
  key:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    if lua_isstring(L,-1) then
    begin
      keyinput:=lua.lua_tostring(L,-1);
      if keyinput<>nil then
        key:=ord(keyinput[0]);
    end
    else
    if lua_isnumber(L,-1) then
      key:=lua_tointeger(L,-1);

    if key<>0 then
      keybd_event(key, 0,0,0);

  end;
  lua_pop(L, parameters);
{$ENDIF}
end;

function keyUp(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  keyinput: pchar;
  key: integer;
  w: word;
  r: boolean;
begin
  Result := 0;
  {$IFDEF windows}
  r:=false;
  key:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    if lua_isstring(L,-1) then
    begin
      keyinput:=lua.lua_tostring(L,-1);
      if keyinput<>nil then
        key:=ord(keyinput[0]);
    end
    else
    if lua_isnumber(L,-1) then
      key:=lua_tointeger(L,-1);

    if key<>0 then
      keybd_event(key, 0,KEYEVENTF_KEYUP,0);

  end;
  lua_pop(L, parameters);
{$ENDIF}
end;

function doKeyPress(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  keyinput: pchar;
  key: integer;
  w: word;
  r: boolean;
begin
  Result := 0;
  {$IFDEF windows}
  r:=false;
  key:=0;
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    if lua_isstring(L,1) then
    begin
      keyinput:=lua.lua_tostring(L,1);
      if keyinput<>nil then
        key:=ord(keyinput[0]);
    end
    else
    if lua_isnumber(L,1) then
      key:=lua_tointeger(L,1);

    if key<>0 then
    begin
      keybd_event(key, 0, 0, 0);
      windows.sleep(110);
      keybd_event(key, 0, KEYEVENTF_KEYUP, 0);
    end;

  end;
  lua_pop(L, parameters);
{$ENDIF}
end;

function get_process_id_from_process_name(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  pname: pchar;
  pid: dword;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    pname := lua.lua_tostring(L, -1);
    lua_pop(L, parameters);

    pid := ce_get_process_id_from_process_name(pname);
    if pid <> 0 then
    begin
      lua_pushinteger(L, pid);
      Result := 1;
    end;

  end else
    lua_pop(L, parameters);
end;

function openProcess(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  pname: pchar;
  pid: dword;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    if lua_isstring(L, 1) then
    begin
      pname := lua.lua_tostring(L, 1);
      pid := ce_get_process_id_from_process_name(pname);
    end
    else
      pid := lua_tointeger(L, 1);

    lua_pop(L, parameters);

    if pid <> 0 then
      ce_open_process(pid);

    if (ProcessHandle <> 0) and (processid = pid) then
    begin
      lua_pushboolean(L, True);
      Result := 1;
    end;

  end else
    lua_pop(L, parameters);
end;

function beep(L: PLua_state): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  SysUtils.Beep;
  Result := 0;
end;

function pause(L: PLua_state): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  ce_pause;
  Result := 0;
end;

function unpause(L: PLua_state): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  ce_unpause;
  Result := 0;
end;

function debugProcess(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  debuggerinterface: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
    debuggerinterface := lua_tointeger(L, -1)
  else
    debuggerinterface := 0;

  lua_pop(L, lua_gettop(L));

  ce_debug_process(debuggerinterface);
end;

function debug_get_current_debugger_interface(L: PLua_State): integer; cdecl;
begin

  if debuggerthread <> nil then
  begin
    {$IFDEF windows}
    if (current_debugger_interface is t_anormal_usermode_debugger_interface) then
      lua_pushinteger(L, 1);

    if (current_debugger_interface is t_kernel_debug_interface) then
      lua_pushinteger(L, 3);
{$ENDIF}

    {$ifdef darwin}
    lua_pushinteger(L, 4);
{$endif}

    if (current_debugger_interface is tgdb_server_debugger_interface) then
      lua_pushinteger(L, 5);

    Result := 1;
  end
  else
    Result := 0;
end;

function debug_get_breakpoint_list(L: Plua_State): integer; cdecl;
var
  al: TAddressArray;
  t: integer;
  i: integer;
begin
  Result := 0;
  if debuggerthread <> nil then
  begin
    debuggerthread.get_breakpoint_addresses(al);
    lua_newtable(L);
    t := lua_gettop(L);

    for i := 0 to length(al) - 1 do
    begin
      lua_pushinteger(L, i + 1);
      lua_pushinteger(L, al[i]);
      lua_settable(L, t);
    end;

    Result := 1;
  end;

end;

function lua_check_synchronize(L: Plua_State): integer; cdecl;
var
  timeout: integer = 0;
begin
  Result := 0;
  if lua_Gettop(L) > 0 then
    timeout := lua_tointeger(L, 1);

  CheckSynchronize(timeout);
end;

function lua_queue(L: Plua_State): integer; cdecl;
var
  lc: t_lua_caller;
  f: integer;
  routine: string;
begin
  Result := 0;
  lc := nil;
  if lua_isfunction(L, 1) then
  begin
    lua_pushvalue(L, 1);
    f := luaL_ref(L, LUA_REGISTRYINDEX);

    lc := t_lua_caller.Create;
    lc.luaroutineIndex := f;
  end
  else
  if lua_isstring(L, 1) then
  begin
    routine := lua_tostring(L, 1);
    lc := t_lua_caller.Create;
    lc.luaroutine := routine;
  end;

  if lc <> nil then
  begin
    lc.syncvm := l;
    if lua_gettop(L) >= 2 then
    begin
      lc.synchronizeparam := 2;
      lc.synchronizeparamcount := lua_gettop(l) - 1;
    end
    else
      lc.synchronizeparam := 0;

    tthread.ForceQueue(TThread.CurrentThread, lc.queue);

    Result := 0;
  end;
end;

function lua_get_current_thread_id(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, qword(GetCurrentThreadId));
  exit(1);
end;

function lua_synchronize(L: Plua_State): integer; cdecl;
var
  lc: t_lua_caller;
  f: integer;
  routine: string;
begin
  Result := 0;
  lc := nil;
  if lua_isfunction(L, 1) then
  begin
    lua_pushvalue(L, 1);
    f := luaL_ref(L, LUA_REGISTRYINDEX);

    lc := t_lua_caller.Create;
    lc.luaroutineIndex := f;
  end
  else
  if lua_isstring(L, 1) then
  begin
    routine := lua_tostring(L, 1);
    lc := t_lua_caller.Create;
    lc.luaroutine := routine;
  end;

  if lc <> nil then
  begin
    lc.syncvm := l;
    if lua_gettop(L) >= 2 then
    begin
      lc.synchronizeparam := 2;
      lc.synchronizeparamcount := lua_gettop(l) - 1;
    end
    else
      lc.synchronizeparam := 0;

    tthread.Synchronize(nil, lc.synchronize);

    Result := 1;
  end;
end;

function in_main_thread(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, MainThreadID = GetCurrentThreadId);
  Result := 1;
end;

function debug_is_debugging(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, debuggerthread <> nil);
  Result := 1;
end;

function debug_can_break(L: Plua_State): integer; cdecl;
var
  list: TAddressArray;
begin
  if debuggerthread <> nil then
  begin
    debuggerthread.get_breakpoint_addresses(list);

    lua_pushboolean(L, (length(list) > 0) or ((debuggerthread.CurrentThread <> nil) and
      (debuggerthread.CurrentThread.isHandled)));
  end
  else
    lua_pushboolean(L, False);

  Result := 1;
end;

function debug_is_broken(L: PLua_state): integer; cdecl;
var
  r: boolean;
begin
  r := (debuggerthread <> nil) and (debuggerthread.CurrentThread <> nil) and
    (debuggerthread.CurrentThread.isHandled);
  lua_pushboolean(L, r);
  Result := 1;
end;

function debug_is_stepping(L: PLua_state): integer; cdecl;
var
  r: boolean;
begin
  r := (debuggerthread <> nil) and (debuggerthread.CurrentThread <> nil) and
    (debuggerthread.CurrentThread.is_single_stepping);
  lua_pushboolean(L, r);
  Result := 1;
end;

function debug_set_breakpoint_for_thread(L: Plua_State): integer; cdecl;
var
  threadid: dword;
  parameters: integer;
  address: ptruint;
  size: integer;
  trigger: t_breakpoint_trigger;
  method: t_breakpoint_method;

  lc: t_lua_caller;

  bpe: t_breakpoint_event;
begin
  lc := nil;

  trigger := bpt_execute;
  Result := 0;
  size := 1;
  parameters := lua_gettop(L);
  if parameters = 0 then
    raise Exception.Create(rs_debugset_breakpoint_needs_at_least_an_address);

  threadid := lua_tointeger(L, 1);
  address := lua_toaddress(L, 2);

  if parameters >= 3 then
  begin
    if lua_isfunction(L, 3) then
    begin
      lua_pushvalue(L, 3);
      lc := t_lua_caller.Create;
      lc.luaroutineIndex := luaL_ref(L, LUA_REGISTRYINDEX);
    end
    else
    begin
      if lua_isnumber(L, 3) then
        size := lua_tointeger(L, 3)
      else
      begin
        lc := t_lua_caller.Create;
        lc.luaroutine := Lua_ToString(L, 3);
      end;
    end;
  end;

  method := prefered_breakpoint_method;

  if lc = nil then
  begin
    if parameters >= 4 then
      trigger := t_breakpoint_trigger(lua_tointeger(L, 4))
    else
      trigger := bpt_execute;

    if parameters >= 5 then
    begin
      if lua_isnumber(L, 5) then
      begin
        method := t_breakpoint_method(lua_tointeger(L, 5));
      end
      else
      begin
        if lua_isfunction(L, 5) then
        begin
          lua_pushvalue(L, 5);
          lc := t_lua_caller.Create;
          lc.luaroutineIndex := luaL_ref(L, LUA_REGISTRYINDEX);
        end
        else
        begin
          lc := t_lua_caller.Create;
          lc.luaroutine := Lua_ToString(L, 5);
        end;
      end;
    end;

    if lc = nil then
    begin
      if parameters >= 6 then
      begin
        if lua_isfunction(L, 6) then
        begin
          lua_pushvalue(L, 6);
          lc := t_lua_caller.Create;
          lc.luaroutineIndex := luaL_ref(L, LUA_REGISTRYINDEX);
        end
        else
        begin
          lc := t_lua_caller.Create;
          lc.luaroutine := Lua_ToString(L, 6);
        end;

      end;
    end;
  end;

  try
    if lc <> nil then
      bpe := t_breakpoint_event(lc.breakpoint_event)
    else
      bpe := nil;

    if startdebuggerifneeded(False) then
    begin
      case trigger of
        bpt_access: debuggerthread.set_on_access_breakpoint(address, size, method, threadid, bpe);
        bpt_write: debuggerthread.set_on_write_breakpoint(address, size, method, threadid, bpe);
        bpt_execute: debuggerthread.set_on_execute_breakpoint(address,
            method, False, threadid, bpe);
      end;

      memory_browser.hexview.update;
      memory_browser.disassemblerview.Update;
    end;

  except
  end;

  lua_pop(L, lua_gettop(L));
end;

function debug_set_breakpoint(L: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, 0);
  lua_insert(L, 1);
  Result := debug_set_breakpoint_for_thread(L);
end;

function debug_remove_breakpoint(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    address := lua_toaddress(L, 1);

    lua_pushboolean(L, ce_debug_remove_breakpoint(address));
    Result := 1;
  end;

  lua_pop(L, lua_gettop(L));
end;

function debug_break_thread(L: Plua_State): integer; cdecl;
var
  threadid: dword;
  threadlist: TList;
  i: integer;
begin
  Result := 0;

  if lua_gettop(L) > 0 then
  begin
    threadid := lua_tointeger(L, 1);
    if not startdebuggerifneeded(False) then exit;

    if debuggerthread <> nil then
    begin

      threadlist := debuggerthread.lock_threadlist;
      try
        for i := 0 to threadlist.Count - 1 do
        begin
          if t_debug_thread_handler(threadlist[i]).ThreadId = threadid then
          begin
            t_debug_thread_handler(threadlist[i]).break_thread;
            exit(0);
          end;
        end;
      finally
        debuggerthread.unlock_threadlist;
      end;
    end;

  end;

end;

function debug_continue_from_breakpoint(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  method: t_continue_option;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    method := t_continue_option(lua_tointeger(L, -1));
    ce_debug_continue_from_breakpoint(method);
  end;

  lua_pop(L, lua_gettop(L));
end;

function debug_add_thread_to_no_break_list(L: Plua_State): integer; cdecl;
begin
  Result := 1;
  if debuggerthread <> nil then
  begin
    current_debugger_interface.add_to_no_break_list(lua_tointeger(L, 1));
    lua_pushboolean(L, True);
  end
  else
    lua_pushboolean(L, False);
end;

function debug_remove_thread_from_no_break_list(L: Plua_State): integer; cdecl;
begin
  Result := 1;
  if debuggerthread <> nil then
  begin
    current_debugger_interface.remove_from_no_break_list(lua_tointeger(L, 1));
    lua_pushboolean(L, True);
  end
  else
    lua_pushboolean(L, False);
end;

var
  isclosing: boolean;

function close_ce(L: Plua_state): integer; cdecl;
var
  th: thandle;
  b: boolean;
begin
  if not isclosing then
  begin
    isclosing := True;

    ce_close_ce;

    {$ifdef windows}
    ExitProcess(0);
{$else}
    application.Terminate;
  {$endif}

  end;
  Result := 0;
end;

function hide_all_ce_windows(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  lua_pop(L, lua_gettop(L));

  ce_hide_all_ce_windows;
end;

function unhide_main_c_ewindow(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  lua_pop(L, lua_gettop(L));

  ce_unhide_main_c_ewindow;
end;

function createLabel(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  f, p: pointer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    f := lua_to_ce_user_data(L, -1);
    p := ce_create_label(f);

    lua_pop(L, lua_gettop(L));

    luaclass_new_class(L, p);
    Result := 1;
  end else
    lua_pop(L, lua_gettop(L));
end;

function messageDialog(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  message: string;
  title: string;
  dialogtype: TMsgDlgType;
  buttontype: integer;

  r: integer;

  i: integer;
  b: TMsgDlgButtons;

  dialogtypeindex: integer;
begin
  Result := 0;
  dialogtypeindex := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    title := '';

    if parameters >= 2 then
    begin
      if lua_type(L, 2) = LUA_TSTRING then
      begin
        if parameters >= 3 then
          dialogtypeindex := 3;

        title := Lua_ToString(L, 1);
        message := lua_tostring(L, 2);
      end
      else
      begin
        message := lua_tostring(L, 1);
        if parameters >= 2 then
          dialogtypeindex := 2;
      end;
    end
    else
      message := lua_tostring(L, 1);

    if dialogtypeindex = 0 then
      dialogtype := mtConfirmation
    else
      dialogtype := TMsgDlgType(lua_tointeger(L, dialogtypeindex));

    b := [];

    if dialogtypeindex > 0 then
    begin
      for i := dialogtypeindex + 1 to parameters do
      begin
        buttontype := lua_tointeger(L, i);
        case buttontype of
          0: b := b + [mbYes];
          1: b := b + [mbNo];
          2: b := b + [mbOK];
          3: b := b + [mbCancel];
          4: b := b + [mbAbort];
          5: b := b + [mbRetry];
          6: b := b + [mbIgnore];
          7: b := b + [mbAll];
          8: b := b + [mbNoToAll];
          9: b := b + [mbYesToAll];
          10: b := b + [mbHelp];
          11: b := b + [mbClose];
          else
            b := b + [mbYes];
        end;
      end;
    end;

    if b = [] then
      b := [mbOK];

    lua_pop(L, parameters);

    if title <> '' then
      r := messageDlg(title, message, dialogtype, b, 0)
    else
      r := messageDlg(message, dialogtype, b, 0);

    lua_pushinteger(L, r);
    Result := 1;

  end else
    lua_pop(L, parameters);
end;

function speedhack_get_speed(L: PLua_State): integer; cdecl;
begin
  lua_pushnumber(L, speedhack.getSpeed);
  Result := 1;
end;

function speedhack_set_speed(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  speed: single;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    speed := lua_tonumber(L, -1);
    ce_speedhack_set_speed(speed);
  end;
  lua_pop(L, parameters);
end;

function inject_dll(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  filename: string;
  skipsymbolwait: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    filename := lua_tostring(L, 1);
    try
      OutputDebugString('Lua: injectLibrary(' + filename + ')');

      if parameters > 1 then
        skipsymbolwait := lua_toboolean(L, 2)
      else
        skipsymbolwait := False;

      cefuncproc.inject_dll(filename, '');

      if not skipsymbolwait then
      begin
        symhandler.reinitialize;
        symhandler.wait_for_exports;
      end;

    except
      on e: Exception do
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L, e.Message);
        exit(2);
      end;
    end;

    Result := 1;
    lua_pushboolean(L, True);
  end;
end;

function get_auto_attach_list(L: Plua_State): integer; cdecl;
var
  f: pointer;
  parameters: integer;
  Visible: boolean;
begin
  Result := 1;
  lua_pop(L, lua_gettop(L));

  f := ce_get_auto_attach_list();
  luaclass_new_class(L, f);
  Result := 1;
end;

function generate_api_hook_script_lua(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  address: string;
  address_to: string;
  addresstogetnewcalladdress: string;
  ext: string = '';
  self: boolean = False;
  script: TStringList;
  enable, disable: TStringList;
begin
  address := '';
  address_to := '';
  addresstogetnewcalladdress := '';

  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 2 then
  begin
    address := lua_tostring(L, 1);
    address_to := lua_tostring(L, 2);

    if parameters >= 3 then
      addresstogetnewcalladdress := lua_tostring(L, 3);

    if parameters >= 4 then
      ext := lua_tostring(L, 4);

    if parameters >= 5 then
      self := lua_toboolean(L, 5);

    lua_pop(L, lua_gettop(L));

    script := TStringList.Create;
    enable := TStringList.Create;
    disable := TStringList.Create;
    try
      script.add('[enable]');
      script.add('');
      script.add('[disable]');
      script.add('');

      generate_api_hook_script(script, address, address_to, addresstogetnewcalladdress, ext, self);

      get_enable_or_disable_script(script, enable, True);
      get_enable_or_disable_script(script, disable, False);

      lua_pushstring(L, PChar(enable.Text));
      lua_pushstring(L, PChar(disable.Text));
      Result := 2;
    finally
      script.Free;
      enable.Free;
      disable.Free;
    end;
  end;

end;

function createProcess(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  path, params: string;
  debug: boolean;
  breakonentrypoint: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  path := '';
  params := '';
  debug := False;
  breakonentrypoint := False;

  if parameters > 0 then
    path := lua_tostring(L, 1);

  if parameters > 1 then
    params := lua_tostring(L, 2);

  if parameters > 2 then
    debug := lua_toboolean(L, 3);

  if parameters > 3 then
    breakonentrypoint := lua_toboolean(L, 4);

  if path <> '' then
    ce_create_process(PChar(path), PChar(params), debug, breakonentrypoint);

  lua_pop(L, lua_gettop(L));
end;

function aob_scan_module_unique(L: PLua_state): integer; cdecl;
var
  module: string;
  scanstring: string;
  protectionflags: string;
  alignmentparam: string;
  alignmenttype: t_fast_scan_method;
  list: TStringList;
  r: ptruint;
  parameters: integer;
begin
  parameters := lua_gettop(L);

  if parameters >= 2 then
  begin
    module := Lua_ToString(L, 1);
    scanstring := Lua_ToString(L, 2);
    if parameters >= 3 then
      protectionflags := Lua_ToString(L, 3)
    else
      protectionflags := '*X*W*C';

    if parameters >= 4 then
      alignmenttype := t_fast_scan_method(lua_tointeger(L, 4))
    else
      alignmenttype := fsm_not_aligned;

    if parameters >= 5 then
      alignmentparam := Lua_ToString(L, 5)
    else
      alignmentparam := '1';

    if scanstring = '' then
    begin
      lua_pushstring(L, 'Invalid parameter. Must be a string');
      lua_pushnil(L);
      Result := 2;
    end;

    r := findaob_in_module(module, scanstring, protectionflags, alignmenttype, alignmentparam, True);
    if r = 0 then
      lua_pushnil(L)
    else
      lua_pushinteger(L, r);

    Result := 1;
  end
  else
  begin
    lua_pushstring(L, 'Not enough parameters');
    lua_pushnil(L);
    Result := 2;
  end;
end;

function aob_scan_unique(L: PLua_state): integer; cdecl;
var
  scanstring: string;
  protectionflags: string;
  alignmentparam: string;
  alignmenttype: t_fast_scan_method;
  list: TStringList;
  r: ptruint;
  parameters: integer;
begin
  lua_pushstring(L, '');
  lua_insert(L, 1);

  exit(aob_scan_module_unique(L));
end;

function aob_scan(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  i, b: integer;
  scanstring: string;
  protectionflags: string;
  alignmentparam: string;
  alignmenttype: t_fast_scan_method;
  list: TStringList;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters = 0 then exit;

  protectionflags := '';
  alignmenttype := fsm_not_aligned;
  alignmentparam := '1';

  if (parameters >= 1) and (lua_isstring(L, 1)) then
  begin
    scanstring := Lua_ToString(L, 1);
    if parameters >= 2 then
      protectionflags := Lua_ToString(L, 2);

    if parameters >= 3 then
      alignmenttype := t_fast_scan_method(lua_tointeger(L, 3));

    if parameters >= 4 then
      alignmentparam := Lua_ToString(L, 4);

  end
  else
  begin
    scanstring := '';
    for i := -parameters to -1 do
    begin
      b := lua_tointeger(L, i);

      if (b > 255) then scanstring := scanstring + '* '
      else
      if b = 0 then
      begin
        if not lua_isnumber(L, i) then
          scanstring := scanstring + '* '
        else
          scanstring := scanstring + '00 ';
      end
      else
        scanstring := scanstring + inttohex(b, 2) + ' ';
    end;
  end;
  lua_pop(L, lua_gettop(L));

  list := TStringList.Create;
  if getaoblist(scanstring, list, protectionflags, alignmenttype, alignmentparam) then
  begin
    Result := 1;
    luaclass_new_class(L, list);
  end
  else
  begin
    list.Free;
  end;

end;

function get_opened_process_id(L: PLua_state): integer; cdecl;
begin
  lua_pushinteger(L, processid);
  Result := 1;
end;

function get_opened_process_handle(L: PLua_state): integer; cdecl;
begin
  lua_pushinteger(L, processhandle);
  Result := 1;
end;

function get_symbol_info(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  symbolname: string;
  mi: TModuleInfo;

  si: tce_symbol_info;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    symbolname := Lua_ToString(L, 1);
    lua_pop(L, lua_gettop(l));

    if symhandler.get_symbol_info(symbolname, si) then
    begin
      push_symbol(L, @si);
      Result := 1;
    end;
  end;
end;

function get_module_size(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  modulename: string;
  mi: TModuleInfo;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    modulename := Lua_ToString(L, 1);
    lua_pop(L, lua_gettop(l));

    if symhandler.getmodulebyname(modulename, mi) then
    begin
      lua_pushinteger(L, mi.basesize);
      Result := 1;
    end;
  end;
end;

function get_address_safe(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  s: string;

  local, shallow, e: boolean;
begin

  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    if lua_type(L, 1) = LUA_TNUMBER then
    begin
      lua_pushinteger(L, lua_tointeger(L, 1));
      exit(1);
    end;

    s := Lua_ToString(L, 1);

    if parameters >= 2 then
      local := lua_toboolean(L, 2)
    else
      local := False;

    if parameters >= 3 then
    begin
      shallow := lua_toboolean(L, 3);
    end
    else
      shallow := False;

    lua_pop(L, lua_gettop(l));

    try
      if not local then
        lua_pushinteger(L, symhandler.get_address_from_name(s, waitforsymbols, e, nil, shallow))
      else
        lua_pushinteger(L, selfsymhandler.get_address_from_name(s, waitforsymbols,
          e, nil, shallow));

      if e then
        Result := 0
      else
        Result := 1;
    except
      exit(0);
    end;

  end;
end;

function getAddress(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  s: string;

  local: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    if lua_type(L, 1) = LUA_TNUMBER then
    begin
      lua_pushinteger(L, lua_tointeger(L, 1));
      exit(1);
    end;

    s := Lua_ToString(L, 1);

    if parameters >= 2 then
      local := lua_toboolean(L, 2)
    else
      local := False;

    lua_pop(L, lua_gettop(l));

    try
      if not local then
        lua_pushinteger(L, symhandler.get_address_from_name_l(s, waitforsymbols))
      else
        lua_pushinteger(L, selfsymhandler.get_address_from_name_l(s, waitforsymbols));
    except
      on e: Exception do
      begin
        {$ifdef windows}
          {$ifdef cpu64}
            lua_pushstring(L,e.Message);
            lua_error(L);
          {$else}
            raise;
          {$endif}
{$else}
        lua_pushnil(L);
        lua_pushstring(L, e.message);
        exit(2);
  {$endif}
      end;

    end;

    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(l));
end;

function get_name_from_address(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  s: string;
  address: ptruint;
  modulenames: boolean = True;
  symbols: boolean = True;
  sections: boolean = False;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    address := lua_toaddress(L, 1);

    if (parameters >= 2) and (not lua_isnil(L, 2)) then modulenames := lua_toboolean(L, 2);
    if (parameters >= 3) and (not lua_isnil(L, 3)) then symbols := lua_toboolean(L, 3);
    if (parameters >= 4) and (not lua_isnil(L, 4)) then sections := lua_toboolean(L, 4);

    lua_pop(L, lua_gettop(l));

    lua_pushstring(L, symhandler.get_name_from_address(address, symbols, modulenames, sections));
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(l));
end;

function in_module(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  s: string;
  address: ptruint;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    address := lua_toaddress(L, 1);

    lua_pop(L, lua_gettop(l));

    lua_pushboolean(L, symhandler.in_module(address));
    Result := 1;
  end
  else
    lua_pop(L, lua_gettop(l));
end;

function in_system_module(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  s: string;
  address: ptruint;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    address := lua_toaddress(L, 1);

    lua_pop(L, lua_gettop(l));

    lua_pushboolean(L, symhandler.in_system_module(address));
    Result := 1;
  end;
end;

function get_common_module_list(L: PLua_state): integer; cdecl;
begin
  Result := 0;
  lua_pop(L, lua_gettop(l));

  luaclass_new_class(L, symhandler.get_common_module_list);
  Result := 1;
end;

function reinitialize_dot_net_symbolhandler(L: PLua_state): integer; cdecl;
var
  modulename: string;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
    modulename := Lua_ToString(L, 1)
  else
    modulename := '';

  symhandler.reinitialize_dot_net_symbols(modulename);
end;

function reinitialize_symbolhandler(L: PLua_state): integer; cdecl;
var
  wait_till_done: boolean;
begin
  outputdebugstring('lua: reinitializeSymbolhandler');
  if lua_gettop(L) >= 1 then
    wait_till_done := lua_toboolean(L, 1)
  else
    wait_till_done := True;

  lua_pop(L, lua_gettop(L));
  Result := 0;

  symhandler.reinitialize(True);

  if wait_till_done then
    symhandler.waitforsymbolsloaded;
end;

function wait_for_sections(L: PLua_state): integer; cdecl;
begin
  symhandler.wait_for_sections;
  Result := 0;
end;

function wait_for_exports(L: PLua_state): integer; cdecl;
begin
  symhandler.wait_for_exports;
  Result := 0;
end;

function wait_for_dot_net(L: PLua_state): integer; cdecl;
begin
  symhandler.wait_for_dot_net;
  Result := 0;
end;

function wait_for_pdb(L: PLua_state): integer; cdecl;
begin
  symhandler.wait_for_pdb;
  Result := 0;
end;

function search_pdb_while_loading(L: PLua_state): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
    symhandler.search_pdb_while_loading(lua_toboolean(L, 1));

  Result := 0;
end;

function reinitialize_self_symbolhandler(L: PLua_state): integer; cdecl;
var
  wait_till_done: boolean;
begin
  if lua_gettop(L) >= 1 then
    wait_till_done := lua_toboolean(L, 1)
  else
    wait_till_done := True;

  lua_pop(L, lua_gettop(L));
  Result := 0;

  selfsymhandler.reinitialize(True);

  if wait_till_done then
    selfsymhandler.waitforsymbolsloaded;
end;

function enum_modules(L: PLua_state): integer; cdecl;
var
  i: integer;
  ml: TStringList;
  tableindex: integer;
  entryindex: integer;

  ths: THandle;
  me32: TModuleEntry32;

  is64bitmodule: boolean;

  pid: integer;

  st: qword;
  tt: qword;
begin

  Result := 0;

  if lua_gettop(L) = 1 then
    pid := lua_tointeger(L, 1)
  else
    pid := processid;

  tt := GetTickCount64;
  st := GetTickCount64;
  ths := CreateToolhelp32Snapshot(TH32CS_SNAPMODULE or TH32CS_SNAPMODULE32, pid);
  if ths <> 0 then
  begin
    lua_newtable(L);
    tableindex := lua_gettop(L);

    me32.dwSize := sizeof(MODULEENTRY32);

    i := 1;
    st := GetTickCount64;
    if module32first(ths, me32) then
      repeat
        lua_newtable(L);
        entryindex := lua_gettop(L);

        lua_pushstring(L, 'Name');
        lua_pushstring(L, extractfilename(me32.szExePath));
        lua_settable(L, entryindex);

        lua_pushstring(L, 'Address');
        lua_pushinteger(L, ptruint(me32.modBaseAddr));
        lua_settable(L, entryindex);

        is64bitmodule := processhandler.is64Bit;

        {$ifdef windows}
      if (processhandler.is_network) or (not peinfo_is64bitfile(me32.szExePath, is64bitmodule)) then
        is64bitmodule:=processhandler.is64Bit;
{$endif}

        lua_pushstring(L, 'Is64Bit');
        lua_pushboolean(L, is64bitmodule);
        lua_settable(L, entryindex);

        lua_pushstring(L, 'PathToFile');
        lua_pushstring(L, me32.szExePath);
        lua_settable(L, entryindex);

        lua_pushinteger(L, i);
        lua_pushvalue(L, entryindex);
        lua_settable(L, tableindex);

        lua_pop(L, 1);

        Inc(i);
        st := GetTickCount64;
      until not Module32Next(ths, me32);

    lua_pushvalue(L, tableindex);
    Result := 1;

    closehandle(ths);

  end;

end;

function get_settings_form(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  lua_pop(L, lua_gettop(l));
  luaclass_new_class(l, form_settings);
end;

function get_memory_view_form(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  lua_pop(L, lua_gettop(l));
  luaclass_new_class(l, memory_browser);
end;

function get_main_form(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  lua_pop(L, lua_gettop(l));
  luaclass_new_class(l, mainform);
end;

function get_address_list(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  lua_pop(L, lua_gettop(l));
  luaclass_new_class(l, mainform.addresslist);
end;

function get_freeze_timer(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  lua_pop(L, lua_gettop(l));
  luaclass_new_class(l, mainform.freeze_timer);
end;

function get_update_timer(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  lua_pop(L, lua_gettop(l));
  luaclass_new_class(l, mainform.UpdateTimer);
end;

function set_global_key_poll_interval(L: PLua_state): integer; cdecl;
begin
  if lua_gettop(L) = 1 then
    hotkey_poll_interval := lua_tointeger(L, -1);

  Result := 0;
end;

function set_global_delay_between_hotkey_activation(L: PLua_state): integer; cdecl;
begin
  if lua_gettop(L) = 1 then
    hotkey_idletime := lua_tointeger(L, -1);

  Result := 0;
end;

function inherits_from_object(L: PLua_state): integer; cdecl;
var
  x: TObject;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    x := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(l));

    if x <> nil then
    begin
      Result := 1;
      lua_pushboolean(l, (x is TObject));
    end;

  end;
end;

function inherits_from_component(L: PLua_state): integer; cdecl;
var
  x: TObject;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    x := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(l));

    if x <> nil then
    begin
      Result := 1;
      lua_pushboolean(l, (x is TComponent));
    end;

  end;
end;

function inheritsFromControl(L: PLua_state): integer; cdecl;
var
  x: TObject;
  r: boolean;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    x := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(l));

    if x <> nil then
    begin
      Result := 1;
      r := x is TControl;
      lua_pushboolean(l, r);
    end;

  end;
end;

function inherits_from_win_control(L: PLua_state): integer; cdecl;
var
  x: TObject;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    x := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(l));

    if x <> nil then
    begin
      Result := 1;
      lua_pushboolean(l, (x is TWinControl));
    end;

  end;
end;

function create_toggle_box(L: Plua_State): integer; cdecl;
var
  toggle_box: tce_toggle_box;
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

  toggle_box := tce_toggle_box.Create(owner);
  if owner <> nil then
    toggle_box.Parent := owner;

  luaclass_new_class(L, toggle_box);
  Result := 1;
end;

function opendialog_execute(L: Plua_State): integer; cdecl;
var
  opendialog: TOpenDialog;
begin
  opendialog := luaclass_get_class_object(L);
  if opendialog.Execute then
    lua_pushnil(L)
  else
    lua_pushstring(L, opendialog.FileName);

  Result := 1;
end;

function create_open_dialog(L: Plua_State): integer; cdecl;
var
  o: TOpenDialog;
begin
  Result := 0;

  if lua_gettop(L) >= 1 then
    luaclass_new_class(L, TOpenDialog.Create(lua_to_ce_user_data(L, 1)))
  else
    luaclass_new_class(L, TOpenDialog.Create(nil), True);

  Result := 1;
end;

function create_save_dialog(L: Plua_State): integer; cdecl;
var
  o: TSaveDialog;
begin
  Result := 0;

  if lua_gettop(L) >= 1 then
    luaclass_new_class(L, TSaveDialog.Create(lua_to_ce_user_data(L, 1)))
  else
    luaclass_new_class(L, TSaveDialog.Create(nil));

  Result := 1;
end;

function create_select_directory_dialog(L: Plua_State): integer; cdecl;
var
  o: TSaveDialog;
begin
  Result := 0;

  if lua_gettop(L) >= 1 then
    luaclass_new_class(L, TSelectDirectoryDialog.Create(lua_to_ce_user_data(L, 1)))
  else
    luaclass_new_class(L, TSelectDirectoryDialog.Create(nil));

  Result := 1;
end;

function create_memory_stream(L: Plua_State): integer; cdecl;
begin
  luaclass_new_class(L, TMemoryStream.Create);
  Result := 1;
end;

function create_file_stream(L: Plua_State): integer; cdecl;
var
  filename: string;
  mode: word;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    filename := lua_tostring(L, 1);
    if lua_gettop(L) >= 2 then
      mode := lua_tointeger(L, 2)
    else
    begin
      if FileExists(filename) then
        mode := fmOpenReadWrite or fmShareDenyNone
      else
        mode := fmCreate;
    end;

    try
      luaclass_new_class(L, TFileStream.Create(filename, mode));
      Result := 1;
    except
      on e: Exception do
      begin
        lua_pushnil(L);
        lua_pushstring(L, e.Message);
        Result := 2;
      end;
    end;

  end;
end;

function create_string_stream(L: Plua_State): integer; cdecl;
var
  s: pchar;
  sl: size_t = 0;
  ss: TStringStream;
begin
  if lua_gettop(L) > 0 then
    s := lua_tolstring(L, 1, @sl)
  else
    s := nil;

  ss := TStringStream.Create(''
    {$if FPC_FULLVERSION>=030200}
    , TEncoding.Default, False
  {$endif}
    );
  if (s <> nil) and (sl > 0) then
  begin
    ss.WriteBuffer(s^, sl);
    ss.position := 0;
  end;

  luaclass_new_class(L, ss);

  Result := 1;
end;

function read_region_from_file(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  filename: string;
  address: ptruint;
  size: integer;
  x: PtrUInt;
  buf: pointer;
  f: tmemorystream;
begin
  Result := 0;
  x := 0;
  f := nil;

  parameters := lua_gettop(L);
  if (parameters = 2) then
  begin
    filename := Lua_ToString(L, 1);
    address := lua_toaddress(L, 2);

    lua_pop(L, lua_gettop(L));

    f := tmemorystream.Create;
    try
      f.LoadFromFile(filename);
      writeprocessmemory(processhandle, pointer(address), f.memory, f.size, x);

    finally
      FreeAndNil(f);
    end;

    Result := 1;
    lua_pushinteger(L, x);
  end else
    lua_pop(L, lua_gettop(L));
end;

function write_region_to_file(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  filename: string;
  address: ptruint;
  size: integer;
  x: PtrUInt;
  buf: pointer;
  f: tfilestream;
begin
  Result := 0;
  x := 0;
  f := nil;

  parameters := lua_gettop(L);
  if (parameters = 3) then
  begin
    filename := Lua_ToString(L, -3);
    address := lua_toaddress(L, -2);

    size := lua_tointeger(L, -1);
    lua_pop(L, lua_gettop(L));

    getmem(buf, size);
    try

      readprocessmemory(processhandle, pointer(address), buf, size, x);

      f := tfilestream.Create(filename, fmCreate);
      f.WriteBuffer(buf^, x);

    finally
      if f <> nil then
        FreeAndNil(f);

      freememandnil(buf);
    end;

    Result := 1;
    lua_pushinteger(L, x);
  end else
    lua_pop(L, lua_gettop(L));
end;

function register_symbol(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  symbolname: string;
  address: string;
  do_not_save: boolean;
begin
  Result := 1;

  parameters := lua_gettop(L);
  if (parameters >= 2) then
  begin
    symbolname := Lua_ToString(L, 1);
    if lua_isstring(L, 2) then
      address := lua_tostring(L, 2)
    else
      address := IntToHex(lua_tointeger(L, 2), 1);

    do_not_save := (parameters >= 3) and (lua_toboolean(L, 3));

    try
      symhandler.delete_userdefined_symbol(symbolname);
      symhandler.add_userdefined_symbol(address, symbolname, do_not_save);
      lua_pushboolean(L, True);
    except
      on e: Exception do
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L, e.message);
        Result := 2;
      end;
    end;
  end;
end;

function unregister_symbol(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  symbolname: string;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if (parameters = 1) then
  begin
    symbolname := Lua_ToString(L, 1);
    symhandler.delete_userdefined_symbol(symbolname);
  end;

  lua_pop(L, lua_gettop(L));
end;

function reset_lua_state(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  lua_pop(L, lua_gettop(L));
  initialize_lua;
end;

function reload_settings_from_registry(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  load_settings_from_registry;
end;

function create_mem_scan(L: Plua_State): integer; cdecl;
var
  progressbar: TCustomProgressbar;
  memscan: t_mem_scan;
  parameters: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
    progressbar := lua_to_ce_user_data(L, -1)
  else
    progressbar := nil;

  lua_pop(L, lua_gettop(L));

  if (progressbar <> nil) and (progressbar is TCustomProgressBar = False) then
    raise Exception.Create(rs_create_mem_scan_needs_a_progressbar_or_nil +
      progressbar.ClassName + rs_is_not_a_progressbar);

  memscan := t_mem_scan.Create(progressbar);

  luaclass_new_class(L, memscan);
  Result := 1;
end;

function get_current_memscan(L: Plua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));

  luaclass_new_class(L, mainform.memscan);
  Result := 1;
end;

function support_debloat_engine(L: Plua_State): integer; cdecl;
var
  parameters: integer;
  attachwindow: TCustomForm;
  has_close_button: boolean;
  Width: integer;
  Height: integer;
  position: integer;
  yoururl: string;
  extraparameters: string;
  percentageshown: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 5 then
  begin
    attachwindow := lua_to_ce_user_data(L, 1);
    has_close_button := lua_toboolean(L, 2);
    Width := lua_tointeger(L, 3);
    Height := lua_tointeger(L, 4);
    position := lua_tointeger(L, 5);

    if parameters >= 6 then
      yoururl := Lua_ToString(L, 6)
    else
      yoururl := '';

    if parameters >= 7 then
      extraparameters := Lua_ToString(L, 7)
    else
      extraparameters := '';

    if parameters >= 8 then
      percentageshown := lua_tointeger(L, 8)
    else
      percentageshown := 0;

    lua_pop(L, lua_gettop(L));

    if adwindow = nil then
      adwindow := tad_window.Create2(Application, has_close_button);

    adwindow.clientWidth := Width;
    adwindow.clientheight := Height;
    adwindow.Show;
    adwindow.attach_to_form(attachwindow);
    case position of
      0: adwindow.setPosition(akTop);
      1: adwindow.setPosition(akRight);
      2: adwindow.setPosition(akBottom);
      3: adwindow.setPosition(akLeft);
    end;

    adwindow.setUserUrl(yoururl);
    adwindow.set_user_percentage(percentageshown);
    adwindow.optional := extraparameters;

    adwindow.load_ad_now;

  end else
    lua_pop(L, lua_gettop(L));
end;

function fuck_debloat_engine(L: Plua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  if adwindow <> nil then
    adWindow.Visible := False;

  Result := 0;
end;

function dbk_initialize(L: Plua_State): integer; cdecl;
var
  state, x: BOOL;
  reason: string;
begin
  Result := 0;
  {$IFDEF windows}
  if not isDriverLoaded(nil) then
  begin
    reason:='A lua script wants to load the driver. Reason:';
    if lua_gettop(L)>=1 then
      reason:=Lua_ToString(L,1)
    else
      reason:='No reason';

    LoadDBK32;
    state:=isDriverLoaded(@x);
    lua_pushboolean(L, state);
    if state then
      lua_pushinteger(L, hdevice)
    else
      lua_pushnil(L);

    result:=2;
  end
  else
  begin
    lua_pushboolean(L,true);
    result:=1;
  end;
{$ENDIF}

end;

function dbk_use_kernelmode_open_process(L: Plua_State): integer; cdecl;
begin
  {$IFDEF windows}
  use_dbk_open_process;
{$ENDIF}
  Result := 0;
end;

function dbk_use_kernelmode_process_memory_access(L: Plua_State): integer; cdecl;
begin
  {$IFDEF windows}
  use_dbk_read_write_memory;
{$ENDIF}
  Result := 0;
end;

function dbk_use_kernelmode_query_memory_regions(L: Plua_State): integer; cdecl;
begin
  {$IFDEF windows}
  use_dbk_query_memory_region;
{$ENDIF}
  Result := 0;
end;

function dbk_use_physical_memory_access(L: Plua_State): integer; cdecl;
begin
  {$IFDEF windows}
  if deengvm_version<>0 then
    dbk_physical_memory_deengvm
  else
    dbk_physical_memory;

  MainForm.ProcessLabel.Caption:=str_physical_memory;
{$ENDIF}
  Result := 0;
end;

function dbk_set_safer_physical_memory_scanning(L: Plua_State): integer; cdecl;
begin
  {$IFDEF windows}
  saferQueryPhysicalMemory:=lua_toboolean(L,1);
{$ENDIF}
  Result := 0;
end;

function lua_dbk_readphysicalmemory(L: PLua_state): integer; cdecl;
var
  PhysicalAddress: qword;
  buffer: pointer;
  size: integer;
  i: integer;
  br: ptruint;
begin
  Result := 0;

  {$IFDEF windows}
  if lua_gettop(L)<2 then raise exception.create('not all parameters given');
  PhysicalAddress:=lua_tointeger(L,1);
  size:=lua_tointeger(L,2);
  getmem(buffer,size);

  br:=0;
  ReadPhysicalMemory(qword(-1),pointer(PhysicalAddress), buffer, size, br);
  if size=br then
  begin
    create_byte_table_from_pointer(L, buffer,size);
    freemem(buffer);
    exit(1);
  end
  else
  begin
    freemem(buffer);
    exit(0);
  end;
{$ENDIF}
end;

function lua_dbk_writephysicalmemory(L: PLua_state): integer; cdecl;
var
  PhysicalAddress: qword;
  buffer: pointer;
  size: integer;
  i: integer;
  bw: ptruint;
begin
  Result := 0;

  {$IFDEF windows}
  if lua_gettop(L)<2 then raise exception.create('not all parameters given');
  PhysicalAddress:=lua_tointeger(L,1);
  if not lua_istable(L,2) then raise exception.create('2nd parameter needs to be a bytetable');
  size:=lua_objlen(L, 2);
  getmem(buffer,size);
  read_bytes_from_table(L,2,buffer,size);

  bw:=0;
  WritePhysicalMemory(qword(-1),pointer(PhysicalAddress), buffer, size, bw);
  if size=bw then
    lua_pushboolean(L,true)
  else
    lua_pushboolean(L,false);

  freemem(buffer);

  exit(1);
{$ENDIF}

end;

function dbk_get_pe_process(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  pid: dword;
begin
  Result := 0;
  {$IFDEF windows}
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    pid:=lua_tointeger(L,-1);

    lua_pushinteger(L, GetPEProcess(pid));
    result:=1;
  end else lua_pop(L, parameters);
{$ENDIF}
end;

function dbk_get_pe_thread(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  pid: dword;
begin
  Result := 0;
  {$IFDEF windows}
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    pid:=lua_tointeger(L,-1);

    lua_pushinteger(L, GetPEThread(pid));
    result:=1;
  end else lua_pop(L, parameters);
{$ENDIF}
end;

function dbk_execute_kernel_memory(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
  parameter: ptruint;
begin
  Result := 0;
  {$IFDEF windows}
  parameters:=lua_gettop(L);
  if parameters>=1 then
  begin
    address:=lua_toaddress(L,-parameters);

    if parameters>=2 then
    begin
      if lua_isstring(L, -parameters+1) then
        parameter:=symhandler.get_address_from_name_l(Lua_ToString(L,-parameters+1), waitforsymbols)
      else
        parameter:=lua_tointeger(L, -parameters+1);
    end
    else
      parameter:=0;

    lua_pop(L, parameters);

    executeKernelCode(address,parameter);

    result:=0;
  end else lua_pop(L, parameters);
{$ENDIF}
end;

function dbk_writes_ignore_write_protection(L: PLua_State): integer; cdecl;
var
  state: boolean;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=1 then
  begin
    state:=lua_toboolean(L, 1);
    lua_pushboolean(L, KernelWritesIgnoreWriteProtection(state));
    result:=1;
  end;
{$ENDIF}
end;

function lua_get_physical_address_cr3(L: PLua_State): integer; cdecl;
var
  CR3: QWORD;
  VirtualAddress: QWORD;
  PhysicalAddress: QWORD;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=2 then
  begin
    CR3:=lua_tointeger(L,1);
    VirtualAddress:=lua_tointeger(L,2);
    if VirtualToPhysicalCR3(CR3, VirtualAddress, PhysicalAddress) then
    begin
      lua_pushinteger(L, PhysicalAddress);
      result:=1;
    end;
  end;
{$ENDIF}
end;

function lua_read_process_memory_cr3(L: PLua_State): integer; cdecl;
var
  CR3: QWORD;
  Address: QWORD;
  Size: integer;
  x: ptruint;
  buf: pointer;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=3 then
  begin
    CR3:=lua_tointeger(L,1);
    Address:=lua_tointeger(L,2);
    Size:=lua_tointeger(L,3);

    getmem(buf, size);
    x:=0;
    ReadProcessMemoryCR3(cr3, pointer(address), buf, size, x);
    if x>0 then
    begin
      create_byte_table_from_pointer(L, buf, x);
      result:=1;
      freememandnil(buf);
    end;
  end;
{$ENDIF}
end;

function lua_write_process_memory_cr3(L: PLua_State): integer; cdecl;
var
  CR3: QWORD;
  Address: QWORD;
  size: integer;
  buf: pointer;
  x: ptruint;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=3 then
  begin
    CR3:=lua_tointeger(L,1);
    Address:=lua_tointeger(L,2);
    if lua_istable(L,3) then
    begin
      size:=lua_objlen(L, 3);
      getmem(buf,size);
      read_bytes_from_table(L, 3, buf, size);

      x:=0;
      write_process_memory_cr3(cr3, pointer(Address), buf, size, x);
      freememandnil(buf);

      if (x>0) then
      begin
        lua_pushboolean(L,true);
        exit(1);
      end;
    end;
  end;

  lua_pushboolean(L, false);
  result:=1;
{$ENDIF}
end;

function dbk_get_physical_address(L: PLua_State): integer; cdecl;
var
  address: ptruint;
  pa: qword;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=1 then
  begin
    address:=lua_toaddress(L,1);

    if GetPhysicalAddress(processhandle, pointer(address), pa) then
    begin
      lua_pushinteger(L, pa);
      result:=1;
    end;
  end;
{$ENDIF}
end;

function dbk_get_cr0(L: PLua_state): integer; cdecl;
begin
  Result := 0;
  {$IFDEF windows}
  lua_pushinteger(L, getcr0);
  result:=1;
{$ENDIF}
end;

function dbk_get_cr3(L: PLua_state): integer; cdecl;
var
  cr3: qword;
begin
  Result := 0;
  {$IFDEF windows}
  if GetCR3(processhandle, cr3) then
    lua_pushinteger(L, cr3)
  else
    lua_pushnil(L);

  result:=1;
{$ENDIF}
end;

function dbk_get_cr4(L: PLua_state): integer; cdecl;
begin
  Result := 0;
  {$IFDEF windows}
  lua_pushinteger(L, getcr4);
  result:=1;
{$ENDIF}
end;

function deengvm_get_cr0(L: PLua_state): integer; cdecl;
begin
  Result := 0;
  {$IFDEF windows}
  lua_pushinteger(L, deengvm_getRealCR0);
  result:=1;
{$ENDIF}
end;

function deengvm_get_cr3(L: PLua_state): integer; cdecl;
begin
  Result := 0;
  {$IFDEF windows}
  lua_pushinteger(L, deengvm_getRealCR3);
  result:=1;
{$ENDIF}
end;

function deengvm_get_cr4(L: PLua_state): integer; cdecl;
begin
  lua_pushinteger(L, deengvm_getRealCR4);
  Result := 1;
end;

function lua_dbk_test(L: PLua_state): integer; cdecl;
begin
  Result := 0;
  {$IFDEF windows}
  dbk_test;
{$ENDIF}
end;

function lua_deengvm_jtagbp(L: PLua_state): integer; cdecl;
begin
  lua_pushboolean(L, deengvm_jtagbp);
  Result := 1;
end;

function lua_deengvm_read_msr(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  msr: dword;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    msr := lua_tointeger(L, 1);
    lua_pushinteger(L, deengvm_readMSR(msr));
    Result := 1;
  end;
end;

function lua_deengvm_write_msr(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  msr: dword;
  msrvalue: qword;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    msr := lua_tointeger(L, 1);
    msrvalue := lua_tointeger(L, 2);
    deengvm_writeMSR(msr, msrvalue);
  end;

  lua_pop(L, parameters);
end;

function lua_deengvm_writephysicalmemory(L: PLua_state): integer; cdecl;
var
  PhysicalAddress: qword;
  buffer: pointer;
  size: integer;
  i: integer;
begin
  if lua_gettop(L) < 2 then raise Exception.Create('not all parameters given');
  PhysicalAddress := lua_tointeger(L, 1);
  if not lua_istable(L, 2) then raise Exception.Create('2nd parameter needs to be a bytetable');
  size := lua_objlen(L, 2);
  getmem(buffer, size);
  read_bytes_from_table(L, 2, buffer, size);

  i := deengvm_write_physical_memory(PhysicalAddress, buffer, size);
  if size = i then
    lua_pushboolean(L, True)
  else
    lua_pushboolean(L, False);

  freemem(buffer);

  exit(1);

end;

function lua_deengvm_readphysicalmemory(L: PLua_state): integer; cdecl;
var
  PhysicalAddress: qword;
  buffer: pointer;
  size: integer;
  i: integer;
begin
  if lua_gettop(L) < 2 then raise Exception.Create('not all parameters given');
  PhysicalAddress := lua_tointeger(L, 1);
  size := lua_tointeger(L, 2);
  getmem(buffer, size);

  i := deengvm_read_physical_memory(PhysicalAddress, buffer, size);
  if size = i then
  begin
    create_byte_table_from_pointer(L, buffer, size);
    freemem(buffer);
    exit(1);
  end
  else
  begin
    freemem(buffer);
    raise Exception.Create('not all memory read');
  end;
end;

function lua_deengvm_psod(L: PLua_state): integer; cdecl;
begin
  deengvm_psod;
  Result := 1;
  lua_pushstring(L, 'WTF');
end;

function lua_deengvm_get_nm_icount(L: PLua_state): integer; cdecl;
begin
  lua_pushinteger(L, deengvm_getNMIcount);
  Result := 1;
end;

function lua_deengvm_debug_set_spinlock_timeout(L: PLua_state): integer; cdecl;
var
  timeout: qword;
begin
  timeout := lua_tointeger(L, 1);
  deengvm_debug_setSpinlockTimeout(timeout);
  Result := 0;
end;

function lua_deengvm_get_statistics(L: PLua_state): integer; cdecl;
var
  stats: TDEENGVMStatistics;
  i: integer;
  Count: qword;
begin
  Result := 0;
  Count := deengvm_get_statistics(stats);

  lua_newtable(L);
  lua_pushstring(L, 'Local');
  lua_newtable(L);
  for i := 0 to 55 do
  begin
    lua_pushinteger(L, i);
    lua_pushinteger(L, stats.eventCountersCurrentCPU[i]);
    lua_settable(L, -3);
  end;
  lua_settable(L, -3);

  lua_pushstring(L, 'Global');
  lua_newtable(L);
  for i := 0 to 55 do
  begin
    lua_pushinteger(L, i);
    lua_pushinteger(L, stats.eventCountersAllCPUS[i]);
    lua_settable(L, -3);
  end;
  lua_settable(L, -3);

  lua_pushinteger(L, Count);
  Result := 2;

end;

function lua_deengvm_watch_writes(L: PLua_state): integer; cdecl;
var
  physicalAddress: qword = 0;
  size: integer;
  options: DWORD;
  MaxEntryCount: integer;

  top: integer;

  usermodeLoop: qword = 0;
  kernelmodeLoop: qword = 0;
begin
  top := lua_gettop(L);
  if top >= 1 then
    physicalAddress := lua_tointeger(L, 1)
  else
  begin
    lua_pushstring(L, 'deengvm_watch_writes needs a physical address');
    lua_error(L);
  end;

  if top >= 2 then
    size := lua_tointeger(L, 2)
  else
    size := 4;

  if top >= 3 then
    options := lua_tointeger(L, 3)
  else
    options := 0;

  if top >= 4 then
    MaxEntryCount := lua_tointeger(L, 4)
  else
    MaxEntryCount := 16;

  if (options and EPTO_DEENGVMBP) = EPTO_DEENGVMBP then
  begin
    if top >= 5 then
      usermodeloop := lua_tointeger(L, 5)
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'option DEENGVMBP needs a usermode loop address');
      exit(2);
    end;

    if top >= 6 then
      kernelmodeLoop := lua_tointeger(L, 6);
  end;

  lua_pushinteger(L, deengvm_watch_writes(physicalAddress, Size, Options,
    MaxEntryCount, UserModeLoop, kernelmodeloop));
  Result := 1;
end;

function lua_deengvm_watch_reads(L: PLua_state): integer; cdecl;
var
  physicalAddress: qword = 0;
  size: integer;
  options: DWORD;
  MaxEntryCount: integer;
  usermode: qword;
  top: integer;

  usermodeLoop: qword = 0;
  kernelmodeLoop: qword = 0;
begin
  top := lua_gettop(L);
  if top >= 1 then
    physicalAddress := lua_tointeger(L, 1)
  else
  begin
    lua_pushstring(L, 'deengvm_watch_reads needs a physical address');
    lua_error(L);
  end;

  if top >= 2 then
    size := lua_tointeger(L, 2)
  else
    size := 4;

  if top >= 3 then
    options := lua_tointeger(L, 3)
  else
    options := 0;

  if top >= 4 then
    MaxEntryCount := lua_tointeger(L, 4)
  else
    MaxEntryCount := 16;

  if (options and EPTO_DEENGVMBP) = EPTO_DEENGVMBP then
  begin
    if top >= 5 then
      usermodeloop := lua_tointeger(L, 5)
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'option DEENGVMBP needs a usermode loop address');
      exit(2);
    end;

    if top >= 6 then
      kernelmodeLoop := lua_tointeger(L, 6);
  end;

  lua_pushinteger(L, deengvm_watch_reads(physicalAddress, Size, Options,
    MaxEntryCount, usermodeLoop, kernelmodeloop));
  Result := 1;
end;

function lua_deengvm_watch_executes(L: PLua_state): integer; cdecl;
var
  physicalAddress: qword = 0;
  size: integer;
  options: DWORD;
  MaxEntryCount: integer;

  top: integer;

  usermodeLoop: qword = 0;
  kernelmodeLoop: qword = 0;
begin
  top := lua_gettop(L);
  if top >= 1 then
    physicalAddress := lua_tointeger(L, 1)
  else
  begin
    lua_pushstring(L, 'deengvm_watch_reads needs a physical address');
    lua_error(L);
  end;

  if top >= 2 then
    size := lua_tointeger(L, 2)
  else
    size := 4;

  if top >= 3 then
    options := lua_tointeger(L, 3)
  else
    options := 0;

  if top >= 4 then
    MaxEntryCount := lua_tointeger(L, 4)
  else
    MaxEntryCount := 16;

  if (options and EPTO_DEENGVMBP) = EPTO_DEENGVMBP then
  begin
    if top >= 5 then
      usermodeloop := lua_tointeger(L, 5)
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'option DEENGVMBP needs a usermode loop address');
      exit(2);
    end;

    if top >= 6 then
      kernelmodeLoop := lua_tointeger(L, 6);
  end;

  lua_pushinteger(L, deengvm_watch_executes(physicalAddress, Size, Options,
    MaxEntryCount, usermodeloop, kernelmodeloop));
  Result := 1;
end;

procedure lua_push_watch_basic_fields(L: PLua_state; pbasic: PPageEventBasic; index: integer);
begin
  lua_pushstring(L, 'VirtualAddress');
  lua_pushinteger(L, pbasic^.VirtualAddress);
  lua_settable(L, index);

  lua_pushstring(L, 'PhysicalAddress');
  lua_pushinteger(L, pbasic^.PhysicalAddress);
  lua_settable(L, index);

  lua_pushstring(L, 'CR3');
  lua_pushinteger(L, pbasic^.CR3);
  lua_settable(L, index);

  lua_pushstring(L, 'FSBASE');
  lua_pushinteger(L, pbasic^.FSBASE);
  lua_settable(L, index);

  lua_pushstring(L, 'GSBASE');
  lua_pushinteger(L, pbasic^.GSBASE);
  lua_settable(L, index);

  lua_pushstring(L, 'GSBASE_KERNEL');
  lua_pushinteger(L, pbasic^.GSBASE_KERNEL);
  lua_settable(L, index);

  lua_pushstring(L, 'FLAGS');
  lua_pushinteger(L, pbasic^.FLAGS);
  lua_settable(L, index);

  lua_pushstring(L, 'RAX');
  lua_pushinteger(L, pbasic^.RAX);
  lua_settable(L, index);

  lua_pushstring(L, 'RBX');
  lua_pushinteger(L, pbasic^.RBX);
  lua_settable(L, index);

  lua_pushstring(L, 'RCX');
  lua_pushinteger(L, pbasic^.RCX);
  lua_settable(L, index);

  lua_pushstring(L, 'RDX');
  lua_pushinteger(L, pbasic^.RDX);
  lua_settable(L, index);

  lua_pushstring(L, 'RSI');
  lua_pushinteger(L, pbasic^.RSI);
  lua_settable(L, index);

  lua_pushstring(L, 'RDI');
  lua_pushinteger(L, pbasic^.RDI);
  lua_settable(L, index);

  lua_pushstring(L, 'R8');
  lua_pushinteger(L, pbasic^.R8);
  lua_settable(L, index);

  lua_pushstring(L, 'R9');
  lua_pushinteger(L, pbasic^.R9);
  lua_settable(L, index);

  lua_pushstring(L, 'R10');
  lua_pushinteger(L, pbasic^.R10);
  lua_settable(L, index);

  lua_pushstring(L, 'R11');
  lua_pushinteger(L, pbasic^.R11);
  lua_settable(L, index);

  lua_pushstring(L, 'R12');
  lua_pushinteger(L, pbasic^.R12);
  lua_settable(L, index);

  lua_pushstring(L, 'R13');
  lua_pushinteger(L, pbasic^.R13);
  lua_settable(L, index);

  lua_pushstring(L, 'R14');
  lua_pushinteger(L, pbasic^.R14);
  lua_settable(L, index);

  lua_pushstring(L, 'R15');
  lua_pushinteger(L, pbasic^.R15);
  lua_settable(L, index);

  lua_pushstring(L, 'RBP');
  lua_pushinteger(L, pbasic^.RBP);
  lua_settable(L, index);

  lua_pushstring(L, 'RSP');
  lua_pushinteger(L, pbasic^.RSP);
  lua_settable(L, index);

  lua_pushstring(L, 'RIP');
  lua_pushinteger(L, pbasic^.RIP);
  lua_settable(L, index);

  lua_pushstring(L, 'DR0');
  lua_pushinteger(L, pbasic^.DR0);
  lua_settable(L, index);

  lua_pushstring(L, 'DR1');
  lua_pushinteger(L, pbasic^.DR1);
  lua_settable(L, index);

  lua_pushstring(L, 'DR2');
  lua_pushinteger(L, pbasic^.DR2);
  lua_settable(L, index);

  lua_pushstring(L, 'DR3');
  lua_pushinteger(L, pbasic^.DR3);
  lua_settable(L, index);

  lua_pushstring(L, 'DR6');
  lua_pushinteger(L, pbasic^.DR6);
  lua_settable(L, index);

  lua_pushstring(L, 'DR7');
  lua_pushinteger(L, pbasic^.DR7);
  lua_settable(L, index);

  lua_pushstring(L, 'CS');
  lua_pushinteger(L, pbasic^.CS);
  lua_settable(L, index);

  lua_pushstring(L, 'DS');
  lua_pushinteger(L, pbasic^.DS);
  lua_settable(L, index);

  lua_pushstring(L, 'ES');
  lua_pushinteger(L, pbasic^.ES);
  lua_settable(L, index);

  lua_pushstring(L, 'SS');
  lua_pushinteger(L, pbasic^.SS);
  lua_settable(L, index);

  lua_pushstring(L, 'FS');
  lua_pushinteger(L, pbasic^.FS);
  lua_settable(L, index);

  lua_pushstring(L, 'GS');
  lua_pushinteger(L, pbasic^.GS);
  lua_settable(L, index);

  lua_pushstring(L, 'Count');
  lua_pushinteger(L, pbasic^.Count);
  lua_settable(L, index);
end;

procedure lua_push_watch_fxsave_fields(L: PLua_state; fpudata: PFXSAVE64; index: integer);
var
  index2: integer;
begin
  lua_pushstring(L, 'FXSAVE64');
  lua_createtable(L, 0, 32);
  index2 := lua_gettop(L);

  lua_pushstring(L, 'FCW');
  lua_pushinteger(L, fpudata^.FCW);
  lua_settable(L, index2);

  lua_pushstring(L, 'FSW');
  lua_pushinteger(L, fpudata^.FSW);
  lua_settable(L, index2);

  lua_pushstring(L, 'FTW');
  lua_pushinteger(L, fpudata^.FTW);
  lua_settable(L, index2);

  lua_pushstring(L, 'FOP');
  lua_pushinteger(L, fpudata^.FOP);
  lua_settable(L, index2);

  lua_pushstring(L, 'IP');
  lua_pushinteger(L, fpudata^.FPU_IP);
  lua_settable(L, index2);

  lua_pushstring(L, 'DP');
  lua_pushinteger(L, fpudata^.FPU_DP);
  lua_settable(L, index2);

  lua_pushstring(L, 'MXCSR');
  lua_pushinteger(L, fpudata^.MXCSR);
  lua_settable(L, index2);

  lua_pushstring(L, 'MXCSR_MASK');
  lua_pushinteger(L, fpudata^.MXCSR_MASK);
  lua_settable(L, index2);

  lua_pushstring(L, 'FP_MM0');
  create_byte_table_from_pointer(L, @fpudata.FP_MM0, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'FP_MM1');
  create_byte_table_from_pointer(L, @fpudata.FP_MM1, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'FP_MM2');
  create_byte_table_from_pointer(L, @fpudata.FP_MM2, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'FP_MM3');
  create_byte_table_from_pointer(L, @fpudata.FP_MM3, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'FP_MM4');
  create_byte_table_from_pointer(L, @fpudata.FP_MM4, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'FP_MM5');
  create_byte_table_from_pointer(L, @fpudata.FP_MM5, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'FP_MM6');
  create_byte_table_from_pointer(L, @fpudata.FP_MM6, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'FP_MM7');
  create_byte_table_from_pointer(L, @fpudata.FP_MM7, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM0');
  create_byte_table_from_pointer(L, @fpudata.XMM0, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM1');
  create_byte_table_from_pointer(L, @fpudata.XMM1, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM2');
  create_byte_table_from_pointer(L, @fpudata.XMM2, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM3');
  create_byte_table_from_pointer(L, @fpudata.XMM3, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM4');
  create_byte_table_from_pointer(L, @fpudata.XMM4, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM5');
  create_byte_table_from_pointer(L, @fpudata.XMM5, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM6');
  create_byte_table_from_pointer(L, @fpudata.XMM6, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM7');
  create_byte_table_from_pointer(L, @fpudata.XMM7, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM8');
  create_byte_table_from_pointer(L, @fpudata.XMM8, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM9');
  create_byte_table_from_pointer(L, @fpudata.XMM9, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM10');
  create_byte_table_from_pointer(L, @fpudata.XMM10, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM11');
  create_byte_table_from_pointer(L, @fpudata.XMM11, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM12');
  create_byte_table_from_pointer(L, @fpudata.XMM12, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM13');
  create_byte_table_from_pointer(L, @fpudata.XMM13, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM14');
  create_byte_table_from_pointer(L, @fpudata.XMM14, 16);
  lua_settable(L, index2);

  lua_pushstring(L, 'XMM15');
  create_byte_table_from_pointer(L, @fpudata.XMM15, 16);
  lua_settable(L, index2);

  lua_settable(L, index);
end;

procedure lua_push_watch_stack(L: PLua_state; stack: pointer; index: integer);
begin
  lua_pushstring(L, 'Stack');
  create_byte_table_from_pointer(L, stack, 4096);
  lua_settable(L, index);
end;

function lua_deengvm_watch_retrievelog(L: PLua_state): integer; cdecl;
var
  id: integer;
  size: integer;
  buf: PPageEventListDescriptor;
  i: integer;

  basic: PPageEventBasicArray;
  extended: PPageEventExtendedArray absolute basic;
  basics: PPageEventBasicWithStackArray absolute basic;
  extendeds: PPageEventExtendedWithStackArray absolute basic;
begin

  OutputDebugString('lua_deengvm_watch_retrievelog');
  Result := 0;
  if lua_gettop(L) = 0 then exit;
  ID := lua_tointeger(L, 1);

  OutputDebugString('id=' + IntToStr(id));

  lua_pop(L, lua_gettop(L));

  buf := nil;
  size := 0;
  i := deengvm_watch_retrievelog(ID, buf, size);
  while i = 2 do
  begin
    OutputDebugString('reallocating buffer for watchlog');

    if (buf <> nil) then
    begin
      freememandnil(buf);

    end;

    size := size * 2;
    getmem(buf, size);
    if (buf = nil) then exit;

    FillMemory(buf, size, $ce);
    i := deengvm_watch_retrievelog(ID, buf, size);
  end;

  if i <> 0 then
  begin
    lua_pushnil(L);
    case i of
      1: lua_pushstring(L, 'invalid id');
      3: lua_pushstring(L, 'inactive id');
      4: lua_pushstring(L, 'invalid address for buffer');
      else
        lua_pushstring(L, 'unknown error ' + IntToStr(i));
    end;

    exit(2);
  end;

  outputdebugstring('Buf allocated at ' + inttohex(QWORD(buf), 8));

  basic := PPageEventBasicArray(qword(buf) + sizeof(TPageEventListDescriptor));

  outputdebugstring('sizeof(TPageEventBasic)=' + IntToStr(sizeof(TPageEventBasic)));
  outputdebugstring('sizeof(TPageEventExtended)=' + IntToStr(sizeof(TPageEventExtended)));
  outputdebugstring('sizeof(TPageEventBasicWithStack)=' + IntToStr(
    sizeof(TPageEventBasicWithStack)));
  outputdebugstring('sizeof(TPageEventExtendedWithStack)=' + IntToStr(
    sizeof(TPageEventExtendedWithStack)));

  outputdebugstring('sizeof(TPageEventListDescriptor)=' + IntToStr(
    sizeof(TPageEventListDescriptor)));
  outputdebugstring('  buf^.ID=' + IntToStr(buf^.ID));
  outputdebugstring('  buf^.maxSize=' + IntToStr(buf^.maxSize));
  outputdebugstring('  buf^.numberOfEntries=' + IntToStr(buf^.numberOfEntries));
  outputdebugstring('  buf^.entryType=' + IntToStr(buf^.entryType));

  lua_createtable(L, buf^.numberOfEntries, 0);

  for i := 0 to buf^.numberOfEntries - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_createtable(L, 0, 32);

    case buf^.entryType of
      0:
      begin
        lua_push_watch_basic_fields(L, @basic[i], 3);
      end;

      1:
      begin
        lua_push_watch_basic_fields(L, @extended^[i].basic, 3);
        lua_push_watch_fxsave_fields(L, @extended^[i].fpudata, 3);
      end;

      2:
      begin
        lua_push_watch_basic_fields(L, @basics^[i].basic, 3);
        lua_push_watch_stack(L, @basics^[i].stack[0], 3);
      end;

      3:
      begin
        lua_push_watch_basic_fields(L, @extendeds^[i].basic, 3);
        lua_push_watch_fxsave_fields(L, @extendeds^[i].fpudata, 3);
        lua_push_watch_stack(L, @extendeds^[i].stack[0], 3);
      end;
    end;

    lua_settable(L, 1);

  end;

  if buf <> nil then
    freemem(buf);

  Result := 1;
end;

function lua_deengvm_watch_disable(L: PLua_State): integer; cdecl;
var
  id: integer;
begin
  if lua_gettop(L) = 0 then exit(0);

  id := lua_tointeger(L, 1);
  deengvm_watch_delete(id);

  Result := 0;
end;

function lua_dmvm_watch_getstatus(L: PLua_State): integer; cdecl;
var
  last, best: TEPTWatchLogData;
begin
  if deengvm_watch_getstatus(last, best) then
  begin
    lua_createtable(L, 0, 2);

    lua_pushstring(L, 'last');
    lua_createtable(L, 0, 7);

    lua_pushstring(L, 'physicalAddress');
    lua_pushinteger(L, last.physicalAddress);
    lua_settable(L, -3);

    lua_pushstring(L, 'initialID');
    lua_pushinteger(L, last.initialID);
    lua_settable(L, -3);

    lua_pushstring(L, 'actualID');
    lua_pushinteger(L, last.actualID);
    lua_settable(L, -3);

    lua_pushstring(L, 'rip');
    lua_pushinteger(L, last.rip);
    lua_settable(L, -3);

    lua_pushstring(L, 'data');
    lua_pushinteger(L, last.Data);
    lua_settable(L, -3);

    lua_pushstring(L, 'cacheIssue');
    lua_pushinteger(L, last.cacheIssue);
    lua_settable(L, -3);

    lua_pushstring(L, 'skipped');
    lua_pushinteger(L, last.skipped);
    lua_settable(L, -3);

    lua_settable(L, -3);

    lua_pushstring(L, 'best');
    lua_createtable(L, 0, 7);

    lua_pushstring(L, 'physicalAddress');
    lua_pushinteger(L, best.physicalAddress);
    lua_settable(L, -3);

    lua_pushstring(L, 'initialID');
    lua_pushinteger(L, best.initialID);
    lua_settable(L, -3);

    lua_pushstring(L, 'actualID');
    lua_pushinteger(L, best.actualID);
    lua_settable(L, -3);

    lua_pushstring(L, 'rip');
    lua_pushinteger(L, best.rip);
    lua_settable(L, -3);

    lua_pushstring(L, 'data');
    lua_pushinteger(L, best.Data);
    lua_settable(L, -3);

    lua_pushstring(L, 'cacheIssue');
    lua_pushinteger(L, best.cacheIssue);
    lua_settable(L, -3);

    lua_pushstring(L, 'skipped');
    lua_pushinteger(L, best.skipped);
    lua_settable(L, -3);

    lua_settable(L, -3);

    Result := 1;
  end
  else
    Result := 0;
end;

function lua_deengvm_cloak_activate(L: PLua_State): integer; cdecl;
var
  PA, VA: QWORD;
  mode: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    pa := lua_tointeger(L, 1);
    if lua_gettop(L) >= 2 then
      VA := lua_tointeger(L, 2)
    else
      VA := 0;

    if lua_gettop(L) >= 3 then
      mode := lua_tointeger(L, 3)
    else
      mode := 1;

    lua_pushinteger(L, deengvm_cloak_activate(PA, VA, mode));
    Result := 1;
  end;
end;

function lua_deengvm_cloak_deactivate(L: PLua_State): integer; cdecl;
var
  PA: QWORD;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    pa := lua_tointeger(L, 1);
    lua_pushboolean(L, deengvm_cloak_deactivate(PA));
    Result := 1;
  end;
end;

function lua_deengvm_cloak_read_original(L: PLua_State): integer; cdecl;
var
  PA: QWORD;
  buf: pointer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    pa := lua_tointeger(L, 1);
    getmem(buf, 4096);
    deengvm_cloak_readoriginal(PA, buf);

    create_byte_table_from_pointer(L, buf, 4096);
    FreeMemAndNil(buf);
    Result := 1;
  end;
end;

function lua_deengvm_cloak_write_original(L: PLua_State): integer; cdecl;
var
  PA: QWORD;
  buf: pointer;
  r: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    pa := lua_tointeger(L, 1);
    if lua_istable(L, 2) then
    begin
      getmem(buf, 4096);
      read_bytes_from_table(L, 2, buf, 4096);
      r := deengvm_cloak_writeoriginal(PA, buf);
      lua_pushinteger(L, r);

      FreeMemAndNil(buf);
      Result := 1;
    end;
  end;
end;

function lua_deengvm_traceonbp(L: PLua_State): integer; cdecl;
var
  pa, va: qword;
  Count: integer;
  options: dword;

  log_fpu: boolean;
  log_stack: boolean;
  r: integer;
begin
  if lua_gettop(L) >= 2 then
  begin
    pa := lua_tointeger(L, 1);
    Count := lua_tointeger(L, 2);

    if Count <= 0 then
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'count has to be > 0 ');
      exit(2);
    end;

    if lua_gettop(L) >= 3 then
      va := lua_toaddress(L, 3)
    else
      va := 0;

    log_fpu := False;
    log_stack := False;
    if lua_gettop(L) >= 4 then
    begin
      if lua_istable(L, 4) then
      begin
        lua_pushstring(L, 'logFPU');
        lua_gettable(L, 4);
        if lua_isboolean(L, -1) then
          log_fpu := lua_toboolean(L, -1);

        lua_pop(L, 1);

        lua_pushstring(L, 'logStack');
        lua_gettable(L, 4);
        if lua_isboolean(L, -1) then
          log_stack := lua_toboolean(L, -1);

        lua_pop(L, 1);
      end;
    end;

    options := 0;
    if log_fpu then options := options or 1;
    if log_stack then options := options or 2;
    r := deengvm_cloak_traceonbp(pa, Count, options, va);

    lua_pushinteger(L, r);
    Result := 1;
  end
  else
    Result := 0;
end;

function lua_deengvm_traceonbp_retrievelog(L: PLua_state): integer; cdecl;
var
  id: integer;
  size: integer;
  buf: PTracerListDescriptor;
  i: integer;

  basic: PPageEventBasicArray;
  extended: PPageEventExtendedArray absolute basic;
  basics: PPageEventBasicWithStackArray absolute basic;
  extendeds: PPageEventExtendedWithStackArray absolute basic;
begin

  OutputDebugString('lua_deengvm_traceonbp_retrievelog');
  Result := 0;
  lua_pop(L, lua_gettop(L));

  buf := nil;
  size := 0;
  i := deengvm_cloak_traceonbp_readlog(buf, size);
  while i = 2 do
  begin
    OutputDebugString(format('reallocating buffer for tracelog (should be at least %d bytes)',
      [size]));

    if (buf <> nil) then
      freememandnil(buf);

    size := size * 2;
    getmem(buf, size);
    if (buf = nil) then exit;

    FillMemory(buf, size, $ce);
    i := deengvm_cloak_traceonbp_readlog(buf, size);
  end;

  if i <> 0 then
  begin
    lua_pushnil(L);
    case i of
      4: lua_pushstring(L, 'invalid address for buffer');
      6: lua_pushstring(L, 'offset too high');
      else
        lua_pushstring(L, 'unknown error ' + IntToStr(i));
    end;

    exit(2);
  end;

  outputdebugstring('Buf allocated at ' + inttohex(QWORD(buf), 8));

  basic := PPageEventBasicArray(qword(buf) + sizeof(TTracerListDescriptor));

  outputdebugstring('sizeof(TTracerListDescriptor)=' + IntToStr(sizeof(TTracerListDescriptor)));
  outputdebugstring('  buf^.datatype=' + IntToStr(buf^.datatype));
  outputdebugstring('  buf^.count=' + IntToStr(buf^.Count));

  lua_createtable(L, buf^.Count, 0);

  for i := 0 to buf^.Count - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_createtable(L, 0, 32);

    case buf^.datatype of
      0:
      begin
        lua_push_watch_basic_fields(L, @basic[i], 3);
      end;

      1:
      begin
        lua_push_watch_basic_fields(L, @extended^[i].basic, 3);
        lua_push_watch_fxsave_fields(L, @extended^[i].fpudata, 3);
      end;

      2:
      begin
        lua_push_watch_basic_fields(L, @basics^[i].basic, 3);
        lua_push_watch_stack(L, @basics^[i].stack[0], 3);
      end;

      3:
      begin
        lua_push_watch_basic_fields(L, @extendeds^[i].basic, 3);
        lua_push_watch_fxsave_fields(L, @extendeds^[i].fpudata, 3);
        lua_push_watch_stack(L, @extendeds^[i].stack[0], 3);
      end;
    end;

    lua_settable(L, 1);

  end;

  Result := 1;
end;

function lua_deengvm_traceonbp_getstatus(L: PLua_State): integer; cdecl;
var
  Count, maxcount: dword;
  r: integer;
begin
  r := deengvm_cloak_traceonbp_getstatus(Count, maxcount);

  lua_pushinteger(L, r);
  lua_pushinteger(L, Count);
  lua_pushinteger(L, maxcount);
  Result := 3;
end;

function lua_deengvm_traceonbp_stoptrace(L: PLua_State): integer; cdecl;
var
  r: integer;
begin
  r := deengvm_cloak_traceonbp_stoptrace();
  lua_pushinteger(L, r);
  Result := r;
end;

function lua_deengvm_traceonbp_remove(L: PLua_State): integer; cdecl;
var
  pa: qword = 0;
  force: boolean = False;
  r: integer;
begin
  if lua_gettop(L) >= 1 then
    pa := lua_tointeger(L, 1);

  if lua_gettop(L) >= 2 then
    force := lua_toboolean(L, 2);

  r := deengvm_cloak_traceonbp_remove(pa, force);
  lua_pushinteger(L, r);
  Result := 1;
end;

function lua_deengvm_changeregonbp(L: PLua_State): integer; cdecl;
var
  pa, va: qword;
  changeregonbpinfo: TChangeRegOnBPInfo;
  r: boolean;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    pa := lua_tointeger(L, 1);
    if lua_istable(L, 2) then
    begin
      lua_pushstring(L, 'newCF');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.Flags.newCF := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeCF := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newPF');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.Flags.newPF := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changePF := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newAF');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.Flags.newAF := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeAF := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newZF');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.Flags.newZF := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeZF := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newSF');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.Flags.newSF := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeSF := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newOF');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.Flags.newOF := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeOF := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newRAX');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newRAX := lua_tointeger(L, -1);
      changeregonbpinfo.flags.changeRAX := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newRBX');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newRBX := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeRBX := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newRCX');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newRCX := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeRCX := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newRDX');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newRDX := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeRDX := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newRSI');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newRSI := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeRSI := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newRDI');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newRDI := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeRDI := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newRBP');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newRBP := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeRBP := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newRSP');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newRSP := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeRSP := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newRIP');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newRIP := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeRIP := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newR8');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newR8 := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeR8 := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newR9');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newR9 := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeR9 := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newR10');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newR10 := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeR10 := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newR11');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newR11 := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeR11 := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newR12');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newR12 := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeR12 := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newR13');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newR13 := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeR13 := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newR14');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newR14 := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeR14 := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      lua_pushstring(L, 'newR15');
      lua_gettable(L, 2);

      if not lua_isnil(L, -1) then
        changeregonbpinfo.newR15 := lua_tointeger(L, -1);
      changeregonbpinfo.Flags.changeR15 := ifthen(lua_isnil(L, -1), 0, 1);
      lua_pop(L, 1);

      if lua_gettop(L) >= 3 then
        VA := lua_tointeger(L, 3)
      else
        VA := 0;

      r := deengvm_cloak_changeregonbp(PA, changeregonbpinfo, VA) = 0;
      lua_pushboolean(l, r);
      Result := 1;
    end;

  end;
end;

function lua_deengvm_removechangeregonbp(L: PLua_State): integer; cdecl;
var
  PA: qword;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    PA := lua_tointeger(L, 1);
    lua_pushboolean(L, deengvm_cloak_removechangeregonbp(PA) = 0);
    Result := 1;
  end;
end;

function lua_deengvm_ept_reset(L: PLua_State): integer; cdecl;
begin
  deengvm_ept_reset;
  Result := 0;
end;

function lua_deengvm_log_cr3_start(L: PLua_State): integer; cdecl;
begin
  lua_pushboolean(L, deengvm_log_cr3values_start);
  Result := 1;
end;

function lua_deengvm_log_cr3_stop(L: PLua_State): integer; cdecl;
var
  r: boolean;
  log: array [0..511] of QWORD;
  i, j: integer;
begin
  Result := 0;
  ZeroMemory(@log[0], 4096);

  r := deengvm_log_cr3values_stop(@log[0]);
  if r then
  begin
    lua_newtable(L);
    j := 1;
    for i := 0 to 511 do
    begin
      if log[i] <> 0 then
      begin
        lua_pushinteger(L, j);
        lua_pushinteger(L, log[i]);
        lua_settable(L, -3);
        Inc(j);
      end;
    end;
    Result := 1;
  end;
end;

function lua_deengvm_register_plugin(L: PLua_State): integer; cdecl;
var
  pluginAddress: ptruint;
  pluginSize: integer;
  plugintype: integer;
  r: integer;
begin
  if lua_gettop(L) >= 3 then
  begin
    pluginAddress := lua_tointeger(L, 1);
    pluginSize := lua_tointeger(L, 2);
    plugintype := lua_tointeger(L, 2);
    r := deengvm_registerPlugin(pointer(pluginAddress), pluginSize, pluginType);
    lua_pushinteger(L, r);
    Result := 1;
  end
  else
    Result := 0;
end;

function lua_deengvm_raise_pmi(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  deengvm_raisePMI;
end;

function lua_deengvm_ultimap2_hide_range_usage(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  deengvm_ultimap2_hideRangeUsage;
end;

function lua_deengvm_ultimap_get_debug_info(L: PLua_State): integer; cdecl;
var
  di: TULTIMAPDEBUGINFO;
  r: integer;
begin
  r := deengvm_ultimap_debuginfo(@di);
  Result := 2;
  lua_pushinteger(L, r);
  lua_newtable(L);

  lua_pushstring(L, 'Active');
  lua_pushinteger(L, di.Active);
  lua_settable(L, 2);

  lua_pushstring(L, 'CR3');
  lua_pushinteger(L, di.CR3);
  lua_settable(L, 2);

  lua_pushstring(L, 'DEBUGCTL');
  lua_pushinteger(L, di.DEBUGCTL);
  lua_settable(L, 2);

  lua_pushstring(L, 'DS_AREA');
  lua_pushinteger(L, di.DS_AREA);
  lua_settable(L, 2);

  lua_pushstring(L, 'OriginalDebugCTL');
  lua_pushinteger(L, di.OriginalDebugCTL);
  lua_settable(L, 2);

  lua_pushstring(L, 'OriginalDS_AREA');
  lua_pushinteger(L, di.OriginalDS_AREA);
  lua_settable(L, 2);

  lua_pushstring(L, 'CR3_switchcount');
  lua_pushinteger(L, di.CR3_switchcount);
  lua_settable(L, 2);

  lua_pushstring(L, 'CR3_switchcount2');
  lua_pushinteger(L, di.CR3_switchcount2);
  lua_settable(L, 2);

  lua_pushstring(L, 'LastOldCR3');
  lua_pushinteger(L, di.LastOldCR3);
  lua_settable(L, 2);

  lua_pushstring(L, 'LastNewCR3');
  lua_pushinteger(L, di.LastNewCR3);
  lua_settable(L, 2);

  lua_pushstring(L, 'cpunr');
  lua_pushinteger(L, di.cpunr);
  lua_settable(L, 2);

  Result := 2;
end;

function lua_deengvm_set_tsc_adjust(L: PLua_State): integer; cdecl;
var
  Enabled: boolean;
  timeout: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    Enabled := lua_toboolean(L, 1);
    if Enabled and (lua_gettop(L) >= 2) then
      timeout := lua_tointeger(L, 2)
    else
      timeout := 2000;

    deengvm_setTSCAdjust(Enabled, timeout);
  end;
end;

function lua_deengvm_speedhack_set_speed(L: PLua_State): integer; cdecl;
var
  speed: double;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    speed := lua_tonumber(L, 1);
    deengvm_speedhack_setSpeed(speed);
  end;

end;

function lua_deengvm_enable_tsc_hook(L: PLua_State): integer; cdecl;
begin
  deengvm_enableTSCHook;
  Result := 0;
end;

function lua_deengvm_disable_tsc_hook(L: PLua_State): integer; cdecl;
begin
  lua_pushboolean(L, deengvm_disableTSCHook);
  Result := 1;
end;

function lua_deengvm_find_cr3(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, deengvm_findCR3(processhandle));
  Result := 1;
end;

function lua_deengvm_hidephysicalmemory(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  deengvm_hidephysicalmemory;
end;

function lua_deengvm_hidephysicalmemoryall(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  deengvm_hidephysicalmemoryall;
end;

function lua_deengvm_bp_get_broken_thread_list_size(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, deengvm_bp_getBrokenThreadListSize());
  Result := 1;
end;

function lua_deengvm_bp_get_process_and_thread_id_from_event(L: PLua_State): integer; cdecl;
var
  shortstate: TDEENGVMBPShortState;
  cid: TClientID;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    if lua_istable(L, 1) then
    begin
      lua_pushstring(L, 'GSBASE');
      lua_gettable(L, 1);
      if lua_isnil(L, -1) then
      begin
        lua_pushnil(L);
        lua_pushstring(L, 'Missing GSBASE');
        exit(2);
      end;
      shortstate.gsbase := lua_tointeger(L, -1);
      lua_pop(L, 1);

      lua_pushstring(L, 'GSBASE_KERNEL');
      lua_gettable(L, 1);
      if lua_isnil(L, -1) then
      begin
        lua_pushnil(L);
        lua_pushstring(L, 'Missing GSBASE_KERNEL');
        exit(2);
      end;
      shortstate.GSBASE_KERNEL := lua_tointeger(L, -1);
      lua_pop(L, 1);

      lua_pushstring(L, 'FSBASE');
      lua_gettable(L, 1);
      if lua_isnil(L, -1) then
      begin
        lua_pushnil(L);
        lua_pushstring(L, 'Missing FSBASE');
        exit(2);
      end;
      shortstate.FSBASE := lua_tointeger(L, -1);
      lua_pop(L, 1);

      lua_pushstring(L, 'CR3');
      lua_gettable(L, 1);
      if lua_isnil(L, -1) then
      begin
        lua_pushnil(L);
        lua_pushstring(L, 'Missing CR3');
        exit(2);
      end;
      shortstate.cr3 := lua_tointeger(L, -1);
      lua_pop(L, 1);

      cid.UniqueProcess := 0;
      cid.UniqueThread := 0;
      if getClientIDFromDEENGVMBPShortState(shortstate, cid) then
      begin
        lua_pushinteger(L, cid.UniqueProcess);
        lua_pushinteger(L, cid.UniqueThread);
        exit(2);
      end
      else
      begin
        lua_pushnil(L);
        lua_pushstring(L, 'Failure to get the process and threadid');
        exit(2);
      end;

    end
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'First parameter needs to be a threadevent table');
      exit(2);
    end;
  end;
end;

function lua_deengvm_bp_get_broken_thread_event_short(L: PLua_State): integer; cdecl;
var
  id: integer;
  r: integer;
  shortstate: TDEENGVMBPShortState;
begin
  Result := 0;
  if lua_Gettop(L) >= 1 then
  begin
    id := lua_tointeger(L, 1);
    r := deengvm_bp_getBrokenThreadEventShort(id, shortstate);
    if r = 0 then
    begin
      lua_createtable(L, 0, 7);

      lua_pushstring(L, 'WatchID');
      lua_pushinteger(L, shortstate.watchid);
      lua_settable(L, -3);

      lua_pushstring(L, 'Status');
      lua_pushinteger(L, shortstate.status);
      lua_settable(L, -3);

      lua_pushstring(L, 'CS');
      lua_pushinteger(L, shortstate.cs);
      lua_settable(L, -3);

      lua_pushstring(L, 'RIP');
      lua_pushinteger(L, shortstate.rip);
      lua_settable(L, -3);

      lua_pushstring(L, 'CR3');
      lua_pushinteger(L, shortstate.cr3);
      lua_settable(L, -3);

      lua_pushstring(L, 'FSBASE');
      lua_pushinteger(L, shortstate.fsbase);
      lua_settable(L, -3);

      lua_pushstring(L, 'GSBASE');
      lua_pushinteger(L, shortstate.gsbase);
      lua_settable(L, -3);

      lua_pushstring(L, 'GSBASE_KERNEL');
      lua_pushinteger(L, shortstate.gsbase_kernel);
      lua_settable(L, -3);

      lua_pushstring(L, 'Heartbeat');
      lua_pushinteger(L, shortstate.heartbeat);
      lua_settable(L, -3);

      Result := 1;
    end
    else
    begin
      lua_pushnil(L);
      case r of
        1: lua_pushstring(L, 'invalid id');
        2: lua_pushstring(L, 'not active');
        else
          lua_pushstring(L, 'unknown');
      end;

      exit(2);

    end;
  end;
end;

function lua_deengvm_bp_get_broken_thread_event_full(L: PLua_State): integer; cdecl;
var
  id: integer;
  r: integer;
  state: TPageEventExtended;
  watchid: integer;
  status: integer;
  ti: integer;
begin
  Result := 0;
  if lua_Gettop(L) >= 1 then
  begin
    id := lua_tointeger(L, 1);
    r := deengvm_bp_getBrokenThreadEventFull(id, watchid, status, state);
    if r = 0 then
    begin
      lua_newtable(L);
      ti := lua_gettop(L);
      lua_push_watch_basic_fields(L, @state.basic, ti);
      lua_push_watch_fxsave_fields(L, @state.fpudata, ti);

      lua_pushstring(L, 'Count');
      lua_pushnil(L);
      lua_settable(L, ti);

      lua_pushstring(L, 'Heartbeat');
      lua_pushinteger(L, state.basic.Count);
      lua_settable(L, ti);

      lua_pushstring(L, 'Status');
      lua_pushinteger(L, status);
      lua_settable(L, ti);

      lua_pushstring(L, 'WatchID');
      lua_pushinteger(L, watchid);
      lua_settable(L, -3);

      Result := 1;
    end
    else
    begin
      lua_pushnil(L);
      case r of
        1: lua_pushstring(L, 'invalid id');
        2: lua_pushstring(L, 'not active');
        else
          lua_pushstring(L, 'unknown');
      end;

      exit(2);

    end;
  end;
end;

function lua_deengvm_bp_set_broken_thread_event_full(L: PLua_state): integer; cdecl;
var
  id: integer;
  state: TPageEventExtended;
  watchid, status: integer;
  fi: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    id := lua_tointeger(L, 1);
    if lua_istable(L, 2) then
    begin
      if deengvm_bp_getBrokenThreadEventFull(id, watchid, status, state) = 0 then
      begin
        lua_pushstring(L, 'FLAGS');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.FLAGS := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'RAX');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.RAX := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'RBX');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.RBX := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'RCX');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.RCX := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'RDX');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.RDX := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'RSI');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.RSI := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'RDI');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.RDI := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'R8');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.R8 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'R9');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.R9 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'R10');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.R10 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'R11');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.R11 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'R12');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.R12 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'R13');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.R13 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'R14');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.R14 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'R15');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.R15 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'RBP');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.RBP := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'RSP');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.RSP := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'RIP');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.RIP := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'DR0');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.DR0 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'DR1');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.DR1 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'DR2');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.DR2 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'DR3');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.DR3 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'DR6');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.DR6 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'DR7');
        lua_gettable(L, 2);
        if not lua_isnil(L, -1) then state.basic.DR7 := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'FXSAVBE64');
        lua_gettable(L, 2);
        if lua_istable(L, -1) then
        begin
          fi := lua_gettop(L);
          lua_pushstring(L, 'FCW');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then state.fpudata.FCW := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'FSW');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then state.fpudata.FSW := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'FTW');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then state.fpudata.FTW := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'FOP');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then state.fpudata.FOP := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'IP');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then state.fpudata.FPU_IP := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'DP');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then state.fpudata.FPU_DP := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'MXCSR');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then state.fpudata.MXCSR := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'MXCSR_MASK');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then state.fpudata.MXCSR_MASK := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'FP_MM0');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.FP_MM0, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'FP_MM1');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.FP_MM1, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'FP_MM2');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.FP_MM2, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'FP_MM3');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.FP_MM3, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'FP_MM4');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.FP_MM4, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'FP_MM5');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.FP_MM5, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'FP_MM6');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.FP_MM6, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'FP_MM7');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.FP_MM7, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM0');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM0, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM1');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM1, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM2');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM2, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM3');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM3, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM4');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM4, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM5');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM5, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM6');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM6, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM7');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM7, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM8');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM8, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM9');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM9, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM10');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM10, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM11');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM11, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM12');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM12, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM13');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM13, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM14');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM14, 16);
          lua_pop(L, 1);

          lua_pushstring(L, 'XMM15');
          lua_gettable(L, fi);
          if not lua_isnil(L, -1) then
            read_bytes_from_table(L, lua_gettop(L), @state.fpudata.XMM15, 16);
          lua_pop(L, 1);
        end;
        lua_pop(L, 1);

        lua_pushinteger(L, deengvm_bp_setBrokenThreadEventFull(id, state));
        Result := 1;

      end
      else
      begin
        lua_pushnil(L);
        lua_pushstring(L, 'the given ID is not valid (anymore)');
        exit(2);
      end;

    end
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'param2 has to be a table');
      exit(2);
    end;

  end;

end;

function lua_deengvm_bp_resume_broken_thread(L: PLua_state): integer; cdecl;
var
  id, continueMethod: integer;
  r: integer;
begin
  Result := 0;
  if lua_Gettop(L) >= 2 then
  begin
    id := lua_tointeger(L, 1);
    continuemethod := lua_tointeger(L, 2);

    r := deengvm_bp_resumeBrokenThread(id, continueMethod);
    if r = 0 then
    begin
      lua_pushboolean(L, True);
      exit(1);
    end
    else
    begin
      lua_pushnil(L);
      case r of
        1: lua_pushstring(L, 'invalid id');
        2: lua_pushstring(L, 'not active');
        3: lua_pushstring(L, 'was already set to continue');
        4: lua_pushstring(L, 'abandoned.  Has been marked as free now');
        else
          lua_pushstring(L, 'unknown');
      end;

      exit(2);
    end;
  end;
end;

function dbk_read_msr(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  msr: dword;
begin
  Result := 0;
  {$IFDEF windows}
  parameters:=lua_gettop(L);
  if parameters=1 then
  begin
    msr:=lua_tointeger(L,-1);
    lua_pushinteger(L, readMSR(msr));
    result:=1;
  end else lua_pop(L, parameters);
{$ENDIF}
end;

function dbk_write_msr(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  msr: dword;
  msrvalue: qword;
begin
  Result := 0;
  {$IFDEF windows}
  parameters:=lua_gettop(L);
  if parameters=2 then
  begin
    msr:=lua_tointeger(L,1);
    msrvalue:=lua_tointeger(L,2);
    writemsr(msr, msrvalue);
  end;

  lua_pop(L, parameters);
{$ENDIF}
end;

function createSplitter(L: Plua_State): integer; cdecl;
var
  Splitter: tce_splitter;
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

  Splitter := tce_splitter.Create(owner);
  if owner <> nil then
    Splitter.Parent := owner;

  luaclass_new_class(L, splitter);
  Result := 1;
end;

function create_paint_box(L: Plua_State): integer; cdecl;
var
  paint_box: TPaintbox;
  parameters: integer;
  owner: TWincontrol;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  lua_pop(L, lua_gettop(L));

  paint_box := TPaintBox.Create(owner);
  if owner <> nil then
    paint_box.Parent := owner;

  luaclass_new_class(L, paint_box);
  Result := 1;
end;

function allocate_shared_memory_local(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  sharedmemoryname: string;
  size: ptruint;
  address: pointer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    sharedmemoryname := Lua_ToString(L, 1);

    if parameters >= 2 then
      size := lua_tointeger(L, 2)
    else
      size := 4096;

    lua_pop(L, parameters);

    address := allocate_shared_memory(sharedmemoryname, size);
    if address <> nil then
    begin
      lua_pushinteger(L, ptruint(address));
      Result := 1;
    end;
  end else
    lua_pop(L, parameters);
end;

function deallocate_shared_memory_local(L: PLua_State): integer; cdecl;
var
  address: ptruint;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    address := lua_tointeger(L, 1);

    UnmapViewOfFile(pointer(address));
  end;
end;

function allocate_shared_memory(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  sharedmemoryname: string;
  size: ptruint;
  address: pointer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    sharedmemoryname := Lua_ToString(L, -parameters);

    if parameters >= 2 then
      size := lua_tointeger(L, -parameters + 1)
    else
      size := 4096;

    lua_pop(L, parameters);

    address := allocate_shared_memory_into_target_process(sharedmemoryname, size);
    if address <> nil then
    begin
      lua_pushinteger(L, ptruint(address));
      Result := 1;
    end;
  end else
    lua_pop(L, parameters);
end;

function deallocate_shared_memory(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
    lua_pop(L, parameters);

  lua_pushstring(L, rs_deallocate_shared_memory_is_not_implemented);
  lua_error(L);
end;

function get_debloat_engine_dir(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(l));
  lua_pushstring(L, debloat_engine_dir);
  Result := 1;
end;

function lua_get_debloat_engine_process_id(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(l));
  lua_pushinteger(L, GetCurrentProcessId);
  Result := 1;
end;

function get_instruction_size(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  address, address2: ptruint;
  d: t_disassembler;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    address := lua_toaddress(L, 1);

    lua_pop(L, parameters);

    address2 := address;

    d := t_disassembler.Create;
    d.disassemble(address);
    d.Free;
    lua_pushinteger(L, address - address2);
    Result := 1;
  end
  else
    lua_pop(L, parameters);
end;

function get_previous_opcode(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  address, address2: ptruint;
  d: t_disassembler;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    address := lua_toaddress(L, 1);

    lua_pop(L, parameters);

    d := t_disassembler.Create;
    lua_pushinteger(L, previous_opcode(address, d));
    d.Free;
    Result := 1;
  end
  else
    lua_pop(L, parameters);
end;

function disassemblebytes(L: PLua_State): integer; cdecl;
var
  d: t_user_byte_disassembler;
  bytes: tbytes;
  bytelength: integer;
  address: ptruint = 0;
  s: string;
  t: integer;
begin
  if lua_gettop(L) >= 1 then
  begin
    if lua_istable(L, 1) then
    begin
      bytelength := lua_objlen(L, 1);
      setlength(bytes, bytelength);
      read_bytes_from_table(L, 1, @bytes[0], bytelength);
    end
    else
      convert_string_to_bytes(Lua_ToString(L, 1), True, bytes);

    if length(bytes) > 0 then
    begin
      if lua_gettop(L) >= 2 then
        address := lua_toaddress(L, 2);

      d := t_user_byte_disassembler.Create;
      d.setBytes(@bytes[0], length(bytes));
      s := d.disassemble(address);
      lua_pushstring(L, s);
      lua_newtable(L);
      t := lua_gettop(L);
      last_disassembler_data_to_table(L, t, d.LastDisassembleData);
      d.Free;
      exit(2);
    end
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'Invalid hexadecimal bytestring or bytetable in the first parameter');
      exit(2);
    end;
  end
  else
  begin
    lua_pushnil(L);
    lua_pushstring(L, rs_incorrect_number_of_parameters);
    exit(2);
  end;
end;

function disassemble_lua(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
  d: t_disassembler;
  x: string;
  s: string;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    address := lua_toaddress(L, 1);

    lua_pop(L, parameters);

    d := t_disassembler.Create;
    try
      d.showmodules := False;
      d.showsymbols := False;
      d.showsections := False;
      s := d.disassemble(address, x);
    finally
      d.Free;
    end;

    Result := 1;
    lua_pushstring(L, s);
  end else
    lua_pop(L, parameters);
end;

function split_disassembled_string(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  disassembledstring: string;

  address, bytes, opcode, special: string;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    disassembledstring := lua_tostring(L, -parameters);
    lua_pop(L, parameters);

    disassembler.split_disassembled_string(disassembledstring, True, address,
      bytes, opcode, special);

    Result := 4;
    lua_pushstring(L, special);
    lua_pushstring(L, opcode);
    lua_pushstring(L, bytes);
    lua_pushstring(L, address);
  end
  else
    lua_pop(L, parameters);
end;

function hexadecimalview_get_top_address(L: PLua_State): integer; cdecl;
var
  hv: t_hex_view;
begin
  hv := luaclass_get_class_object(L);
  lua_pushinteger(L, hv.address);
  Result := 1;
end;

function hexadecimalview_set_top_address(L: PLua_State): integer; cdecl;
var
  hv: t_hex_view;
  address: ptruint;
begin
  Result := 0;
  hv := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    address := lua_toaddress(L, 1);

    hv.address := address;
  end;
end;

function hexadecimalview_on_address_change(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  hexadecimalview: t_hex_view;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    hexadecimalview := lua_to_ce_user_data(L, -2);

    cleanup_lua_call(tmethod(hexadecimalview.on_address_change));
    hexadecimalview.on_address_change := nil;

    if lua_isfunction(L, -1) then
    begin
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      hexadecimalview.on_address_change := lc.address_change_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      hexadecimalview.on_address_change := lc.address_change_event;
    end;

  end;

  lua_pop(L, parameters);
end;

function hexadecimalview_on_byte_select(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  hexadecimalview: t_hex_view;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    hexadecimalview := lua_to_ce_user_data(L, -2);

    cleanup_lua_call(tmethod(hexadecimalview.on_byte_select));
    hexadecimalview.on_byte_select := nil;

    if lua_isfunction(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      hexadecimalview.on_byte_select := lc.byte_select_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      hexadecimalview.on_byte_select := lc.byte_select_event;
    end;

  end;

  lua_pop(L, parameters);
end;

function disassemblerview_get_selected_address(L: PLua_State): integer; cdecl;
var
  dv: t_disassemblerview;
begin
  dv := luaclass_get_class_object(L);
  Result := 2;
  lua_pushinteger(L, dv.selected_address);
  lua_pushinteger(L, dv.selected_address2);
end;

function disassemblerview_set_selected_address(L: PLua_State): integer; cdecl;
var
  dv: t_disassemblerview;
  address: ptruint;
begin
  Result := 0;
  dv := luaclass_get_class_object(L);
  if lua_gettop(L) >= 1 then
  begin
    address := lua_toaddress(L, 1);

    dv.selected_address := address;
  end;
end;

function disassemblerview_on_selection_change(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  disassemblerview: t_disassemblerview;
  f: integer;
  routine: string;

  lc: t_lua_caller;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    disassemblerview := lua_to_ce_user_data(L, -2);

    cleanup_lua_call(tmethod(disassemblerview.onselectionchange));
    disassemblerview.onselectionchange := nil;

    if lua_isfunction(L, -1) then
    begin

      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      disassemblerview.onselectionchange := lc.disassembler_selection_change_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      disassemblerview.onselectionchange := lc.disassembler_selection_change_event;
    end;
    lua_pop(L, lua_gettop(L));
  end;

  lua_pop(L, parameters);
end;

function get_foreground_process(L: PLua_State): integer; cdecl;
var
  h: thandle;
  pid: dword;
begin
  Result := 0;
  {$IFDEF windows}
  lua_pop(L, lua_gettop(L));

  h:=GetForegroundWindow;

  GetWindowThreadProcessId(h, pid);
  lua_pushinteger(L, pid);
  result:=1;
{$ENDIF}
end;

function cheat_engine_is64_bit(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  lua_pushboolean(L,
    {$ifdef cpu64}
true
  {$else}
    False
  {$endif}
    );
  Result := 1;
end;

function target_is64_bit(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  lua_pushboolean(L, processhandler.is64Bit);
  Result := 1;
end;

function target_is_x86(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  lua_pushboolean(L, processhandler.system_architecture = arch_x86);
  Result := 1;
end;

function target_is_arm(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  lua_pushboolean(L, processhandler.system_architecture = arch_arm);
  Result := 1;
end;

function target_is_android(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  if getConnection <> nil then
    lua_pushboolean(L, getConnection.is_android)
  else
  begin
    lua_pushboolean(L,
      {$ifdef android}
true
  {$else}
      False
  {$endif}
      );
  end;

  Result := 1;
end;

{$ifdef darwin}
function target_is_rosetta(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  lua_pushboolean(L, isProcessTranslated(processid));

  result:=1;
end;
{$endif}

function get_abi(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, integer(processhandler.OSABI));
  Result := 1;
end;

function unregister_form_add_notification(L: PLua_State): integer; cdecl;
var
  lc: t_lua_caller;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    lc := lua_to_ce_user_data(L, -1);
    if lc <> nil then
      screen.RemoveHandlerFormAdded(lc.screen_form_event);

    lc.Free;
  end;
end;

function register_form_add_notification(L: PLua_State): integer; cdecl;
var
  lc: t_lua_caller;
  f: integer;
  routine: string;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    lc := nil;

    if lua_isfunction(L, -1) then
    begin
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      screen.AddHandlerFormAdded(lc.screen_form_event);
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      screen.AddHandlerFormAdded(lc.screen_form_event);
    end;

    luaclass_new_class(L, lc);
    Result := 1;
  end;
end;

function getFormCount(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  lua_pushinteger(L, screen.FormCount);
  Result := 1;
end;

function getForm(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  f: TCustomForm;
  index: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    index := lua_tointeger(L, -1);
    lua_pop(L, lua_gettop(L));

    if index < screen.formcount then
    begin
      luaclass_new_class(L, screen.Forms[index]);
      Result := 1;
    end;
  end
  else
    lua_pop(L, lua_gettop(L));
end;

function on_auto_guess(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  lc: t_lua_caller;
  routine: string;
  f: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    cleanup_lua_call(tmethod(on_auto_guess_routine));
    on_auto_guess_routine := nil;

    if lua_isfunction(L, -1) then
    begin
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      on_auto_guess_routine := lc.auto_guess_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      on_auto_guess_routine := lc.auto_guess_event;
    end;

  end;

  lua_pop(L, lua_gettop(L));
end;

function on_api_pointer_change(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  lc: t_lua_caller;
  routine: string;
  f: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    cleanup_lua_call(tmethod(plugin.on_api_pointer_change));
    plugin.on_api_pointer_change := nil;

    if lua_isfunction(L, -1) then
    begin
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
      plugin.on_api_pointer_change := lc.notify_event;
    end
    else
    if lua_isstring(L, -1) then
    begin
      routine := Lua_ToString(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
      plugin.on_api_pointer_change := lc.notify_event;
    end;

  end;

  lua_pop(L, lua_gettop(L));
end;

function set_api_pointer(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  apiID: integer;
  address: ptruint;
begin
  Result := 0;
  {$IFDEF windows}
  parameters:=lua_gettop(L);
  if parameters=2 then
  begin
    apiID:=lua_tointeger(L, -2);
    address:=lua_toaddress(L,-1);

    lua_pop(L, parameters);

    case apiid of
      0: newkernelhandler.OpenProcess:=pointer(address);
      1: newkernelhandler.read_process_memory_actual:=pointer(address);
      2: newkernelhandler.write_process_memory_actual:=pointer(address);
      3: newkernelhandler.virtual_query_ex_actual:=pointer(address);
    end;

  end
  else
    lua_pop(L, parameters);
{$ENDIF}
end;

function deengvm_initialize(L: PLua_State): integer; cdecl;
var
  parameters: integer;
  offload: boolean;
  r: boolean;
  reason: string;
begin
  Result := 0;

  {$IFDEF windows}
  if (deengvm_version>0) then
  begin
    lua_pop(L, lua_gettop(L));
    lua_pushboolean(L, true);
    result:=1;
    exit;
  end;

  if (vmx_password1=0) and (vmx_password2=0) and (vmx_password3=0) then
  begin
    vmx_password1:=$DEB10A7E9C17EA51;
    vmx_password2:=$4D1DB17A;
    vmx_password3:=$7E51DEB1;
  end;

  result:=0;
  parameters:=lua_gettop(L);
  if parameters>=1 then
  begin
    offload:=lua_toboolean(L, 1);

    if offload then
    begin
      if not isRunningDEENGVM then
      begin
        reason:='A lua script wants to launch the DEENGVM hypervisor. Reason:';

        if parameters>=2 then
          reason:=Lua_ToString(L,2)
        else
          reason:='No reason given';

        if isDEENGVMCapable then
          r:=loaddeengvmifneeded(reason);
      end;
    end;
  end
  else
    lua_pop(L, lua_gettop(L));

  result:=1;
  lua_pushboolean(L, deengvm_version>0);
{$ENDIF}
end;

function deengvm_set_keys(L: PLua_State): integer; cdecl;
var
  key1, key3: qword;
  key2: dword;
begin
  if lua_gettop(L) >= 3 then
  begin
    key1 := lua_tointeger(L, 1);
    key2 := lua_tointeger(L, 2);
    key3 := lua_tointeger(L, 3);

    configure_vmx(key1, key2, key3);

    lua_pushboolean(L, deengvm_version >= $ce000000);
    Result := 1;
  end
  else
  begin
    lua_pushnil(L);
    lua_pushstring(L, rs_incorrect_number_of_parameters);
    Result := 2;
  end;
end;

function lua_deengvm_get_memory(L: PLua_State): integer; cdecl;
var
  size: qword;
  pages: qword;
begin
  size := deengvm_getMemory(pages);

  lua_pushinteger(L, size);
  lua_pushinteger(L, pages);
  Result := 2;
end;

function deengvm_add_memory(L: PLua_State): integer; cdecl;
var
  pagecount: qword;
begin
  {$IFDEF windows}
  LoadDBK32;
  if lua_gettop(L)>=1 then
  begin
    pagecount:=lua_tointeger(L,1);
    allocateMemoryForDEENGVM(pagecount);

    deengvm_getMemory(pagecount);
    lua_pushinteger(L, pagecount);
    result:=1;
  end
  else
{$ENDIF}
  Result := 0;
end;

type
  t_new_process = class(TProcess)

    function RunCommandLoop(out outputstring: string; out stderrstring: string;
      out anexitstatus: integer): integer; override;
  end;

function t_new_process.RunCommandLoop(out outputstring: string;
  out stderrstring: string; out anexitstatus: integer): integer;
var
  bytesread: integer;
  outputlength, stderrlength: integer;
  stderrbytesread: integer;
  gotoutput, gotoutputstderr: boolean;

  tries: integer;
begin
  OutputString := '';
  Result := -1;
  try
    Options := Options + [poUsePipes];
    bytesread := 0;
    outputlength := 0;
    stderrbytesread := 0;
    stderrlength := 0;
    Execute;

    {$ifdef windows}
      while WaitForSingleObject(FProcessHandle,0)=WAIT_TIMEOUT do
{$else}
    while running do
  {$endif}
    begin
      gotoutput := ReadInputStream(output, BytesRead, OutputLength, OutputString, 1);
      gotoutputstderr := False;
      if assigned(stderr) then
        gotoutputstderr := ReadInputStream(StdErr, StdErrBytesRead, StdErrLength, StdErrString, 1);

    end;

    ReadInputStream(output, BytesRead, OutputLength, OutputString, 2500);
    setlength(outputstring, BytesRead);
    if assigned(stderr) then
      ReadInputStream(StdErr, StdErrBytesRead, StdErrLength, StdErrString, 250);
    setlength(stderrstring, StderrBytesRead);
    anexitstatus := exitstatus;
    Result := 0;

  except
    on e: Exception do
    begin
      Result := 1;
      setlength(outputstring, BytesRead);
      setlength(stderrstring, StderrBytesRead);
    end;
  end;
end;

function run_command_indir2(const curdir: TProcessString; const exename: TProcessString;
  const commands: array of TProcessString; out outputstring: string;
  out exitstatus: integer; Options: TProcessOptions = [];
  SWOptions: TShowWindowOptions = swoNone): integer;
var
  p: t_new_process;
  i: integer;
  ErrorString: string;
begin
  p := t_new_process.Create(nil);
  if Options <> [] then
    P.Options := Options - [poWaitOnExit];
  P.ShowWindow := SwOptions;
  p.Executable := exename;
  if curdir <> '' then
    p.CurrentDirectory := curdir;
  if high(commands) >= 0 then
    for i := low(commands) to high(commands) do
      p.Parameters.add(commands[i]);
  try
    Result := p.RunCommandLoop(outputstring, errorstring, exitstatus);
  finally
    p.Free;
  end;
end;

function lua_run_command(L: PLua_State): integer; cdecl;
var
  p: array of TProcessString;
  curdir: string;
  exe: string;
  parameters: string;

  s: string;
  i, pl: integer;
  exitstatus: integer;
begin
  p := [];
  if lua_gettop(L) >= 1 then
  begin
    s := '';

    exe := Lua_ToString(L, 1);

    if lua_gettop(L) >= 2 then
    begin
      if lua_istable(L, 2) then
      begin
        pl := lua_objlen(L, 2);
        setlength(p, pl);

        for i := 1 to pl do
        begin
          lua_pushinteger(L, i);
          lua_gettable(L, 2);

          if lua_isstring(L, -1) then
          begin
            p[i - 1] := Lua_ToString(L, -1);
            lua_pop(L, 1);
          end
          else
          begin
            lua_pushnil(L);
            lua_pushstring(L, 'Invalid parameter at index ' + IntToStr(i));
            exit(2);
          end;

        end;
      end
      else
      if lua_isstring(L, 2) then
      begin
        SetLength(p, 1);
        p[0] := Lua_ToString(L, 2);
      end;
    end
    else
      setlength(p, 0);

    if lua_gettop(L) >= 3 then
      curdir := Lua_ToString(L, 3)
    else
      curdir := '';

    run_command_indir2(curdir, exe, p, s, exitstatus, [poNoConsole]);
    lua_pushstring(L, s);
    lua_pushinteger(L, exitstatus);
    exit(2);
  end
  else
  begin
    lua_pushnil(L);
    lua_pushstring(L, rs_incorrect_number_of_parameters);
    exit(2);
  end;

end;

function lua_shell_execute(L: PLua_State): integer; cdecl;
var
  pcount: integer;
  command: string;
  parameters: string;
  folder: string;
  showcommand: integer;
begin
  pcount := lua_gettop(L);
  if pcount >= 1 then
  begin
    command := utf8toansi(lua_tostring(L, -pcount));

    if pcount >= 2 then
      parameters := utf8toansi(lua_tostring(L, -pcount + 1))
    else
      parameters := '';

    if pcount >= 3 then
      folder := utf8toansi(lua_tostring(L, -pcount + 2))
    else
      folder := '';

    if pcount >= 4 then
      showcommand := lua_tointeger(L, -pcount + 3)
    else
      showcommand := SW_NORMAL;

    shellexecute(0, 'open', PChar(command), PChar(parameters), PChar(folder), showcommand);
  end;

  lua_pop(L, lua_gettop(L));

  Result := 0;

end;

function get_tick_count_lua(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  Result := 1;
  lua_pushinteger(L, GetTickCount64);
end;

function lua_rdtsc(L: PLua_State): integer; cdecl;
var
  v: qword;
begin
  {$ifndef darwinarm64}
  {$ifdef cpu32}
  asm
    push edx
    push edi
    rdtsc
    lea edi,v
    mov [edi],eax
    mov [edi+4],edx
    pop edi
    pop edx
  end;
{$else}
  asm
    PUSH RDX
    RDTSC
    SHL RAX,32
    SHR RAX,32
    SHL RDX,32
    OR RAX,RDX
    POP RDX

    MOV v,RAX
  end;
  {$endif}

  lua_pushinteger(L, v);
  Result := 1;
  {$else}
  exit(0);
{$endif}

end;

function ProcessMessages(L: PLua_State): integer; cdecl;
begin
  lua_pop(L, lua_gettop(L));
  Result := 0;
  application.ProcessMessages;
end;

function integer_to_user_data(L: PLua_State): integer; cdecl;
var
  i: integer;
  parameters: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    i := lua_tointeger(L, -1);
    lua_pop(L, parameters);

    luaclass_new_class(L, pointer(ptruint(i)));
    Result := 1;

  end else
    lua_pop(L, parameters);
end;

function user_data_to_integer(L: PLua_State): integer; cdecl;
var
  u: pointer;
  parameters: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    u := lua_to_ce_user_data(L, -1);
    lua_pop(L, parameters);

    lua_pushinteger(L, ptruint(u));
    Result := 1;

  end else
    lua_pop(L, parameters);
end;

function writeToClipboard(L: PLua_State): integer; cdecl;
var
  parameters: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
    Clipboard.AsText := Lua_ToString(L, -1);

  lua_pop(L, parameters);
end;

function readFromClipboard(L: PLua_State): integer; cdecl;
var
  s: string;
begin
  lua_pop(L, lua_gettop(L));

  lua_pushstring(L, Clipboard.AsText);
  Result := 1;
end;

function createBitmap(L: Plua_State): integer; cdecl;
var
  Bitmap: TBitmap;
  parameters: integer;
  Width, Height: integer;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
    Width := lua_tointeger(L, 1)
  else
    Width := screen.Width;

  if parameters >= 2 then
    Height := lua_tointeger(L, 2)
  else
    Height := screen.Height;

  lua_pop(L, parameters);

  Bitmap := TBitmap.Create;
  bitmap.Width := Width;
  bitmap.Height := Height;

  luaclass_new_class(L, Bitmap);
  Result := 1;
end;

function create_png(L: Plua_State): integer; cdecl;
var
  png: TPortableNetworkGraphic;
  parameters: integer;
  Width, Height: integer;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
    Width := lua_tointeger(L, 1)
  else
    Width := screen.Width;

  if parameters >= 2 then
    Height := lua_tointeger(L, 2)
  else
    Height := screen.Height;

  lua_pop(L, parameters);

  png := TPortableNetworkGraphic.Create;
  png.Width := Width;
  png.Height := Height;

  luaclass_new_class(L, Png);
  Result := 1;
end;

function create_jpeg(L: Plua_State): integer; cdecl;
var
  jpeg: TJPEGImage;
  parameters: integer;
  Width, Height: integer;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
    Width := lua_tointeger(L, 1)
  else
    Width := screen.Width;

  if parameters >= 2 then
    Height := lua_tointeger(L, 2)
  else
    Height := screen.Height;

  lua_pop(L, parameters);

  jpeg := TJPEGImage.Create;
  jpeg.Width := Width;
  jpeg.Height := Height;

  luaclass_new_class(L, jpeg);
  Result := 1;
end;

function createIcon(L: Plua_State): integer; cdecl;
var
  Icon: TIcon;
  parameters: integer;
  Width, Height: integer;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
    Width := lua_tointeger(L, 1)
  else
    Width := 64;

  if parameters >= 2 then
    Height := lua_tointeger(L, 2)
  else
    Height := 64;

  lua_pop(L, parameters);

  icon := TIcon.Create;
  icon.Width := Width;
  icon.Height := Height;

  luaclass_new_class(L, icon);
  Result := 1;
end;

function lua_waitforsymbols(L: Plua_State): integer; cdecl;
begin
  Result := 1;
  lua_pushboolean(L, waitforsymbols);

  if lua_gettop(L) > 0 then
    waitforsymbols := lua_toboolean(L, 1);

end;

function error_on_lookup_failure(L: Plua_State): integer; cdecl;
var
  parameters: integer;

  oldvalue: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  oldvalue := symhandler.exception_on_lua_lookup;

  if parameters = 1 then
  begin
    symhandler.exception_on_lua_lookup := lua_toboolean(L, -1);
    lua_pop(L, parameters);
    lua_pushboolean(L, oldvalue);
    Result := 1;
  end
  else
    lua_pop(L, parameters);
end;

function load_plugin(L: PLua_State): integer; cdecl;
var
  p: string;
  parameters: integer;
  pluginid: integer;
begin
  Result := 1;
  pluginid := 0;

  parameters := lua_gettop(L);

  if parameters = 1 then
  begin
    p := Lua_ToString(L, -1);
    try

      pluginid := pluginhandler.load_plugin(p);
      if pluginid <> -1 then
        pluginhandler.enable_plugin(pluginid);
    except
      pluginid := -1;
    end;

  end;

  lua_pop(L, parameters);

  if pluginid = -1 then
    lua_pushnil(L)
  else
    lua_pushinteger(L, pluginid);
end;

function get_ce_version(L: PLua_State): integer; cdecl;
var
  p: string;
  parameters: integer;
  pluginid: integer;
begin
  lua_pop(L, lua_gettop(L));

  Result := 1;
  lua_pushnumber(L, ce_version);
end;

function lua_utf8_to_ansi(L: Plua_State): integer; cdecl;
var
  s: string;
  parameters: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);

  if parameters = 1 then
  begin
    s := Lua_ToString(L, -1);
    lua_pop(L, parameters);

    lua_pushstring(L, UTF8ToWinCP(s));
    Result := 1;
  end
  else
    lua_pop(L, parameters);
end;

function lua_ansito_utf8(L: Plua_State): integer; cdecl;
var
  s: string;
  parameters: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);

  if parameters = 1 then
  begin
    s := Lua_ToString(L, -1);
    lua_pop(L, parameters);

    lua_pushstring(L, WinCPToUTF8(s));
    Result := 1;
  end
  else
    lua_pop(L, parameters);
end;

function full_access(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
  size: integer;
  op: dword;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 2 then
  begin
    address := lua_toaddress(L, 1);

    size := lua_tointeger(L, 2);

    lua_pop(L, lua_gettop(l));

    if virtualprotectex(processhandle, pointer(address), size, PAGE_EXECUTE_READWRITE, op) then
      lua_pushboolean(L, True)
    else
      lua_pushboolean(L, False);

    Result := 1;
  end;
end;

function lua_set_memory_protection(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  address: ptruint;
  size: integer;
  prot: dword;
  op: dword;
  R, W, X: boolean;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 3 then
  begin
    address := lua_toaddress(L, 1);
    size := lua_tointeger(L, 2);
    if lua_istable(L, 3) then
    begin
      lua_pushstring(L, 'R');
      lua_gettable(L, 3);
      if lua_isnil(L, -1) then
        r := False
      else
        r := lua_toboolean(L, -1);
      lua_pop(L, 1);

      lua_pushstring(L, 'W');
      lua_gettable(L, 3);
      if lua_isnil(L, -1) then
        w := False
      else
        w := lua_toboolean(L, -1);
      lua_pop(L, 1);

      lua_pushstring(L, 'X');
      lua_gettable(L, 3);
      if lua_isnil(L, -1) then
        x := False
      else
        x := lua_toboolean(L, -1);
      lua_pop(L, 1);

      if (not system_supports_writable_executable_memory) and (w and x) then
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L,
          'This system does not support writable executable memory.  Tip: Pause the process, make writable, write, make executable, continue');
        exit(2);
      end;

      prot := PAGE_NOACCESS;
      if (r or w or x) then
      begin
        if not w and not x then
          prot := PAGE_READONLY
        else
        if w and not x then
          prot := PAGE_READWRITE
        else
        if not w and x then
          prot := PAGE_EXECUTE_READ
        else
        if w and x then
          prot := PAGE_EXECUTE_READWRITE;
      end;
    end
    else
    if lua_isnumber(L, 3) then
      prot := lua_tointeger(L, 3)
    else
    begin
      lua_pushboolean(L, False);
      lua_pushstring(L, 'Unexpected type for memory protection');
      exit(2);
    end;

    lua_pop(L, lua_gettop(l));

    if virtualprotectex(processhandle, pointer(address), size, prot, op) then
    begin
      lua_pushboolean(L, True);
      lua_pushinteger(L, op);
    end
    else
      lua_pushboolean(L, False);

    Result := 1;
  end;
end;

function get_window_list_lua(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  s: TStrings;
  i, j: integer;
  pid: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    s := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(l));
    if (s <> nil) and (s is TStrings) then
    begin
      GetWindowList(s);
      sanitize_process_list(s);

    end
    else
    begin
      lua_pushstring(L, rs_get_process_list_the_provided_list_object_is_not_valid);
      lua_error(L);
    end;
  end
  else
  begin
    s := TStringList.Create;
    GetWindowList(s);
    sanitize_process_list(s);

    lua_newtable(L);

    for i := 0 to s.Count - 1 do
    begin
      if TryStrToInt('0x' + copy(s[i], 1, 8), pid) then
      begin
        lua_pushinteger(L, pid);
        lua_gettable(L, 1);

        if lua_isnil(L, -1) then
        begin
          j := lua_gettop(L);

          lua_pop(L, 1);
          lua_pushinteger(L, pid);
          lua_newtable(L);
          lua_settable(L, 1);

          lua_pushinteger(L, pid);
          lua_gettable(L, 1);
        end;

        j := lua_objlen(L, -1);
        lua_pushinteger(L, j + 1);
        lua_pushstring(L, copy(s[i], 10, length(s[i])));
        lua_settable(L, -3);

        lua_pop(L, 1);
      end;
    end;

    s.Free;

    Result := 1;
  end;
end;

function get_processlist_lua(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  s: TStrings;
  i: integer;
  pid: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    s := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(l));
    if (s <> nil) and (s is TStrings) then
      GetProcessList(s, False, True)
    else
    begin
      lua_pushstring(L, rs_get_process_list_the_provided_list_object_is_not_valid);
      lua_error(L);
    end;
  end
  else
  begin
    s := TStringList.Create;
    GetProcessList(s, False, True);

    lua_newtable(L);

    for i := 0 to s.Count - 1 do
    begin
      if TryStrToInt('0x' + copy(s[i], 1, 8), pid) then
      begin
        lua_pushinteger(L, pid);
        lua_pushstring(L, copy(s[i], 10, length(s[i])));
        lua_settable(L, 1);
      end;
    end;
    s.Free;

    Result := 1;
  end;
end;

function get_threadlist_lua(L: PLua_state): integer; cdecl;
var
  parameters: integer;
  s: TStrings;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    s := lua_to_ce_user_data(L, 1);
    lua_pop(L, lua_gettop(l));
    if (s <> nil) and (s is TStrings) then
      get_thread_list(s)
    else
    begin
      lua_pushstring(L, rs_get_threadlist_the_provided_list_object_is_not_valid);
      lua_error(L);
    end;
  end
  else
    lua_pop(L, lua_gettop(l));
end;

function lua_load_table(L: Plua_State): integer; cdecl;
var
  filename: string = '';
  parameters: integer;
  merge: boolean;
  doc: TXMLDocument;
  s: Tstream;
  ignoreluascriptdialog: boolean;
begin
  Result := 0;
  s := nil;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    if lua_isstring(L, 1) then
    begin
      filename := Lua_ToString(L, 1);
      if (not fileexists(filename)) and (fileexists(wincptoutf8(filename))) then
        filename := wincptoutf8(filename);
    end
    else
    begin
      s := lua_to_ce_user_data(L, 1);
      if s = nil then
        exit;
    end;

    if parameters >= 2 then
      merge := lua_toboolean(L, 2)
    else
      merge := False;

    try

      if s <> nil then
      begin
        ignoreluascriptdialog := False;
        if parameters >= 3 then
          ignoreluascriptdialog := lua_toboolean(L, 3);

        ReadXMLFile(doc, s);
        loadxml(doc, merge, ignoreluascriptdialog);
      end
      else
        load_table(filename, merge);

      lua_pushboolean(L, True);
      Result := 1;
    except
      on e: Exception do
      begin
        lua_pushboolean(L, False);
        lua_pushstring(L, e.message);
        Result := 2;
      end
    end;
  end;
end;

function lua_save_table(L: Plua_State): integer; cdecl;
var
  filename: string;
  s: tstream = nil;
  parameters: integer;
  protect: boolean;
  dont_deactivate_designer_forms: boolean;
  doc: TXMLDocument;
begin
  Result := 0;

  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    if lua_isstring(L, 1) then
    begin
      filename := Lua_ToString(L, 1);
    end
    else
    begin
      s := lua_to_ce_user_data(L, 1);
      if s = nil then
        exit;

      if not (s is TStream) then
        exit;
    end;

    if parameters >= 2 then
      protect := lua_toboolean(L, 2)
    else
      protect := False;

    if parameters >= 3 then
      dont_deactivate_designer_forms := lua_toboolean(L, 3)
    else
      dont_deactivate_designer_forms := True;

    if s <> nil then
    begin
      doc := TXMLDocument.Create;
      try
        save_xml(doc, dont_deactivate_designer_forms, True);
        WriteXMLFile(doc, s);
        lua_pushboolean(L, True);
        Result := 1;
      except
        on e: Exception do
        begin
          lua_pushboolean(L, False);
          lua_pushstring(L, e.message);
          Result := 2;
        end
      end;

      doc.Free;
    end
    else
    begin
      try
        save_table(filename, protect, dont_deactivate_designer_forms);
        lua_pushboolean(L, True);
        Result := 1;
      except
        on e: Exception do
        begin
          lua_pushboolean(L, False);
          lua_pushstring(L, e.message);
          Result := 2;
        end
      end;
    end;

  end;
end;

function lua_sign_table(L: Plua_State): integer; cdecl;
var
  filename: string;
begin
  {$ifdef windows}
  if lua_gettop(L)>0 then
  begin
    filename:=Lua_ToString(L,1);

    if FileExists(filename) then
    begin
      try
        sign_table_file(filename);
        lua_pushboolean(L,true);
        exit(1);
      except
        on e: exception do
        begin
          lua_pushboolean(L,false);
          lua_pushstring(L,e.message);
          exit(2);
        end;
      end;
    end
    else
    begin
      lua_pushboolean(L,false);
      lua_pushstring(L,filename+' not found');
      exit(2);
    end;
  end
  else
  begin
    lua_pushboolean(L,false);
    lua_pushstring(L, rs_incorrect_number_of_parameters);
    exit(2);
  end;
{$else}
  lua_pushboolean(L, False);
  lua_pushstring(L, 'This version does not support signing yet');
  exit(2);
  {$endif}
end;

function lua_detach_if_possible(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  detach_if_possible;
  lua_pop(L, lua_gettop(L));
end;

function getComment(L: PLua_state): integer; cdecl;
var
  address: ptruint;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    address := lua_toaddress(L, 1);

    lua_pushstring(L, dassemblercomments.comments[address]);
    Result := 1;
  end;
end;

function setComment(L: PLua_state): integer; cdecl;
var
  address: ptruint;
  comment: string;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    address := lua_toaddress(L, 1);

    comment := Lua_ToString(L, 2);

    dassemblercomments.comments[address] := comment;
  end;
end;

function getHeader(L: PLua_state): integer; cdecl;
var
  address: ptruint;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    address := lua_toaddress(L, 1);

    lua_pushstring(L, dassemblercomments.comment_header[address]);
    Result := 1;
  end;
end;

function setHeader(L: PLua_state): integer; cdecl;
var
  address: ptruint;
  Header: string;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    address := lua_toaddress(L, 1);

    Header := Lua_ToString(L, 2);

    dassemblercomments.comment_header[address] := Header;
  end;
end;

function lua_create_class(L: PLua_State): integer; cdecl;
var
  ClassName: string;
  c: TPersistentClass;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    ClassName := Lua_ToString(L, 1);

    c := GetClass(ClassName);

    if c = nil then
    begin
      lua_pushnil(L);
      lua_pushstring(L, ClassName + ' is not available');
      exit(2);
    end;

    luaclass_new_class(L, c.Create);
    Result := 1;
  end;
end;

function lua_create_component_class(L: PLua_State): integer; cdecl;
var
  ClassName: string;
  owner: TComponent;

  c: TPersistentClass;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    ClassName := Lua_ToString(L, 1);
    c := GetClass(ClassName);

    if c = nil then
    begin
      lua_pushnil(L);
      lua_pushstring(L, ClassName + ' is not available');
      exit(2);
    end;

    owner := lua_to_ce_user_data(L, 2);
    luaclass_new_class(L, TComponentClass(c).Create(owner));
    Result := 1;
  end;
end;

function open_lua_server(L: PLua_State): integer; cdecl;
var
  Name: string;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=1 then
    name:=Lua_ToString(L, 1)
  else
    name:='debloatenginebla';

  if not luaserver_exists(name) then
    t_lua_server.create(name);
{$ENDIF}
end;

function lua_register_auto_assembler_command(L: PLua_State): integer; cdecl;
var
  command: string;
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;

  if lua_gettop(L) = 2 then
  begin
    if lua_isstring(L, 1) then
    begin
      command := Lua_ToString(L, 1);

      if lua_isfunction(L, 2) then
      begin
        f := luaL_ref(L, LUA_REGISTRYINDEX);

        lc := t_lua_caller.Create;
        lc.luaroutineIndex := f;
      end
      else
      if lua_isstring(L, 2) then
      begin
        routine := lua_tostring(L, 2);
        lc := t_lua_caller.Create;
        lc.luaroutine := routine;
      end
      else
        exit;

      register_auto_assembler_command(command, lc.auto_assembler_callback);
    end;

  end;

end;

function lua_unregister_auto_assembler_command(L: PLua_State): integer; cdecl;
var
  command: string;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    command := Lua_ToString(L, 1);
    unregister_auto_assembler_command(command);
  end;
end;

function lua_register_symbol_lookup_callback(L: PLua_State): integer; cdecl;
var
  f: integer;
  sltype: t_symbol_lookup_callback_point;
  routine: string;
  lc: t_lua_caller;
  i: integer;
begin
  Result := 0;

  if lua_gettop(L) = 2 then
  begin
    if lua_isnumber(L, 2) then sltype := t_symbol_lookup_callback_point(lua_tointeger(L, 2))
    else
      exit;
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    i := register_symbol_lookup_callback(lc.symbol_lookup_callback, sltype);

    lua_pushinteger(L, lua_integer(i));
    Result := 1;
  end;

end;

function lua_unregister_symbol_lookup_callback(L: PLua_State): integer; cdecl;
var
  id: integer;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
    unregister_symbol_lookup_callback(lua_tointeger(L, 1));
end;

function lua_register_address_lookup_callback(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;

  if lua_gettop(L) = 1 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    lua_pushinteger(L, register_address_lookup_callback(lc.address_lookup_callback));
    Result := 1;
  end;

end;

function lua_unregister_address_lookup_callback(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
    unregister_address_lookup_callback(lua_tointeger(L, 1));
end;

function lua_register_structure_and_element_list_callback(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;
  lc, lc2: t_lua_caller;
begin
  Result := 0;

  if lua_gettop(L) >= 2 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    if lua_isfunction(L, 2) then
    begin
      lua_pushvalue(L, 2);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc2 := t_lua_caller.Create;
      lc2.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 2) then
    begin
      routine := lua_tostring(L, 2);
      lc2 := t_lua_caller.Create;
      lc2.luaroutine := routine;
    end
    else
      exit;

    lua_pushinteger(L, register_structure_and_element_list_callback(
      lc.structure_list_callback, lc2.element_list_callback));
    Result := 1;
  end;

end;

function lua_unregister_structure_and_element_list_callback(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
    unregister_structure_and_element_list_callback(lua_tointeger(L, 1));
end;

function lua_register_speedhack_callbacks(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;
  lc, lc2: t_lua_caller;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    if lua_isfunction(L, 2) then
    begin
      lua_pushvalue(L, 2);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc2 := t_lua_caller.Create;
      lc2.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 2) then
    begin
      routine := lua_tostring(L, 2);
      lc2 := t_lua_caller.Create;
      lc2.luaroutine := routine;
    end
    else
      exit;

    lua_pushinteger(L, register_speedhack_callbacks(lc.speed_hack_on_activate,
      lc2.speed_hack_set_speed_event));
    Result := 1;
  end;

end;

function lua_unregister_speedhack_callbacks(L: PLua_State): integer; cdecl;
var
  i: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    i := lua_tointeger(L, 1);
    unregister_speedhack_callbacks(i);
  end;
end;

function lua_register_global_disassemble_override(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;

  if lua_gettop(L) = 1 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    lua_pushinteger(L, register_global_disassemble_override(lc.disassemble_event));
    Result := 1;
  end;

end;

function lua_unregister_global_disassemble_override(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
    unregister_global_disassemble_override(lua_tointeger(L, 1));
end;

function lua_register_structure_dissect_override(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;
  lc: t_lua_caller;
  m: Tmethod;
begin
  Result := 0;

  if lua_gettop(L) = 1 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    lua_pushinteger(L, register_structure_dissect_override(lc.structure_dissect_event));
    Result := 1;
  end;
end;

function lua_unregister_structure_dissect_override(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
    unregister_structure_dissect_override(lua_tointeger(L, 1));
end;

function lua_register_structure_name_lookup(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;

  if lua_gettop(L) = 1 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    lua_pushinteger(L, register_structure_name_lookup(lc.structure_name_lookup));
    Result := 1;
  end;
end;

function lua_unregister_structure_name_lookup(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
    unregister_structure_name_lookup(lua_tointeger(L, 1));
end;

function lua_register_global_structure_list_update_notification(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;

  if lua_gettop(L) = 1 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    lua_pushinteger(L, register_global_structure_list_update_notification(lc.notify_event));
    Result := 1;
  end;
end;

function lua_unregister_global_structure_list_update_notification(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
    unregister_global_structure_list_update_notification(lua_tointeger(L, 1));
end;

function lua_register_assembler(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;
  lc: t_lua_caller;
begin
  Result := 0;

  if lua_gettop(L) = 1 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, 1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    lua_pushinteger(L, register_assembler(lc.assembler_event));
    Result := 1;
  end;
end;

function lua_unregister_assembler(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
    unregister_assembler(lua_tointeger(L, 1));
end;

function lua_register_auto_assembler_prologue(L: PLua_State): integer; cdecl;
var
  f: integer;
  routine: string;
  lc: t_lua_caller;
  postaob: boolean;
begin
  Result := 0;

  if lua_gettop(L) >= 1 then
  begin
    if lua_isfunction(L, 1) then
    begin
      lua_pushvalue(L, 1);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 1) then
    begin
      routine := lua_tostring(L, -1);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    if lua_gettop(L) = 2 then
      postaob := lua_toboolean(L, 2)
    else
      postaob := False;

    lua_pushinteger(L, register_auto_assembler_prologue(lc.auto_assembler_prologue_event,
      postaob));
    Result := 1;
  end;
end;

function lua_unregister_auto_assembler_prologue(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
    unregister_auto_assembler_prologue(lua_tointeger(L, 1));
end;

function lua_short_cut_to_text(L: PLua_State): integer; cdecl;
begin
  if lua_gettop(L) > 0 then
  begin
    lua_pushstring(L, ShortCutToText(TShortCut(lua_tointeger(L, 1))));
    Result := 1;
  end
  else
    Result := 0;
end;

function lua_text_to_short_cut(L: PLua_State): integer; cdecl;
begin
  if lua_gettop(L) > 0 then
  begin
    lua_pushinteger(L, TextToShortCut(Lua_ToString(L, 1)));
    Result := 1;
  end
  else
    Result := 0;
end;

function lua_output_debug_string(L: PLua_State): integer; cdecl;
begin
  if lua_gettop(L) > 0 then
    OutputDebugString(PChar(Lua_ToString(L, 1)));

  Result := 0;
end;

function get_user_registry_environment_variable(L: PLua_State): integer; cdecl;
var
  Name: string;
  r: Tregistry;
begin
  Result := 0;
  if lua_gettop(L) > 0 then
  begin
    Name := Lua_ToString(L, 1);

    r := tregistry.Create;
    try
      r.RootKey := HKEY_CURRENT_USER;
      if r.OpenKey('\Environment', False) then
      begin
        if r.ValueExists(Name) then
        begin
          lua_pushstring(L, r.ReadString(Name));
          Result := 1;
        end;
      end;
    finally
      r.Free;
    end;

  end;
end;

function set_user_registry_environment_variable(L: PLua_State): integer; cdecl;
var
  Name, Value: string;
  r: tregistry;
begin
  Result := 0;
  if lua_gettop(L) > 1 then
  begin
    Name := Lua_ToString(L, 1);
    Value := Lua_ToString(L, 2);

    r := tregistry.Create;
    try
      r.RootKey := HKEY_CURRENT_USER;
      if r.OpenKey('\Environment', False) then
        r.WriteString(Name, Value);
    finally
      r.Free;
    end;
  end;
end;

function broadcast_environment_update(L: PLua_State): integer; cdecl;
  {$if FPC_FULLVERSION<=30002}
var
  rv: DWORD;
  {$else}
var rv: DWORD_PTR;
{$endif}
begin
  Result := 0;

  {$IFDEF windows}
  SendMessageTimeout(HWND_BROADCAST, WM_SETTINGCHANGE, 0, LPARAM(pchar('Environment')), SMTO_ABORTIFHUNG, 5000, rv);
{$ENDIF}
end;

{$IFDEF windows}
var winmm: THandle=0;
var PlaySoundA: function (pszSound: LPCSTR; hmod: HModule; fdwSound: DWORD): BOOL; stdcall;
{$ENDIF}

function lua_play_sound(L: PLua_State): integer; cdecl;
const
  SND_NODEFAULT = 2;
  SND_MEMORY = 4;
  SND_LOOP = 8;
  SND_NOSTOP = 16;
  SND_SYNC = 0;
  SND_ASYNC = 1;
  SND_PURGE = 64;
  SND_APPLICATION = 128;
var
  o: TObject;
  ms: TMemorystream;
  playparam: dword;
begin
  Result := 0;

  {$IFDEF windows}
  if lua_gettop(L)>=1 then
  begin
    if winmm=0 then
      winmm:=LoadLibrary('winmm.dll');

    if (winmm<>0) then
    begin
      if not assigned(PlaySoundA) then
        PlaySoundA:=GetProcAddress(winmm,'PlaySoundA');

      if assigned(PlaySoundA) then
      begin
        if lua_isuserdata(L,1) then
        begin
          o:=lua_to_ce_user_data(L, 1);

          if o is t_luafile then
            ms:=t_luafile(o).stream
          else
          if o is TMemoryStream then
            ms:=TMemoryStream(o)
          else
            raise exception.create(rs_play_sound_the_parameter_must_be_a_table_file_or_a_memory_stream);

          playparam:=SND_MEMORY;
          if (lua_gettop(L)>=2) and lua_toboolean(L,2) then
            playparam:=playparam or SND_SYNC
          else
            playparam:=playparam or SND_ASYNC;

          PlaySoundA(ms.Memory, 0, playparam);
        end;

      end;
    end;
  end;
{$ENDIF}

end;

function createRef(L: PLua_State): integer; cdecl;
begin
  lua_pushinteger(L, luaL_ref(L, LUA_REGISTRYINDEX));
  Result := 1;
end;

function getRef(L: PLua_State): integer; cdecl;
begin
  lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, lua_tointeger(L, 1));
  Result := 1;
end;

function destroy_ref(L: PLua_State): integer; cdecl;
begin
  luaL_unref(L, LUA_REGISTRYINDEX, lua_tointeger(L, 1));
  Result := 0;
end;

function activate_protection(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) = 0 then
    protect_me
  else
    protect_me(lua_tointeger(L, 1));
end;

function get_lua_engine(L: PLua_State): integer; cdecl;
begin
  if frm_lua_engine = nil then
    frm_lua_engine := tfrm_lua_engine.Create(application);

  luaclass_new_class(L, frm_lua_engine);
  Result := 1;
end;

function create_lua_engine(L: PLua_State): integer; cdecl;
var
  f: tfrm_lua_engine;
begin
  f := tfrm_lua_engine.Create(application);

  if frm_lua_engine <> nil then
    f.mi_view.Visible := False
  else
    frm_lua_engine := f;

  luaclass_new_class(L, f);
  Result := 1;
end;

function getApplication(L: PLua_State): integer; cdecl;
begin
  luaclass_new_class(L, application);
  Result := 1;
end;

function lua_string_to_md5_string(L: PLua_State): integer; cdecl;
var
  msg: pchar;
  size: size_t;
begin
  if lua_gettop(L) = 1 then
  begin
    msg := lua_tolstring(L, 1, @size);
    lua_pushstring(L, MD5Print(MD5Buffer(msg^, size)));
    Result := 1;
  end
  else
    Result := 0;
end;

function lua_convert_key_combo_to_string(L: PLua_State): integer; cdecl;
var
  keycombo: t_key_combo;
  keycount: integer;
  i: integer;
begin
  zeromemory(@keycombo, sizeof(keycombo));
  keycount := min(lua_gettop(L), 5);

  if (keycount = 1) and lua_istable(L, 1) then
  begin
    for i := 0 to 4 do
    begin
      lua_pushinteger(L, i + 1);
      lua_gettable(L, 1);
      if lua_isnil(L, -1) then
      begin
        lua_pop(L, 1);
        break;
      end
      else
      begin
        keycombo[i] := lua_tointeger(L, -1);
        lua_pop(L, 1);
      end;
    end;

  end
  else
  begin
    for i := 0 to keycount - 1 do
      keycombo[i] := lua_tointeger(L, i + 1);
  end;

  lua_pushstring(L, convert_key_combo_to_string(keycombo));
  Result := 1;
end;

function restore_se_debug_privilege(L: PLua_State): integer; cdecl;
  {$IFDEF windows}
var
  tp: TTokenPrivileges;
  prev: TTokenPrivileges;
  returnlength: dword;
  tokenhandle: thandle;
{$ENDIF}
begin
  Result := 0;
  {$IFDEF windows}
  if ownprocesshandle <> 0 then
  begin
    if OpenProcessToken(ownprocesshandle, TOKEN_QUERY or TOKEN_ADJUST_PRIVILEGES, tokenhandle) then
    begin
      ZeroMemory(@tp, sizeof(tp));

      if lookupPrivilegeValue(nil, 'SeDebugPrivilege', tp.Privileges[0].Luid) then
      begin
        tp.Privileges[0].Attributes := SE_PRIVILEGE_ENABLED;
        tp.PrivilegeCount := 1;
        if AdjustTokenPrivileges(tokenhandle, False, tp, sizeof(tp),  prev, returnlength) then
        begin
          lua_pushboolean(L, true);
          result:=1;
        end

      end;

      closehandle(tokenhandle);
    end;

  end;
{$ENDIF}
end;

function lua_frexp(L: PLua_State): integer; cdecl;
var
  d: float;
  m: float;
  e: integer;
begin
  Result := 0;
  if lua_gettop(l) >= 1 then
  begin
    d := lua_tonumber(L, 1);
    Frexp(d, m, e);

    lua_pushnumber(l, m);
    lua_pushnumber(l, e);
    Result := 2;
  end
  else
  begin
    lua_pushstring(L, rs_number_required);
    lua_error(L);
  end;
end;

function lua_cosh(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(l) >= 1 then
  begin
    lua_pushnumber(L, cosh(lua_tonumber(L, 1)));
    Result := 1;
  end
  else
  begin
    lua_pushstring(L, rs_number_required);
    lua_error(L);
  end;
end;

function lua_sinh(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(l) >= 1 then
  begin
    lua_pushnumber(L, sinh(lua_tonumber(L, 1)));
    Result := 1;
  end
  else
  begin
    lua_pushstring(L, rs_number_required);
    lua_error(L);
  end;
end;

function lua_tanh(L: PLua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(l) >= 1 then
  begin
    lua_pushnumber(L, tanh(lua_tonumber(L, 1)));
    Result := 1;
  end
  else
  begin
    lua_pushstring(L, rs_number_required);
    lua_error(L);
  end;
end;

function lua_get_translation_folder(L: PLua_State): integer; cdecl;
begin
  lua_pushstring(L, translationfilepath);
  Result := 1;
end;

function lua_load_po_file(L: PLua_State): integer; cdecl;
var
  po_file: TPOFile;
  filename: string;
  postrings: TStringList;
begin
  if lua_gettop(L) >= 1 then
  begin
    postrings := TStringList.Create;
    try
      filename := Lua_ToString(L, 1);
      postrings.LoadFromFile(filename
        {$if FPC_FULLVERSION>=030200}
        , True
  {$endif}
        );
      if assigned(LRSTranslator) then
      begin
        if (LRSTranslator is TPOTranslator) then
        begin
          po_file := TPOTranslator(LRSTranslator).po_file;
          po_file.ReadPOText(postrings.Text);
        end;
      end;
      lua_pushboolean(L, True);
    except
      lua_pushboolean(L, False);
    end;
    postrings.Free;
    Result := 1;
  end
  else
    Result := 0;
end;

function lua_translateid(L: PLua_state): integer; cdecl;
var
  po_file: TPOFile;
  id, orig: string;
  r: string;
begin
  if lua_gettop(L) >= 1 then
  begin
    id := Lua_ToString(L, 1);

    if lua_gettop(L) >= 2 then
      orig := Lua_ToString(L, 2)
    else
      orig := '';

    r := orig;

    if assigned(LRSTranslator) then
    begin
      if (LRSTranslator is TPOTranslator) then
      begin
        po_file := TPOTranslator(LRSTranslator).po_file;

        if assigned(po_file) then
          r := po_file.Translate(id, orig);
      end;
    end;

    {$ifdef altname}
    r:=altnamer(r);
{$endif}

    lua_pushstring(L, r);
    Result := 1;
  end
  else
    Result := 0;
end;

function lua_translate(L: PLua_state): integer; cdecl;
var
  s: string;
  po_file: TPOFile;
  r: string;

  z: TStringList;
begin
  if lua_gettop(L) >= 1 then
  begin
    r := Lua_ToString(L, 1);

    if assigned(LRSTranslator) then
    begin
      if (LRSTranslator is TPOTranslator) then
      begin
        po_file := TPOTranslator(LRSTranslator).po_file;

        if assigned(po_file) then
          r := po_file.Translate('', r);
      end;
    end;

    {$ifdef altname}
    r:=altnamer(r);
{$endif}

    lua_pushstring(L, r);
    Result := 1;
  end
  else
    Result := 1;
end;

function lua_register_bin_util(L: PLua_state): integer; cdecl;
var
  Name, description: string;
  path: string;
  prefix: string;
  as_param: string;
  ld_param: string;
  objdump_param: string;
  disassembler_comment_char: string;

  bu: t_bin_utils;

  mi_bu: TMenuItem;
  on_disassemble: integer;
  arch: string;

  i: integer;
begin
  Result := 0;
  if (lua_gettop(L) > 0) and (lua_istable(L, 1)) then
  begin
    lua_pushstring(L, 'Name');
    lua_gettable(L, 1);

    if lua_isnil(L, -1) then
      Name := 'No name'
    else
      Name := Lua_ToString(L, -1);

    lua_pop(L, 1);

    lua_pushstring(L, 'Description');
    lua_gettable(L, 1);

    if lua_isnil(L, -1) then
      description := ''
    else
      description := Lua_ToString(L, -1);

    lua_pop(L, 1);

    lua_pushstring(L, 'Path');
    lua_gettable(L, 1);

    if lua_isnil(L, -1) then
      path := ''
    else
      path := Lua_ToString(L, -1);

    lua_pop(L, 1);

    lua_pushstring(L, 'Prefix');
    lua_gettable(L, 1);

    if lua_isnil(L, -1) then
      prefix := ''
    else
      prefix := Lua_ToString(L, -1);

    lua_pop(L, 1);

    lua_pushstring(L, 'OnDisassemble');
    lua_gettable(L, 1);

    i := lua_gettop(L);
    if lua_isnil(L, -1) then
    begin
      on_disassemble := 0;
      lua_pop(L, 1);
    end
    else
      on_disassemble := luaL_ref(L, LUA_REGISTRYINDEX);

    lua_pushstring(L, 'Architecture');
    lua_gettable(L, 1);

    if lua_isnil(L, -1) then
      arch := ''
    else
      arch := Lua_ToString(L, -1);

    lua_pop(L, 1);

    lua_pushstring(L, 'ASParam');
    lua_gettable(L, 1);

    if lua_isnil(L, -1) then
      as_param := ''
    else
      as_param := Lua_ToString(L, -1);

    lua_pop(L, 1);

    lua_pushstring(L, 'LDParam');
    lua_gettable(L, 1);

    if lua_isnil(L, -1) then
      ld_param := ''
    else
      ld_param := Lua_ToString(L, -1);

    lua_pop(L, 1);

    lua_pushstring(L, 'OBJDUMPParam');
    lua_gettable(L, 1);

    if lua_isnil(L, -1) then
      objdump_param := ''
    else
      objdump_param := Lua_ToString(L, -1);

    lua_pop(L, 1);

    lua_pushstring(L, 'DisassemblerCommentChar');
    lua_gettable(L, 1);

    if lua_isnil(L, -1) then
      disassembler_comment_char := ''
    else
      disassembler_comment_char := Lua_ToString(L, -1);

    lua_pop(L, 1);

    bu := t_bin_utils.Create;

    bu.Name := Name;
    bu.description := description;
    bu.prefix := prefix;
    bu.path := path;
    bu.on_disassemble := on_disassemble;
    bu.arch := Arch;
    bu.as_param := as_param;
    bu.ld_param := ld_param;
    bu.objdump_param := objdump_param;
    bu.disassembler_comment_char := disassembler_comment_char;

    binutilslist.add(bu);

    mi_bu := TMenuItem.Create(memory_browser.mi_bin_utils);
    if bu.description <> '' then
      mi_bu.Caption := bu.Name + ' - ' + bu.description
    else
      mi_bu.Caption := bu.Name;

    mi_bu.Tag := binutilslist.Count - 1;
    mi_bu.AutoCheck := True;
    mi_bu.RadioItem := True;
    mi_bu.OnClick := memory_browser.mi_binutils_select.OnClick;

    memory_browser.mi_bin_utils.Add(mi_bu);

    if binutilslist.Count > 0 then
    begin
      memory_browser.mi_bin_utils.Visible := True;
      memory_browser.mi_gnu_assembler.Visible := True;
    end;
  end;
end;

function set_pointer_size(L: PLua_state): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
    processhandler.override_pointer_size(lua_tointeger(L, 1));

  Result := 0;
end;

function getPointerSize(L: PLua_state): integer; cdecl;
begin
  lua_pushinteger(L, processhandler.pointersize);
  Result := 1;
end;

function get_debug_context(L: PLua_state): integer; cdecl;
var
  extraregs: boolean;
begin
  Result := 1;
  if lua_gettop(L) >= 1 then
    extraregs := lua_toboolean(L, 1)
  else
    extraregs := False;

  if (debuggerthread <> nil) and (debuggerthread.is_waiting_to_continue) and
    (debuggerthread.CurrentThread <> nil) then
  begin
    lua_set_current_context_state(debuggerthread.CurrentThread.ThreadId,
      debuggerthread.CurrentThread.context, extraregs);
    lua_pushboolean(L, True);
  end
  else
    lua_pushboolean(L, False);

end;

function setDebugContext(L: PLua_state): integer; cdecl;
var
  extraregs: boolean;
begin
  Result := 1;
  if lua_gettop(L) >= 1 then
    extraregs := lua_toboolean(L, 1)
  else
    extraregs := False;

  if (debuggerthread <> nil) and (debuggerthread.is_waiting_to_continue) and
    (debuggerthread.CurrentThread <> nil) then
  begin
    lua_get_new_context_state(debuggerthread.CurrentThread.context, extraregs);
    lua_pushboolean(L, True);
  end
  else
    lua_pushboolean(L, False);
end;

function debug_update_gui(L: PLua_state): integer; cdecl;
begin
  Result := 0;
  if (debuggerthread <> nil) and (debuggerthread.is_waiting_to_continue) and
    (debuggerthread.CurrentThread <> nil) then
  begin
    debuggerthread.CurrentThread.update_memory_browser_context;
    memory_browser.update_debug_context(debuggerthread.CurrentThread.handle,
      debuggerthread.CurrentThread.ThreadID, False);
  end;
end;

function create_execute_method_stub(L: PLua_state): integer; cdecl;
var
  callmethod: integer;
  address: ptruint;
  paramcount: integer;

  i, j: integer;

  s: TStringList;
  valuetype: integer;

  stackalloc: integer;

  instancereg: integer = 1;
  regstr: string;

  stackpointer: integer;

  Value: qword;

  f: single;
  floatdword: dword absolute f;
  d: double;
  doubleqword: qword absolute d;
  z: PDwordArray;

  sai: integer;
  x: ptruint;
  y, wr: dword;

  stubaddress, resultaddress: ptruint;
  disableinfo: t_disable_info;

  r: ptruint;
  dontfree: boolean;
  thread: thandle;

  instance_selector: TStringList = nil;

  valuesize: integer;
  IsInputOnly, is_output_only: boolean;

  parameterlist: array of integer;
begin
  if lua_gettop(L) < 3 then
  begin
    lua_pushnil(L);
    lua_pushstring(L, 'Not enough parameters. Minimum: callmethod, address, instance');
    exit(2);
  end;

  paramcount := lua_gettop(L) - 3;

  callmethod := lua_tointeger(L, 1);
  if callmethod >= 2 then
  begin
    lua_pushnil(L);
    lua_pushstring(L, 'Invalid callmethod:' + IntToStr(callmethod));
    exit(2);
  end;

  address := lua_toaddress(L, 2);
  setlength(parameterlist, 0);

  disableinfo := t_disable_info.Create;

  s := TStringList.Create;

  s.Add('allocXO(stub,4096)');

  s.add('stub:');

  stackpointer := 0;

  if processhandler.is64Bit then
  begin
    s.add('push rbp');
    s.add('mov rbp,rsp');
    s.add('mov [rbp+10],rcx');
    s.add('mov rax,rcx');

    stackalloc := s.add('sub rsp,' + inttohex(align(max(4, paramcount) * 8, $10), 1));
  end
  else
  begin
    s.add('push ebp');
    s.add('mov ebp,esp');
    s.add('mov eax,[ebp+8]');

    stackalloc := s.add('sub esp,' + inttohex(paramcount * 4, 1));
  end;

  if not lua_isnil(L, 3) then
  begin
    if lua_istable(L, 3) then
    begin
      lua_pushstring(L, 'regnr');
      lua_gettable(L, 3);
      if lua_isnil(L, -1) then
      begin
        lua_pushinteger(L, 1);
        lua_gettable(L, 3);
        if not lua_isnil(L, -1) then
          instancereg := lua_tointeger(L, -1)
        else
          instancereg := 1;

        lua_pop(L, 1);
      end
      else
        instanceReg := lua_tointeger(L, -1);

      lua_pop(L, 1);
    end
    else
      instanceReg := 1;

    case instancereg of
      0: regstr := 'rax';
      1:
      begin
        regstr := 'rcx';
        if processhandler.is64Bit then
        begin
          stackpointer := 1;
        end;
      end;
      2: regstr := 'rdx';
      3: regstr := 'rbx';
      4: regstr := 'rsp';
      5: regstr := 'rbp';
      6: regstr := 'rsi';
      7: regstr := 'rdi';
      8: regstr := 'r8';
      9: regstr := 'r9';
      10: regstr := 'r10';
      11: regstr := 'r11';
      12: regstr := 'r12';
      13: regstr := 'r13';
      14: regstr := 'r14';
      15: regstr := 'r15';
    end;

    if not processhandler.is64Bit then
    begin
      if instancereg >= 8 then raise Exception.Create('Invalid instance register');
      regstr[1] := 'e';
    end;

    instance_selector := TStringList.Create;
    if processhandler.is64bit then
    begin
      instance_selector.add('mov eax,[rbp+10]');
      instance_selector.add('mov ' + regstr + ',[rax]');
      s.add('add rax,8');
    end
    else
    begin
      instance_selector.add('mov eax,[ebp+8]');
      instance_selector.add('mov ' + regstr + ',[eax]');
      s.add('add eax,4');
    end;

    setlength(parameterlist, length(parameterlist) + 1);
    parameterlist[length(parameterlist) - 1] := 0;
  end;

  try
    for i := 4 to lua_gettop(L) do
    begin
      valuetype := 0;
      valuesize := 0;
      IsInputOnly := False;
      is_output_only := False;
      if lua_istable(l, i) then
      begin
        lua_pushstring(L, 'type');
        lua_gettable(L, i);

        if lua_isnil(L, -1) then
          valuetype := 5
        else
          valuetype := lua_tointeger(L, -1);

        lua_pop(L, 1);

        if valuetype = 5 then
        begin

          lua_pushstring(L, 'size');
          lua_gettable(L, i);
          if not lua_isnil(L, -1) then
            valuesize := lua_tointeger(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'isOutputOnly');
          lua_gettable(L, i);
          if not lua_isnil(L, -1) then
            is_output_only := lua_toboolean(L, -1);
          lua_pop(L, 1);

          lua_pushstring(L, 'isInputOnly');
          lua_gettable(L, i);
          if not lua_isnil(L, -1) then
            is_output_only := lua_toboolean(L, -1);
          lua_pop(L, 1);
        end;
      end
      else
      if lua_isinteger(L, i) then
        valuetype := lua_tointeger(L, i)
      else
      begin
        lua_pushnil(L);
        lua_pushstring(L, 'Unknown type for param ' + IntToStr(i));
        exit(2);
      end;

      case valuetype of
        0, 3, 4, 5:
        begin
          if processhandler.is64Bit then
          begin
            case stackpointer of
              0: s.add('mov rcx,[rax+' + inttohex(stackpointer * 8, 2) + ']');
              1: s.add('mov rdx,[rax+' + inttohex(stackpointer * 8, 2) + ']');
              2: s.add('mov r8,[rax+' + inttohex(stackpointer * 8, 2) + ']');
              3: s.add('mov r9,[rax+' + inttohex(stackpointer * 8, 2) + ']');
              else
              begin
                s.add('mov rbx,[rax+' + inttohex(stackpointer * 8, 2) + ']');
                s.add('mov qword ptr [rsp+' + inttohex(stackpointer * 8, 8) + '],rbx');
              end;
            end;
          end
          else
          begin
            s.add('push [eax+' + inttohex(stackpointer * 4, 2) + ']');
          end;
          Inc(stackpointer);
        end;

        1:
        begin
          if processhandler.is64Bit then
          begin
            if stackpointer < 4 then
            begin
              s.add('movss xmm' + IntToStr(stackpointer) + ',[rax+' + inttohex(stackpointer * 8, 2) + ']');
            end
            else
            begin
              s.add('mov rbx,[rax+' + inttohex(stackpointer * 8, 2) + ']');
              s.add('mov qword ptr [rsp+' + inttohex(stackpointer * 8, 8) + '],rbx');
            end;
          end
          else
          begin
            s.add('mov ebx,[eax+' + inttohex(stackpointer * 4, 2) + ']');
            s.add('mov dword ptr [esp+' + inttohex(stackpointer * 4, 1) + '],ebx');
          end;

          Inc(stackpointer);
        end;

        2:
        begin
          if processhandler.is64Bit then
          begin
            if stackpointer < 4 then
              s.add('movsd xmm' + IntToStr(stackpointer) + ',[rax+' + inttohex(stackpointer * 8, 2) + ']')
            else
            begin
              s.add('mov rbx,[rax+' + inttohex(stackpointer * 8, 2) + ']');
              s.add('mov qword ptr [rsp+' + inttohex(stackpointer * 8, 8) + '],rbx');
            end;
          end
          else
          begin
            s.add('mov ebx,[eax+' + inttohex(stackpointer * 4, 2) + ']');
            s.add('mov dword ptr [esp+' + inttohex(stackpointer * 4, 1) + '],ebx');

            Inc(stackpointer);
            s.add('mov ebx,[eax+' + inttohex(stackpointer * 4, 2) + ']');
            s.add('mov dword ptr [esp+' + inttohex(stackpointer * 4, 1) + '],ebx');
          end;
          Inc(stackpointer);
        end;

        else
        begin
          lua_pushnil(L);
          lua_pushstring(L, 'Invalid parametertype ' + IntToStr(i + 3) + '(' + IntToStr(valuetype) + ')');
          exit(2);
        end;
      end;

      setlength(parameterlist, length(parameterlist) + 1);
      if valuetype = 5 then
      begin
        valuetype := (1 shl 31) or valuesize;
        if is_output_only then valuetype := valuetype or (1 shl 30);
        if IsInputOnly then valuetype := valuetype or (1 shl 29);
      end;
      parameterlist[length(parameterlist) - 1] := valuetype;

    end;

    if not processhandler.is64Bit then
      s[stackalloc] := 'sub esp,' + inttohex(stackpointer * 4, 1);

    if instance_selector <> nil then
    begin
      s.AddStrings(instance_selector);
      FreeAndNil(instance_selector);
    end;
    s.add('call ' + inttohex(address, 8));
    if processhandler.is64Bit then
    begin
      s.add('add rsp,' + inttohex(align(max(4, paramcount) * 8, $10), 1));
      s.add('pop rbp');
      s.add('ret');
    end
    else
    begin
      if callmethod = 1 then
        s.add('add esp,' + inttohex(paramcount * 4, 1));

      s.add('pop ebp');
      s.add('ret 4');
    end;

    if auto_assemble(s, False, True, False, False, disableinfo) then
    begin

      lua_createtable(L, 0, 1);

      for i := 0 to length(disableinfo.allocs) - 1 do
      begin
        if disableinfo.allocs[i].varname = 'stub' then
        begin
          lua_pushstring(L, 'StubAddress');
          lua_pushinteger(L, disableinfo.allocs[i].address);
          lua_settable(L, -3);

          lua_pushstring(L, 'Parameters');
          lua_createtable(L, 0, length(parameterlist));
          for j := 0 to length(parameterlist) - 1 do
          begin
            lua_pushinteger(L, j + 1);
            lua_pushinteger(L, parameterlist[j]);
            lua_settable(L, -3);
          end;

          lua_settable(L, -3);
          break;
        end;
      end;

      exit(1);

    end
    else
      exit(0);
  finally
    s.Free;

    if disableinfo <> nil then
      FreeAndNil(disableinfo);
  end;
end;

function create_execute_code_ex_stub(L: PLua_state): integer; cdecl;
var
  paramcount: integer;
begin
  paramcount := lua_gettop(L);
  if paramcount < 2 then
  begin
    lua_pushnil(L);
    lua_pushstring(L, 'Not enough parameters. Minimum: callmethod, address');
    exit(2);
  end;

  lua_pushnil(L);
  lua_insert(L, 3);
  exit(create_execute_method_stub(L));
end;

function free_execute_code_ex_stub(L: PLua_state): integer; cdecl;
begin
  Result := 0;
end;

function executeMethod(L: PLua_state): integer; cdecl;
var
  callmethod: integer;
  address: ptruint;
  paramcount: integer;

  i: integer;

  s: TStringList;
  floatvalues: TStringList;
  valuetype: integer;

  stackalloc: integer;
  floatvalueallocs: integer;

  instance_value: ptruint;
  instancereg: integer = 1;
  regstr: string;

  stackpointer: integer;

  Value: qword;

  f: single;
  floatdword: dword absolute f;
  d: double;
  doubleqword: qword absolute d;
  z: PDwordArray;

  stringsize: integer;
  str: string;
  wstr: widestring;
  stringallocs: array of pointer;
  sai: integer;
  x: ptruint;
  y, wr: dword;

  stubaddress, resultaddress: ptruint;
  disableinfo: t_disable_info;

  r: ptruint;
  dontfree: boolean;
  timeout: dword;
  thread: thandle;
begin
  if lua_gettop(L) < 4 then
  begin
    lua_pushnil(L);
    lua_pushstring(L, 'Not enough parameters. Minimum: callmethod, timeout, address, instance');
    exit(2);
  end;

  paramcount := lua_gettop(L) - 4;

  setlength(stringallocs, 0);

  callmethod := lua_tointeger(L, 1);
  if callmethod >= 2 then
  begin
    lua_pushnil(L);
    lua_pushstring(L, 'Invalid callmethod:' + IntToStr(callmethod));
    exit(2);
  end;

  if lua_isnil(L, 2) then
    timeout := INFINITE
  else
    timeout := lua_tointeger(L, 2);

  address := lua_toaddress(L, 3);

  disableinfo := t_disable_info.Create;
  s := TStringList.Create;
  floatvalues := TStringList.Create;

  s.Add('allocXO(stub, 4096)');
  if processhandler.is64Bit then
  begin
    floatvalueallocs := s.add('allocXO(addressToCall, 8)');
    s.add('allocNX(result,8)');
  end
  else
  begin
    floatvalueallocs := s.add('allocXO(addressToCall, 4)');
    s.add('allocNX(result,4)');
  end;

  s.add('addressToCall:');
  if processhandler.is64Bit then
    s.add('dq ' + inttohex(address, 8))
  else
    s.add('dd ' + inttohex(address, 8));

  s.add('stub:');
  if processhandler.is64Bit then
    stackalloc := s.add('sub rsp,' + inttohex(align(max(4, paramcount) * 8, $10) + 8, 1))
  else
    stackalloc := s.add('sub esp,' + inttohex(paramcount * 4, 1));

  if not lua_isnil(L, 4) then
  begin
    if lua_istable(L, 4) then
    begin
      lua_pushstring(L, 'regnr');
      lua_gettable(L, 4);
      if lua_isnil(L, -1) then
      begin
        lua_pushinteger(L, 1);
        lua_gettable(L, 4);
        if not lua_isnil(L, -1) then
          instancereg := lua_tointeger(L, -1)
        else
          instancereg := 1;

        lua_pop(L, 1);
      end
      else
        instanceReg := lua_tointeger(L, -1);

      lua_pop(L, 1);

      lua_pushstring(L, 'classinstance');
      lua_gettable(L, 4);
      if lua_isnil(L, -1) then
      begin
        lua_pushinteger(L, 2);
        lua_gettable(L, 4);
        if lua_isnil(L, -1) then
        begin
          lua_pushnil(L);
          lua_pushstring(L, 'Invalid instance');
          exit(2);
        end;

        instance_value := lua_tointeger(L, -1);
        lua_pop(L, 1);
      end
      else
        instance_value := lua_tointeger(L, -1);

      lua_pop(L, 1);

    end
    else
    begin
      instance_value := lua_tointeger(L, 4);
      instanceReg := 1;
    end;

    case instancereg of
      0: regstr := 'rax';
      1: regstr := 'rcx';
      2: regstr := 'rdx';
      3: regstr := 'rbx';
      4: regstr := 'rsp';
      5: regstr := 'rbp';
      6: regstr := 'rsi';
      7: regstr := 'rdi';
      8: regstr := 'r8';
      9: regstr := 'r9';
      10: regstr := 'r10';
      11: regstr := 'r11';
      12: regstr := 'r12';
      13: regstr := 'r13';
      14: regstr := 'r14';
      15: regstr := 'r15';
    end;

    if not processhandler.is64Bit then
    begin
      if instancereg >= 8 then raise Exception.Create('Invalid instance register');
      regstr[1] := 'e';
    end;
    s.add('mov ' + regstr + ',' + inttohex(instance_value, 8));

  end;

  try

    stackpointer := 0;
    for i := 5 to lua_gettop(L) do
    begin
      valuetype := 0;
      if lua_istable(l, i) then
      begin
        lua_pushstring(L, 'type');
        lua_gettable(L, i);
        if lua_isnil(L, -1) then
        begin
          lua_pop(L, 1);
          lua_pushinteger(L, 1);
          lua_gettable(L, i);
          if lua_isnil(L, -1) then
          begin
            lua_pushnil(L);
            lua_pushstring(L, 'Invalid parametertype ' + IntToStr(i + 3));
            exit(2);
          end;
        end;
        valuetype := lua_tointeger(L, -1);
        lua_pop(L, 1);

        lua_pushstring(L, 'value');
        lua_gettable(L, i);
        if lua_isnil(L, -1) then
        begin
          lua_pop(L, 1);
          lua_pushinteger(L, 2);
          lua_gettable(L, i);
          if lua_isnil(L, -1) then
          begin
            lua_pushnil(L);
            lua_pushstring(L, 'Invalid parametervalue ' + IntToStr(i + 3));
            exit(2);
          end;
        end;
      end
      else
      begin
        if lua_type(L, i) = LUA_TSTRING then
          valuetype := 3
        else
        begin
          if lua_isnumber(L, i) then
          begin
            if lua_isinteger(L, i) then
              valuetype := 0
            else
              valuetype := 1;
          end
          else
          begin
            lua_pushnil(L);
            lua_pushstring(L, 'No idea how to handle the type you provided for parameter ' +
              IntToStr(i));
            exit(2);
          end;
        end;
        lua_pushvalue(L, i);
      end;

      case valuetype of
        0, 3, 4:
        begin
          if valuetype in [3..4] then
          begin
            sai := length(stringallocs);
            setlength(stringallocs, sai + 1);

            if valuetype = 3 then
            begin
              str := Lua_ToString(L, -1);
              stringallocs[sai] := virtualallocex(processhandle, nil, length(str) + 1, MEM_COMMIT or
                MEM_RESERVE, PAGE_READWRITE);
              WriteProcessMemory(processhandle, stringallocs[sai], @str[1], length(str) + 1, x);
            end
            else
            begin
              wstr := Lua_ToString(L, -1);
              stringallocs[sai] := virtualallocex(processhandle, nil, length(wstr) * 2 + 2, MEM_COMMIT or
                MEM_RESERVE, PAGE_READWRITE);
              WriteProcessMemory(processhandle, stringallocs[sai], @wstr[1], length(wstr) * 2 + 2, x);
            end;
            Value := ptruint(stringallocs[sai]);
          end
          else
            Value := lua_tointeger(L, -1);

          if processhandler.is64Bit then
          begin
            case stackpointer of
              0: s.add('mov rcx,' + inttohex(Value, 8));
              1: s.add('mov rdx,' + inttohex(Value, 8));
              2: s.add('mov r8,' + inttohex(Value, 8));
              3: s.add('mov r9,' + inttohex(Value, 8));
              else
              begin
                s.add('mov rax,' + inttohex(lua_tointeger(L, -1), 8));
                s.add('mov qword ptr [rsp+' + inttohex(stackpointer * 8, 8) + '],rax');
              end;
            end;
          end
          else
          begin
            s.add('mov dword ptr [esp+' + inttohex(stackpointer * 4, 1) + '],' + inttohex(Value, 8));
          end;
          Inc(stackpointer);
        end;

        1:
        begin
          f := lua_tonumber(L, -1);
          if processhandler.is64Bit then
          begin
            floatvalues.Add('floatvalue' + IntToStr(stackpointer) + ':');
            floatvalues.add('dd ' + inttohex(floatdword, 8));
            if stackpointer < 4 then
            begin
              s.add('movss xmm' + IntToStr(stackpointer) + ',[floatvalue' + IntToStr(stackpointer) + ']');
            end
            else
            begin
              s.add('xor rax,rax');
              s.add('mov eax,[floatvalue' + IntToStr(stackpointer) + ']');
              s.add('mov qword ptr [rsp+' + inttohex(stackpointer * 8, 8) + '],rax');
            end;
          end
          else
            s.add('mov dword ptr [esp+' + inttohex(stackpointer * 4, 1) + '],' + inttohex(floatdword, 8));

          Inc(stackpointer);
        end;

        2:
        begin
          d := lua_tonumber(L, -1);
          if processhandler.is64Bit then
          begin
            floatvalues.Add('floatvalue' + IntToStr(stackpointer) + ':');
            floatvalues.add('dq ' + inttohex(doubleqword, 16));

            if stackpointer < 4 then
              s.add('movsd xmm' + IntToStr(stackpointer) + ',[floatvalue' + IntToStr(stackpointer) + ']')
            else
            begin
              s.add('mov rax,[floatvalue' + IntToStr(stackpointer) + ']');
              s.add('mov qword ptr [rsp+' + inttohex(stackpointer * 8, 8) + '],rax');
            end;
          end
          else
          begin
            z := @doubleqword;
            s.add('mov dword ptr [esp+' + inttohex(stackpointer * 4, 1) + '],' + inttohex(z[0], 8));
            Inc(stackpointer);
            s.add('mov dword ptr [esp+' + inttohex(stackpointer * 4, 1) + '],' + inttohex(z[0], 8));
          end;
          Inc(stackpointer);
        end;

        else
        begin
          lua_pushnil(L);
          lua_pushstring(L, 'Invalid parametertype ' + IntToStr(i + 3) + '(' + IntToStr(valuetype) + ')');
          exit(2);
        end;
      end;

      lua_pop(L, 1);
    end;

    if not processhandler.is64Bit then
      s[stackalloc] := 'sub esp,' + inttohex(stackpointer * 4, 1);

    s.add('call [addressToCall]');
    if processhandler.is64Bit then
    begin
      s.add('mov [result],rax');
      s.add('add rsp,' + inttohex(align(max(4, paramcount) * 8, $10) + 8, 1));
      s.add('ret');
    end
    else
    begin
      s.add('mov [result],eax');

      if callmethod = 1 then
        s.add('add esp,' + inttohex(stackpointer * 4, 1));

      s.add('ret 4');
    end;

    if floatvalues.Count > 0 then
      s.add('align 10,0');

    for i := 0 to floatvalues.Count - 1 do
      s.add(floatvalues[i]);

    dontfree := False;

    if auto_assemble(s, False, True, False, False, disableinfo) then
    begin
      for i := 0 to length(disableinfo.allocs) - 1 do
      begin
        if disableinfo.allocs[i].varname = 'stub' then
          stubaddress := disableinfo.allocs[i].address;

        if disableinfo.allocs[i].varname = 'result' then
          resultaddress := disableinfo.allocs[i].address;
      end;

      thread := CreateRemoteThread(processhandle, nil, 0, pointer(stubaddress), nil, 0, y);

      if (thread <> 0) then
      begin
        dontfree := timeout = 0;

        {$ifdef darwin}
        if macWaitForRemoteThread(thread,timeout) then
          wr:=WAIT_OBJECT_0
        else
          wr:=WAIT_TIMEOUT;
{$endif}
        {$ifdef windows}
        wr:=WaitForSingleObject(thread, timeout);
{$endif}
        if wr = WAIT_OBJECT_0 then
        begin
          if ReadProcessMemory(processhandle, pointer(resultaddress), @r, sizeof(r), x) then
          begin
            lua_pushinteger(L, r);
            exit(1);
          end
          else
          begin
            lua_pushnil(L);
            lua_pushstring(L, 'Failure reading the result address');
            exit(2);
          end;
        end
        else
        if wr = WAIT_TIMEOUT then
        begin
          dontfree := True;
          lua_pushnil(L);
          lua_pushstring(L, 'Execution timeout');
          exit(2);
        end
        else
        begin
          lua_pushnil(L);
          lua_pushstring(L, 'Wait failure');
          exit(2);
        end;

        closehandle(thread);
      end
      else
      begin
        lua_pushnil(L);
        lua_pushstring(L, 'Failure launching thread');
        exit(2);
      end;
    end;
  finally
    s.Free;
    floatvalues.Free;
    disableinfo.Free;

    if (not dontfree) then
    begin
      if stubaddress <> 0 then VirtualFreeEx(processhandle, pointer(stubaddress), 0, MEM_RELEASE);
      if resultaddress <> 0 then VirtualFreeEx(processhandle, pointer(resultaddress),
          0, MEM_RELEASE);
      for i := 0 to length(stringallocs) - 1 do
        VirtualFreeEx(processhandle, pointer(stringallocs[i]), 0, MEM_RELEASE);
    end;

  end;

end;

function execute_code_ex(L: PLua_state): integer; cdecl;
var
  paramcount: integer;
  i: integer;
begin

  paramcount := lua_gettop(L);
  if paramcount < 3 then
  begin
    lua_pushnil(L);
    lua_pushstring(L, 'Not enough parameters. Minimum: callmethod, timeout, address');
    exit(2);
  end;

  lua_pushnil(L);
  lua_insert(L, 4);
  exit(executeMethod(L));
end;

function execute_code(L: PLua_state): integer; cdecl;
var
  s: TStringList;
  Disableinfo: t_disable_info;
  address: ptruint;
  i: integer;
  stubaddress: ptruint;
  resultaddress: ptruint;

  parameter: ptruint;
  timeout: dword;

  thread: thandle;

  r: ptruint;
  x: dword;
  y: ptruint;

  wr: DWORD;
  dontfree: boolean;
begin
  stubaddress := 0;
  Result := 0;
  dontfree := False;

  if lua_gettop(L) >= 1 then
  begin
    if lua_isnil(L, 1) then exit(0);
    address := lua_toaddress(L, 1);

    if lua_gettop(L) >= 2 then
    begin
      if lua_isnumber(L, 2) then
        parameter := lua_tointeger(L, 2)
      else
        parameter := symhandler.get_address_from_name(Lua_ToString(L, 2), waitforsymbols);
    end
    else
      parameter := 0;

    if lua_gettop(L) >= 3 then
      timeout := lua_tointeger(L, 3)
    else
      timeout := INFINITE;
  end
  else
    exit;

  s := TStringList.Create;
  disableinfo := t_disable_info.Create;
  try
    s.Add('allocXO(stub, 2048)');

    if processhandler.is64Bit then
    begin
      s.add('allocXO(addressToCall, 8)');
      s.add('allocNX(result,8)');
    end
    else
      s.add('allocNX(result,4)');

    s.add('stub:');
    if processhandler.is64Bit then
    begin
      s.add('sub rsp,28');
      s.add('call [addressToCall]');
      s.add('mov [result],rax');
      s.add('add rsp,28');
      s.add('ret');
    end
    else
    begin
      s.add('push [esp+4]');
      s.add('call ' + inttohex(address, 8));
      s.add('mov [result],eax');
      s.add('ret 4');
    end;

    if processhandler.is64Bit then
    begin
      s.add('addressToCall:');
      s.add('dq ' + inttohex(address, 8));
    end;

    if auto_assemble(s, False, True, False, False, disableinfo) then
    begin

      for i := 0 to length(disableinfo.allocs) - 1 do
      begin
        if disableinfo.allocs[i].varname = 'stub' then
          stubaddress := disableinfo.allocs[i].address;

        if disableinfo.allocs[i].varname = 'result' then
          resultaddress := disableinfo.allocs[i].address;
      end;

      if stubaddress <> 0 then
      begin
        thread := CreateRemoteThread(processhandle, nil, 0, pointer(stubaddress),
          pointer(parameter), 0, x);

        if (thread <> 0) then
        begin
          {$ifdef darwin}
          if macWaitForRemoteThread(thread,timeout) then
            wr:=WAIT_OBJECT_0
          else
            wr:=WAIT_TIMEOUT;
{$endif}
          {$ifdef windows}
          wr:=WaitForSingleObject(thread, timeout);
{$endif}
          if wr = WAIT_OBJECT_0 then
          begin
            if ReadProcessMemory(processhandle, pointer(resultaddress), @r, sizeof(r), y) then
            begin
              lua_pushinteger(L, r);
              Result := 1;
            end
            else
            begin
              lua_pushnil(L);
              lua_pushstring(L, 'Failure reading the result address');
              exit(2);
            end;
          end
          else
          if wr = WAIT_TIMEOUT then
          begin
            dontfree := True;
            lua_pushnil(L);
            lua_pushstring(L, 'Execution timeout');
            exit(2);
          end
          else
          begin
            lua_pushnil(L);
            lua_pushstring(L, 'Wait failure');
            exit(2);
          end;

          closehandle(thread);
        end
        else
        begin
          lua_pushnil(L);
          lua_pushstring(L, 'Failure launching thread');
          exit(2);
        end;
      end;
    end;

  finally
    s.Free;
    disableinfo.Free;

    if (not dontfree) and (stubaddress <> 0) then
      VirtualFreeEx(processhandle, pointer(stubaddress), 0, MEM_RELEASE);

    if (not dontfree) and (resultaddress <> 0) then
      VirtualFreeEx(processhandle, pointer(resultaddress), 0, MEM_RELEASE);
  end;
end;

function test(x: integer): qword;
begin
  Result := x + 12;
end;

function execute_code_local_ex(L: PLua_state): integer; cdecl;
label
  p1typeisint, p1typeisfloat, afterp1,
  p2typeisint, p2typeisfloat, afterp2,
  p3typeisint, p3typeisfloat, afterp3,
  p4typeisint, p4typeisfloat, afterp4;
var
  oldstack: pointer;
  callstack: array of byte;
  p1type: byte;
  p2type: byte;
  p3type: byte;
  p4type: byte;

  valuetype: integer;

  address_to_call: pointer;
  paramcount: integer;
  paramsize: qword;

  param_start, paramstart2: pointer;

  r: qword;
  i: integer;

  s: string;
  ws: widestring;

  ts: array of string;
  tws: array of widestring;
begin
  {$ifndef darwinarm64}
  {$ifdef cpu64}

  setlength(ts,0);
  setlength(tws,0);

  if lua_gettop(L)>=1 then
  begin
    address_to_call:=pointer(lua_toaddress(L,1,true));
    paramcount:=lua_gettop(L)-1;

    paramsize:=max(32,8*paramcount);
    setlength(callstack,paramsize);
    param_start:=@callstack[0];

    if paramcount>0 then
    begin
      setlength(ts,paramcount);
      setlength(tws,paramcount);

      for i:=2 to 2+paramcount-1 do
      begin
        if lua_istable(L,i) then
        begin
          lua_pushstring(L,'type');
          lua_gettable(L,i);
          if lua_isnil(L,-1) then
          begin
            lua_pop(L,1);
            lua_pushinteger(L,1);
            lua_gettable(L,i);
            if lua_isnil(L,-1) then
            begin
              lua_pushnil(L);
              lua_pushstring(L,'Invalid parametertype '+inttostr(i));
              exit(2);
            end;
          end;
          valuetype:=lua_tointeger(L,-1);
          lua_pop(L,1);

          lua_pushstring(L,'value');
          lua_gettable(L,i);
          if lua_isnil(L,-1) then
          begin
            lua_pop(L,1);
            lua_pushinteger(L,2);
            lua_gettable(L,i);
            if lua_isnil(L,-1) then
            begin
              lua_pushnil(L);
              lua_pushstring(L,'Invalid parametervalue '+inttostr(i));
              exit(2);
            end;
          end;
        end
        else
        begin
          if lua_type(L,i)=LUA_TSTRING then
            valuetype:=3
          else
          begin
            if lua_isnumber(L,i) then
            begin
              if lua_isinteger(L,i) then
                valuetype:=0
              else
                valuetype:=1;
            end
            else
            begin
              lua_pushnil(L);
              lua_pushstring(L,'No idea how to handle the type you provided for parameter '+inttostr(i));
              exit(2);
            end;
          end;
          lua_pushvalue(L,i);

        end;

        case valuetype of
          0: pqword(ptruint(param_start)+(i-2)*sizeof(pointer))^:=lua_tointeger(L,-1);
          1: psingle(ptruint(param_start)+(i-2)*sizeof(pointer))^:=lua_tonumber(L,-1);
          2: pdouble(ptruint(param_start)+(i-2)*sizeof(pointer))^:=lua_tonumber(L,-1);
          3:
          begin
            ts[i-2]:=Lua_ToString(L,-1);
            pqword(ptruint(param_start)+(i-2)*sizeof(pointer))^:=ptruint(pchar(ts[i-2]));
            valuetype:=0;
          end;

          4:
          begin
            tws[i-2]:=Lua_ToString(L,-1);
            pqword(ptruint(param_start)+(i-2)*sizeof(pointer))^:=ptruint(pwidechar(tws[i-2]));
            valuetype:=0;
          end;
        end;

        case i-1 of
          1: p1type:=valuetype;
          2: p2type:=valuetype;
          3: p3type:=valuetype;
          4: p4type:=valuetype;
        end;

        lua_pop(L,1);

      end;

      asm
        mov oldstack,rsp

        sub rsp,paramsize
        and rsp,$fffffffffffffff0

        mov paramstart2,rsp

        push rsi
        push rdi
        push rcx
        mov rsi,param_start
        mov rdi,paramstart2
        mov rcx,paramsize
        rep movsb

        pop rcx
        pop rdi
        pop rsi

        cmp paramcount,1
        jb afterp4
        cmp p1type,0
        je p1typeisint

        cmp p1type,1
        je p1typeisfloat

        movsd xmm0,[rsp]
        jmp afterp1

p1typeisint:
        mov rcx,[rsp]
        jmp afterp1

p1typeisfloat:
        movss xmm0,[rsp]

afterp1:
        cmp paramcount,2
        jb afterp4

        cmp [p2type],0
        je p2typeisint

        cmp [p2type],1
        je p2typeisfloat

        movsd xmm1,[rsp+8]
        jmp afterp2

p2typeisint:
        mov rdx,[rsp+8]
        jmp afterp2

p2typeisfloat:
        movss xmm1,[rsp+8]

afterp2:

        cmp paramcount,3
        jb afterp4

        cmp [p3type],0
        je p3typeisint

        cmp [p3type],1
        je p3typeisfloat

        movsd xmm2,[rsp+$10]
        jmp afterp3

p3typeisint:
        mov r8,[rsp+$10]
        jmp afterp3

p3typeisfloat:
        movss xmm2,[rsp+$10]

afterp3:

        cmp paramcount,4
        jb afterp4

        cmp [p4type],0
        je p4typeisint

        cmp [p4type],1
        je p4typeisfloat

        movsd xmm3,[rsp+$18]
        jmp afterp4

p4typeisint:
        mov r9,[rsp+$18]
        jmp afterp4

p4typeisfloat:
        movss xmm3,[rsp+$18]

afterp4:

        call address_to_call

        mov r,rax
        mov rsp,oldstack
      end;

      lua_pushinteger(L,r);
      exit(1);
    end;
  end
  else exit(0);

{$else}
  lua_pushstring(L, 'executeCodeLocalEx is currently not supported on the 32-bit build');
  lua_error(L);
  {$endif}
  {$else}
  lua_pushstring(L,'executeCodeLocalEx is currently not supported on the aarch64 build');
  lua_error(L);
{$endif}

end;

function execute_code_local(L: PLua_state): integer; cdecl;
type
  TFunction = function(parameter: pointer): pointer; stdcall;
var
  address, parameter: PtrUInt;
  f: TFunction;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    address := lua_toaddress(L, 1, True);

    if lua_gettop(L) >= 2 then
    begin
      if lua_isstring(L, 2) then
        parameter := selfsymhandler.get_address_from_name(Lua_ToString(L, 2), waitforsymbols)
      else
        parameter := lua_tointeger(L, 2);

    end
    else
      parameter := 0;

    f := pointer(address);
    lua_pushinteger(L, ptruint(f(pointer(parameter))));
    Result := 1;
  end
  else
    exit;
end;

function md5file(L: PLua_state): integer; cdecl;
var
  filename: string;
  f: TMemoryStream;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    filename := Lua_ToString(L, 1);

    f := TMemoryStream.Create;
    try
      f.LoadFromFile(filename);
      lua_pushstring(L, MD5Print(MD5Buffer(f.Memory^, f.Size)));
      Result := 1;
    finally
      f.Free;
    end;
  end;
end;

function md5memory(L: PLua_state): integer; cdecl;
var
  startaddress: ptruint;
  size: integer;

  buf: PByteArray;
  x: ptruint;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    startaddress := lua_toaddress(L, 1);

    size := lua_tointeger(L, 2);

    if size > 0 then
    begin
      getmem(buf, size);
      if ReadProcessMemory(processhandle, pointer(startaddress), buf, size, x) then
      begin
        if x > 0 then
        begin
          lua_pushstring(L, MD5Print(MD5Buffer(buf^, x)));
          Result := 1;
        end;
      end;
      FreeMemAndNil(buf);
    end;

  end;

end;

function allocate_kernel_memory(L: PLua_state): integer; cdecl;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=1 then
  begin
    lua_pushinteger(L, ptruint(KernelAlloc(lua_tointeger(L,1))));
    result:=1;
  end;
{$ENDIF}
end;

function free_kernel_memory(L: PLua_state): integer; cdecl;
begin
  {$IFDEF windows}
  if lua_gettop(L)=1 then
    KernelFree(lua_tointeger(L,1));
{$ENDIF}

  Result := 0;
end;

function lua_map_memory(L: PLua_state): integer; cdecl;
var
  address: uint64;
  size: dword;
  frompid, topid: dword;

  mmr: TMapMemoryResult;
begin
  Result := 0;
  {$IFDEF windows}
  frompid:=0;
  topid:=0;

  if lua_gettop(L)>=2 then
  begin
    address:=lua_toaddress(L,1);
    size:=lua_tointeger(L,2);
  end
  else
    exit(0);

  if lua_gettop(L)>=3 then
    frompid:=lua_tointeger(L,3);

  if lua_gettop(L)>=4 then
    topid:=lua_tointeger(L,4);

  mmr:=MapMemory(address, size, frompid, topid);

  lua_pushinteger(L, mmr.address);
  lua_pushinteger(L, mmr.mdladdress);
  result:=2;
{$ENDIF}
end;

function lua_unmap_memory(L: PLua_state): integer; cdecl;
var
  mmr: TMapMemoryResult;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(l)>=2 then
  begin
    mmr.address:=lua_toaddress(L, 1);
    mmr.mdladdress:=lua_toaddress(L, 2);
    UnmapMemory(mmr);
  end;
{$ENDIF}
end;

function lua_lock_memory(L: PLua_state): integer; cdecl;
var
  address: qword;
  size: integer;
  mdl: qword;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=2 then
  begin
    address:=lua_tointeger(L,1);
    size:=lua_tointeger(L,2);

    mdl:=DBK32functions.LockMemory(processid, address, size);
    lua_pushinteger(L,mdl);
    result:=1;
  end;
{$ENDIF}
end;

function lua_unlock_memory(L: PLua_state): integer; cdecl;
var
  mdl: qword;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=1 then
  begin
    mdl:=lua_tointeger(L,1);
    DBK32functions.unLockMemory(mdl);
  end;
{$ENDIF}
end;

function lua_send_message(L: PLua_state): integer; cdecl;
var
  h: HWND;
  Msg: UINT;
  wp: WPARAM;
  lp: LPARAM;
begin
  Result := 0;
  if lua_gettop(L) = 4 then
  begin
    h := lua_tointeger(L, 1);
    msg := lua_tointeger(L, 2);
    wp := lua_tointeger(L, 3);
    lp := lua_tointeger(L, 4);

    lua_pushinteger(L, SendMessage(h, Msg, wp, lp));
    Result := 1;
  end;
end;

function lua_send_message_timeout(L: PLua_state): integer; cdecl;
var
  h: HWND;
  Msg: UINT;
  wp: WPARAM;
  lp: LPARAM;
  flags, timeout: uint;
  r: DWORD_PTR;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=4 then
  begin
    h:=lua_tointeger(L,1);
    msg:=lua_tointeger(L,2);
    wp:=lua_tointeger(L,3);
    lp:=lua_tointeger(L,4);
    flags:=lua_tointeger(L,5);
    timeout:=lua_tointeger(L,6);

    if SendMessageTimeoutA(h, Msg, wp, lp, flags,timeout, r)<>0 then
      lua_pushinteger(L,r)
    else
      lua_pushnil(L);

    result:=1;
  end;
{$ENDIF}
end;

function lua_find_window(L: PLua_state): integer; cdecl;
var
  ClassName, windowname: pchar;
begin
  Result := 0;
  {$IFDEF windows}
  classname:=nil;
  windowname:=nil;

  if lua_gettop(L)>=1 then
    classname:=lua.lua_tostring(L,1);

  if lua_gettop(L)>=2 then
    windowname:=lua.Lua_ToString(L, 2);

  lua_pushinteger(L, FindWindow(classname, windowname));
  result:=1;
{$ENDIF}
end;

function lua_get_window(L: PLua_state): integer; cdecl;
var
  h: hwnd;
  cmd: uint;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=2 then
  begin
    h:=lua_tointeger(L, 1);
    cmd:=lua_tointeger(L, 2);

    lua_pushinteger(L, GetWindow(h, cmd));
    result:=1;
  end;
{$ENDIF}
end;

function lua_get_window_process_id(L: PLua_state): integer; cdecl;
var
  h: hwnd;
  pid: DWORD;
  tid: dword;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=1 then
  begin
    pid:=0;
    tid:=0;

    h:=lua_tointeger(L,1);

    tid:=GetWindowThreadProcessId(h, pid);

    lua_pushinteger(L, pid);
    lua_pushinteger(L, tid);
    result:=2;

  end;
{$ENDIF}
end;

function lua_get_window_caption(L: PLua_state): integer; cdecl;
var
  h: hwnd;
  s: pchar;
  i: integer;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=1 then
  begin
    h:=lua_tointeger(L, 1);
    getmem(s,256);
    try
      i:=GetWindowText(h, s, 255);
      s[i]:=#0;
      lua_pushstring(L,s);
      result:=1;
    finally
      FreeMemAndNil(s);
    end;
  end;
{$ENDIF}
end;

function lua_get_window_class_name(L: PLua_state): integer; cdecl;
var
  h: hwnd;
  s: pchar;
  i: integer;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=1 then
  begin
    h:=lua_tointeger(L, 1);

    getmem(s,256);
    try
      i:=GetClassNameA(h, s, 255);
      s[i]:=#0;
      lua_pushstring(L,s);
      result:=1;
    finally
      FreeMemAndNil(s);
    end;
  end;
{$ENDIF}
end;

function lua_get_foreground_window(L: PLua_state): integer; cdecl;
begin
  Result := 1;
  lua_pushinteger(L, GetForegroundWindow());
end;

function get_x_box360_controller_key_press(L: PLua_state): integer; cdecl;
  {$IFDEF windows}
var
  i: integer;
  index: integer;
  ks: XINPUT_KEYSTROKE;
  state: XINPUT_STATE;
{$ENDIF}
begin

  Result := 0;

  {$IFDEF windows}
  x_input_messages(false);

  index:=-1;
  if not init_xinput then exit;
  if not assigned(x_input_get_keystroke) then exit;

  if lua_gettop(L)>=1 then
  begin
    index:=lua_tointeger(L, 1);
    if x_input_get_keystroke(index, 0, @ks)<>0 then exit;
  end
  else
  begin
    for i:=0 to XUSER_MAX_COUNT-1 do
    begin
      if (x_input_get_state(i, state)=0) and (x_input_get_keystroke(i, 0, @ks)=0) then
      begin
        index:=i;
        break;
      end;
    end;
  end;

  if index<>-1 then
  begin
    lua_newtable(L);
    i:=lua_gettop(L);

    lua_setbasictableentry(L, i, 'VirtualKey', ks.VirtualKey);
    lua_setbasictableentry(L, i, 'Unicode', ks.Unicode);
    lua_setbasictableentry(L, i, 'Flags', ks.Flags);
    lua_setbasictableentry(L, i, 'UserIndex', ks.user_index);
    lua_setbasictableentry(L, i, 'HidCode', ks.hid_code);
    result:=1;
  end;
{$ENDIF}

end;

function get_x_box360_controller_state(L: PLua_state): integer; cdecl;
  {$IFDEF windows}
var
  index: integer;
  i: integer;
  state: XINPUT_STATE;
{$ENDIF}
begin
  Result := 0;
  {$IFDEF windows}

  index:=-1;
  if not init_xinput then exit;

  if lua_gettop(L)>=1 then
  begin
    index:=lua_tointeger(L, 1);
    if x_input_get_state(index, state)<>0 then exit;
  end
  else
  begin
    for i:=0 to XUSER_MAX_COUNT-1 do
    begin
      if x_input_get_state(i, state)=0 then
      begin
        index:=i;
        break;
      end;
    end;
  end;

  if index<>-1 then
  begin
    lua_newtable(L);
    i:=lua_gettop(L);

    lua_setbasictableentry(L, i, 'ControllerID', index);
    lua_setbasictableentry(L, i, 'PacketNumber', state.dw_packet_number);
    lua_setbasictableentry(L, i, 'GAMEPAD_DPAD_UP', (state.Gamepad.wButtons and XINPUT_GAMEPAD_DPAD_UP)<>0);
    lua_setbasictableentry(L, i, 'GAMEPAD_DPAD_DOWN', (state.Gamepad.wButtons and XINPUT_GAMEPAD_DPAD_DOWN)<>0);
    lua_setbasictableentry(L, i, 'GAMEPAD_DPAD_LEFT', (state.Gamepad.wButtons and XINPUT_GAMEPAD_DPAD_LEFT)<>0);
    lua_setbasictableentry(L, i, 'GAMEPAD_DPAD_RIGHT', (state.Gamepad.wButtons and XINPUT_GAMEPAD_DPAD_RIGHT)<>0);

    lua_setbasictableentry(L, i, 'GAMEPAD_START', (state.Gamepad.wButtons and XINPUT_GAMEPAD_START)<>0);
    lua_setbasictableentry(L, i, 'GAMEPAD_BACK', (state.Gamepad.wButtons and XINPUT_GAMEPAD_BACK)<>0);

    lua_setbasictableentry(L, i, 'GAMEPAD_LEFT_THUMB', (state.Gamepad.wButtons and XINPUT_GAMEPAD_LEFT_THUMB)<>0);
    lua_setbasictableentry(L, i, 'GAMEPAD_RIGHT_THUMB', (state.Gamepad.wButtons and XINPUT_GAMEPAD_RIGHT_THUMB)<>0);

    lua_setbasictableentry(L, i, 'GAMEPAD_LEFT_SHOULDER', (state.Gamepad.wButtons and XINPUT_GAMEPAD_LEFT_SHOULDER)<>0);
    lua_setbasictableentry(L, i, 'GAMEPAD_RIGHT_SHOULDER', (state.Gamepad.wButtons and XINPUT_GAMEPAD_RIGHT_SHOULDER)<>0);

    lua_setbasictableentry(L, i, 'GAMEPAD_A', (state.Gamepad.wButtons and XINPUT_GAMEPAD_A)<>0);
    lua_setbasictableentry(L, i, 'GAMEPAD_B', (state.Gamepad.wButtons and XINPUT_GAMEPAD_B)<>0);
    lua_setbasictableentry(L, i, 'GAMEPAD_X', (state.Gamepad.wButtons and XINPUT_GAMEPAD_X)<>0);
    lua_setbasictableentry(L, i, 'GAMEPAD_Y', (state.Gamepad.wButtons and XINPUT_GAMEPAD_Y)<>0);

    lua_setbasictableentry(L, i, 'wButtons', state.Gamepad.wButtons);

    lua_setbasictableentry(L, i, 'LeftTrigger', state.Gamepad.b_left_trigger);
    lua_setbasictableentry(L, i, 'RightTrigger', state.Gamepad.b_right_trigger);

    lua_setbasictableentry(L, i, 'ThumbLeftX', state.Gamepad.s_thumb_lx);
    lua_setbasictableentry(L, i, 'ThumbLeftY', state.Gamepad.s_thumb_ly);
    lua_setbasictableentry(L, i, 'ThumbRightX', state.Gamepad.s_thumb_rx);
    lua_setbasictableentry(L, i, 'ThumbRightY', state.Gamepad.s_thumb_ry);

    result:=1;
  end;
{$ENDIF}
end;

function set_x_box360_controller_vibration(L: PLua_state): integer; cdecl;
  {$IFDEF windows}
var
  index: integer;
  left, right: word;
  vib: XINPUT_VIBRATION;
{$ENDIF}
begin
  Result := 0;
  {$IFDEF windows}
  if not init_xinput then exit;

  if lua_gettop(L)>=3 then
  begin
    index:=lua_tointeger(L,1);
    left:=lua_tointeger(L,2);
    right:=lua_tointeger(L, 3);

    vib.w_left_motor_speed:=left;
    vib.w_right_motor_speed:=right;

    result:=1;
    lua_pushboolean(L, x_input_set_state(index, @vib)=0);
  end;
{$ENDIF}
end;

function lua_add_snapshot_as_comment(L: PLua_state): integer; cdecl;
var
  script: TStrings;
  address: ptruint;
  radius: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    script := lua_to_ce_user_data(L, 1);
    address := lua_tointeger(L, 2);
    if lua_gettop(L) >= 3 then
      radius := lua_tointeger(L, 3)
    else
      radius := 10;

    add_snapshot_as_comment(script, address, radius);
    Result := 1;
  end;
end;

function lua_get_next_alloc_number(L: PLua_state): integer; cdecl;
var
  script: TStrings;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    script := lua_to_ce_user_data(L, 1);
    lua_pushinteger(L, get_next_alloc_number(script));
    Result := 1;
  end;
end;

function lua_get_unique_aob(L: PLua_state): integer; cdecl;
var
  address: ptruint;
  mi: TModuleInfo;
  offset: integer;
  r: string;
  codesize: integer;

  ca: ptruint;
  x: string;

  d: t_disassembler;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    address := lua_tointeger(L, 1);
    if lua_gettop(L) >= 2 then
      codesize := lua_tointeger(L, 2)
    else
    begin
      codesize := 0;
      ca := address;

      d := t_disassembler.Create;

      while (ca - address) < 5 do
        d.disassemble(ca, x);

      codesize := ca - address;

      d.Free;
    end;

    if address <> 0 then
    begin
      mi.baseaddress := 0;
      symhandler.get_module_by_address(address, mi);

      r := get_unique_aob(mi, address, codesize, offset);

      lua_pushstring(L, r);
      lua_pushinteger(L, offset);
      Result := 2;
    end;
  end;

end;

function lua_register_auto_assembler_template(L: PLua_state): integer; cdecl;
var
  f: integer;
  routine: string;
  lc: t_lua_caller;
  Name: string;
  shortcut: TShortCut;
begin
  Result := 0;

  if lua_gettop(L) >= 2 then
  begin
    Name := Lua_ToString(L, 1);

    if lua_isfunction(L, 2) then
    begin
      lua_pushvalue(L, 2);
      f := luaL_ref(L, LUA_REGISTRYINDEX);

      lc := t_lua_caller.Create;
      lc.luaroutineIndex := f;
    end
    else
    if lua_isstring(L, 2) then
    begin
      routine := lua_tostring(L, 2);
      lc := t_lua_caller.Create;
      lc.luaroutine := routine;
    end
    else
      exit;

    shortcut := 0;
    if lua_gettop(L) >= 3 then
    begin
      if lua_isinteger(L, 3) then
        shortcut := lua_tointeger(L, 3)
      else
      if lua_isstring(L, 3) then
        shortcut := textToShortCut(Lua_ToString(L, 3));
    end;

    lua_pushinteger(L, register_auto_assembler_template(Name,
      lc.auto_assembler_template_callback, shortcut));
    Result := 1;
  end;
end;

function lua_unregister_auto_assembler_template(L: PLua_state): integer; cdecl;
var
  id: integer;
begin
  Result := 0;
  if lua_gettop(L) = 1 then
  begin
    id := lua_tointeger(L, 1);
    unregister_auto_assembler_template(id);
  end;
end;

function lua_generate_code_injection_script(L: PLua_state): integer; cdecl;
var
  script: TStrings;
  address: string;

  farjmp: boolean;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    script := lua_to_ce_user_data(L, 1);

    if lua_gettop(L) >= 2 then
      address := Lua_ToString(L, 2)
    else
      address := inttohex(memory_browser.disassemblerview.selected_address, 8);

    if lua_gettop(L) >= 3 then
      farjmp := lua_toboolean(L, 3)
    else
      farjmp := False;

    try
      generate_code_injection_script(script, address, farjmp);
      lua_pushboolean(L, True);
      Result := 1;
    except
    end;
  end;
end;

function lua_generate_aob_injection_script(L: PLua_state): integer; cdecl;
var
  script: TStrings;
  address, symbolname: string;
  line_count_to_copy: integer;
  farjmp: boolean;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    script := lua_to_ce_user_data(L, 1);
    symbolname := Lua_ToString(L, 2);

    if lua_gettop(L) >= 3 then
      address := Lua_ToString(L, 3)
    else
      address := inttohex(memory_browser.disassemblerview.selected_address, 8);

    if lua_gettop(L) >= 4 then
      line_count_to_copy := lua_tointeger(L, 4)
    else
      line_count_to_copy := 20;

    if lua_gettop(L) >= 5 then
      farjmp := lua_toboolean(L, 5)
    else
      farjmp := False;

    try
      generate_aob_injection_script(script, address, symbolname, line_count_to_copy);
      lua_pushboolean(L, True);
      Result := 1;
    except
    end;
  end;
end;

function lua_generate_full_injection_script(L: PLua_state): integer; cdecl;
var
  script: TStrings;
  address: string;
  line_count_to_copy: integer;
  farjmp: boolean;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    script := lua_to_ce_user_data(L, 1);

    if lua_gettop(L) >= 2 then
      address := Lua_ToString(L, 2)
    else
      address := inttohex(memory_browser.disassemblerview.selected_address, 8);

    if lua_gettop(L) >= 3 then
      line_count_to_copy := lua_tointeger(L, 3)
    else
      line_count_to_copy := 20;

    if lua_gettop(L) >= 4 then
      farjmp := lua_toboolean(L, 4)
    else
      farjmp := False;

    try
      generate_full_injection_script(script, address, line_count_to_copy);
      lua_pushboolean(L, True);
      Result := 1;
    except
    end;
  end;
end;

function lua_unload_loaded_font(L: PLua_state): integer; cdecl;
begin
  {$IFDEF windows}
  if lua_isnumber(L, 1) then
    RemoveFontMemResourceEx(lua_tointeger(L,1));
{$ENDIF}

  Result := 0;
end;

function lua_load_font_from_stream(L: PLua_state): integer; cdecl;
var
  s: TStream;
  ms: TMemoryStream absolute s;
  f: TFont;
  pc: dword;

  h: THandle;
begin
  Result := 0;

  {$IFDEF windows}
  if lua_isuserdata(L, 1) then
  begin
    s:=lua_to_ce_user_data(L, 1);
    if s is TMemoryStream then
    begin
      pc:=1;
      h:=AddFontMemResourceEx(ms.Memory, ms.Size, nil, @pc);
      lua_pushinteger(L, h);
      result:=1;
    end;
  end;
{$ENDIF}
end;

function lua_speakex(eng_lang: boolean; L: Plua_State): integer; cdecl;
var
  pc: integer;
  s: widestring;
begin
  Result := 0;
  {$IFDEF windows}
  pc:=lua_gettop(L);

  if pc>=1 then
    s:=Lua_ToString(L, 1)
  else
    exit(0);

  if eng_lang then
  begin
    s:=StringReplace(s,'&','&amp;',[rfReplaceAll]);
    s:=StringReplace(s,'<','&lt;',[rfReplaceAll]);
    s:=StringReplace(s,'>','&gt;',[rfReplaceAll]);
    s:='<voice required="Language=409">'+s+'</voice>';
  end;

  if pc>=2 then
  begin
    if lua_isboolean(l,2) then
    begin
      lua_pushinteger(L, speak(s, lua_toboolean(L,2)));
      exit(1);
    end
    else
    begin
      lua_pushinteger(L, speak(s, lua_tointeger(L,2)));
      exit(1);
    end;
  end
  else
  begin
    lua_pushinteger(L, speak(s));
    exit(1);
  end;
{$ENDIF}

end;

function lua_speak(L: Plua_State): integer; cdecl;
begin
  lua_speakEx(False, L);
  Result := 0;
end;

function lua_speak_english(L: Plua_State): integer; cdecl;
begin
  lua_speakEx(True, L);
  Result := 0;
end;

function lua_get_file_version(L: Plua_State): integer; cdecl;
  {$IFDEF windows}
var
  filepath: string;
  h: THandle;
  size: integer;
  data: pointer;
  ffi: ^VS_FIXEDFILEINFO;
  t: integer;

  v: qword;
  s: UINT;
{$ENDIF}
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)=1 then
  begin
    filepath:=Lua_ToString(l,1);
    size:=GetFileVersionInfoSize(pchar(filepath), @h);
    if size<>0 then
    begin
      getmem(data, size);

      if GetFileVersionInfo(pchar(filepath), h, size, data) then
      begin
        s:=sizeof(ffi);
        if VerQueryValue(data, pchar('\'), @ffi, @s) then
        begin
          v:=(qword(ffi^.dwFileVersionMS) shl 32) or ffi^.dwFileVersionLS;
          result:=2;
          lua_pushinteger(L, v);
          lua_newtable(L);
          t:=lua_gettop(L);

          lua_setbasictableentry(L, t, 'major', (v shr 48) and $ffff);
          lua_setbasictableentry(L, t, 'minor', (v shr 32) and $ffff);
          lua_setbasictableentry(L, t, 'release', (v shr 16) and $ffff);
          lua_setbasictableentry(L, t, 'build', v and $ffff);
        end;

      end;
      FreeMemAndNil(data);
    end;
  end;
{$ENDIF}
end;

function lua_get_debloat_engine_file_version(L: Plua_State): integer; cdecl;
begin
  lua_pushstring(L, application.ExeName);
  exit(lua_get_file_version(L));
end;

function lua_hook_wnd_proc(L: Plua_State): integer; cdecl;
  {$IFDEF windows}
var
  s: tstringlist;
  hWnd: THandle;
  f: integer;

  orig: qword;
  ts: string;

  wndhooklist_table, hwnd_table: integer;
  i: integer;
  b: boolean;

  async: boolean;

  pc: t_lua_pipe_client;
{$ENDIF}
begin
  Result := 0;
  {$IFDEF windows}
  lua_getglobal(L, 'CEWindowProcEvent_Internal');

  if lua_isnil(L, -1) then
  begin
    lua_pop(L, 1);

    s:=TStringList.Create;
    s.add('wndhooklist={}');
    s.add('function CEWindowProcEvent_Internal(hWnd, Msg, lParam, wParam)');
    s.add('  if (wndhooklist[hWnd].f) then');
    s.add('    local r, hWnd2, Msg2, lParam2, wParam2');
    s.add('    r,hWnd2,Msg2,lParam2,wParam2=wndhooklist[hWnd].f(hWnd, Msg, lParam, wParam)');
    s.add('    if (r==0) or (r==1) then return r,(hWnd2 or hWnd),(Msg2 or Msg),(lParam2 or lParam),(wParam2 or wParam) end');
    s.add('  end');
    s.add('  return wndhooklist[hWnd].orig,(hWnd2 or hWnd),(Msg2 or Msg),(lParam2 or lParam),(wParam2 or wParam)');
    s.add('end');

    lua_do_script(s.Text);
    s.free;
  end
  else
    lua_pop(L, 1);

  ts:='CEWINHOOK'+inttostr(processid);
  if not luaserver_exists(ts) then
  begin
    t_lua_server.create(ts);

    if processhandler.is64Bit then
      ts:='x86_64'
    else
      ts:='i386';

    try
      cefuncproc.inject_dll(debloat_engine_dir+'winhook-'+ts+'.dll');
    except
    end;
  end;

  if (lua_gettop(L)>=2) and lua_isnumber(L, 1) and lua_isfunction(L, 2) then
  begin
    if lua_gettop(L)>=3 then
      async:=lua_toboolean(L, 3)
    else
      async:=false;

    hWnd:=lua_tointeger(L, 1);
    pc:=t_lua_pipe_client.create('CEWINHOOKC'+inttostr(processid));
    try
      pc.writeByte(1);
      pc.writeQword(hWnd);
      orig:=pc.readQword;

      lua_getglobal(L, 'wndhooklist');
      wndhooklist_table:=lua_gettop(L);

      lua_pushinteger(L, hWnd);
      lua_newtable(L);

      hwnd_table:=lua_gettop(L);
      lua_pushstring(L, 'f');
      lua_pushvalue(L, 2);
      lua_settable(L, hwnd_table);

      lua_pushstring(L, 'orig');
      lua_pushinteger(L, orig);
      lua_settable(L, hwnd_table);

      lua_settable(L, wndhooklist_table);

      pc.writeByte(4);
      pc.writeByte(ifthen(async,1,0));
      pc.readByte;

      pc.writeByte(2);
      pc.writeQword(hWnd);
      if pc.readByte=1 then
      begin
        lua_pushboolean(L, true);
        result:=1;
      end;

    finally
      pc.free;
    end;
  end;

{$ENDIF}

end;

function lua_unhook_wnd_proc(L: Plua_State): integer; cdecl;
  {$IFDEF windows}
var pc: t_lua_pipe_client;
{$ENDIF}
begin
  Result := 0;
  {$IFDEF windows}
  if (lua_gettop(L)=1) and lua_isnumber(L, 1) then
  begin
    lua_getglobal(L, 'wndhooklist');

    lua_pushinteger(L, lua_tointeger(L, 1));
    lua_gettable(L,-2);
    if lua_istable(L, -1) then
    begin
      lua_pushstring(L, 'orig');
      lua_gettable(L, -2);
      if lua_isnumber(L, -1) then
      begin
        pc:=t_lua_pipe_client.create('CEWINHOOKC'+inttostr(processid));
        try
          pc.writeByte(3);
          pc.writeQword(lua_tointeger(L, 1));
          pc.writeQword(lua_tointeger(L, -1));
          if pc.readByte=1 then
          begin
            lua_pushboolean(L, true);
            result:=1;
          end;
        finally
          pc.free;
        end;
      end;
    end;
  end;
{$ENDIF}
end;

function lua_register_exe_trainer_feature(L: Plua_State): integer; cdecl;
var
  i, j: integer;
begin
  Result := 0;
  if (lua_gettop(L) = 2) and lua_isstring(L, 1) and lua_isfunction(L, 2) then
  begin
    j := length(exe_trainer_features);
    for i := 0 to length(exe_trainer_features) - 1 do
      if exe_trainer_features[i].featurename = '' then
      begin
        j := i;
        break;
      end;

    if j = length(exe_trainer_features) then
      setlength(exe_trainer_features, j + 1);

    exe_trainer_features[j].featurename := Lua_ToString(L, 1);
    exe_trainer_features[j].functionid := luaL_ref(L, LUA_REGISTRYINDEX);

    lua_pushinteger(L, j);
    Result := 1;
  end;
end;

function lua_unregister_exe_trainer_feature(L: Plua_State): integer; cdecl;
var
  i: integer;
begin
  if (lua_gettop(L) = 1) and lua_isnumber(L, 1) then
  begin
    i := lua_tointeger(L, 1);
    if i < length(exe_trainer_features) then
    begin
      exe_trainer_features[i].featurename := '';
      luaL_unref(L, LUA_REGISTRYINDEX, exe_trainer_features[i].functionid);
      exe_trainer_features[i].functionid := 0;
    end;
  end;

  Result := 0;
end;

function lwriter(L: Plua_State; const p: Pointer; sz: size_t; ud: Pointer): integer; cdecl;
var
  s: TStream;
begin
  s := tstream(ud);
  s.WriteBuffer(p^, sz);
  Result := 0;
end;

function lua_encode_function(L: Plua_State): integer; cdecl;
var
  s: TMemoryStream;
  cs: Tcompressionstream;
  i: integer;

  output: pchar;

  new: pchar;
begin
  s := TMemoryStream.Create;
  cs := Tcompressionstream.Create(clmax, s);

  if (lua_gettop(L) = 1) and (lua_isfunction(L, 1)) then
    lua_dump(L, @lwriter, cs, 1);

  cs.Free;

  getmem(output, (s.size div 4) * 5 + 5);
  bin_to_base85(PChar(s.Memory), output, s.size);

  lua_pushstring(L, output);
  FreeMemAndNil(output);

  s.Free;

  Result := 1;
end;

function lua_encode_function_ex(L: Plua_State): integer; cdecl;
var
  s: TMemoryStream;
  cs: Tcompressionstream;
  script, luadll: string;
  hm: HModule;

  _lua_l_newstate: function: Plua_State; cdecl;
  _lua_l_openlibs: procedure(L: Plua_State); cdecl;
  _lua_l_loadstring: function(L: Plua_State; const s: pchar): integer; cdecl;
  _lua_dump: function(L: Plua_State; writer: lua_Writer; Data: Pointer;
    strip: integer): integer; cdecl;
  _lua_close: procedure(L: Plua_State); cdecl;

  l2: Plua_State;
  r: integer;

  rs: string;
  output: pchar;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    script := Lua_ToString(L, 1);

    if lua_gettop(L) >= 2 then
      luadll := Lua_ToString(L, 2)
    else
      luadll := LUA_LIB_NAME;

    hm := LoadLibrary(PChar(luadll));
    if hm <> 0 then
    begin
      _lua_l_newstate := getprocaddress(hm, 'luaL_newstate');
      _lua_l_openlibs := getprocaddress(hm, 'luaL_openlibs');
      _lua_l_loadstring := getprocaddress(hm, 'luaL_loadstring');
      _lua_dump := getprocaddress(hm, 'lua_dump');
      _lua_close := getprocaddress(hm, 'lua_close');

      l2 := _lua_l_newstate;
      _lua_l_openlibs(l2);
      if _lua_l_loadstring(l2, PChar(script)) = 0 then
      begin
        s := TMemoryStream.Create;
        cs := Tcompressionstream.Create(clmax, s);

        _lua_dump(L2, @lwriter, cs, 1);

        cs.Free;
        getmem(output, (s.size div 4) * 5 + 5);
        bin_to_base85(PChar(s.Memory), output, s.size);

        lua_pushstring(L, output);
        FreeMemAndNil(output);

        s.Free;

        Result := 1;

        _lua_close(l2);

        FreeLibrary(hm);
      end;
    end;
  end;
end;

function lreader(L: Plua_State; ud: Pointer; sz: Psize_t): pchar; cdecl;
var
  s: TMemoryStream;
begin
  s := TMemoryStream(ud);

  Result := PChar(ptruint(s.Memory) + s.Position);
  sz^ := s.Size - s.position;

  s.position := s.position + sz^;
end;

function lua_decode_function(L: Plua_State): integer; cdecl;
var
  ds: Tdecompressionstream;
  s: TMemoryStream;

  decompressed: TMemoryStream;
  i: integer;

  size: integer;
  input, output: pchar;
begin
  Result := 1;
  if (lua_gettop(L) = 1) and lua_isstring(L, 1) then
  begin
    input := lua.lua_tostring(L, 1);

    size := (length(input) div 5) * 4 + (length(input) mod 5);
    getmem(output, size * 2);

    size := base85_to_bin(input, output);
    lua_pushlstring(L, output, size);

    s := TMemoryStream.Create;
    s.WriteBuffer(output^, size);
    s.position := 0;
    ds := Tdecompressionstream.Create(s);

    decompressed := TMemoryStream.Create;
    decompressed.CopyFrom(ds, 0);

    decompressed.position := 0;
    lua_load(L, @lreader, decompressed, 'cechunk', 'b');

    FreeAndNil(decompressed);
    FreeAndNil(ds);
    FreeAndNil(s);
    FreeMemAndNil(output);

    Result := 1;
  end;

end;

function lua_get_file_list(L: Plua_State): integer; cdecl;
var
  list: TStringList;
  path: string;
  mask: string;
  subdirs: boolean;
  attrib: word;

  paramcount: integer;
  i: integer;
begin
  paramcount := lua_gettop(L);
  if paramcount = 0 then exit(0);

  path := lua_tostring(L, 1);
  if paramcount > 1 then
    mask := Lua_ToString(L, 2)
  else
    mask := '';

  if paramcount > 2 then
    subdirs := lua_toboolean(L, 3)
  else
    subdirs := False;

  if paramcount > 3 then
    attrib := lua_tointeger(L, 4)
  else
    attrib := faDirectory;

  lua_pop(L, paramcount);

  list := FindAllFiles(path, mask, subdirs, attrib);

  lua_createtable(L, list.Count, 0);
  Result := 1;

  for i := 0 to list.Count - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_pushstring(L, list[i]);
    lua_settable(L, 1);
  end;

  list.Free;
end;

function lua_get_directory_list(L: Plua_State): integer; cdecl;
var
  list: TStringList;
  path: string;
  mask: string;
  subdirs: boolean;
  attrib: word;

  paramcount: integer;
  i: integer;
begin
  paramcount := lua_gettop(L);
  if paramcount = 0 then exit(0);

  path := lua_tostring(L, 1);

  if paramcount > 1 then
    subdirs := lua_toboolean(L, 2)
  else
    subdirs := False;

  lua_pop(L, paramcount);

  list := FindAllDirectories(path, subdirs);

  lua_createtable(L, list.Count, 0);
  Result := 1;

  for i := 0 to list.Count - 1 do
  begin
    lua_pushinteger(L, i + 1);
    lua_pushstring(L, list[i]);
    lua_settable(L, 1);
  end;

  list.Free;
end;

function lua_connect_to_ce_server(L: Plua_State): integer; cdecl;
var
  hostname: string;
  port: integer;
begin
  Result := 0;
  if lua_gettop(L) = 2 then
  begin
    hostname := Lua_ToString(L, 1);
    port := lua_tointeger(L, 2);
    ce_connect(hostname, port);
  end;
end;

function lua_copy_memory(L: Plua_State): integer; cdecl;
var
  sourceAddress: ptruint;
  destinationAddress: ptruint;
  Method: integer;
  size: integer;

  pc: integer;
  temp: Pointer;
  ar: ptruint;
begin
  Result := 0;
  pc := lua_gettop(L);
  if pc = 0 then exit;

  sourceAddress := lua_toaddress(L, 1);

  if pc > 1 then
    size := lua_tointeger(L, 2);

  if pc > 3 then
    Method := lua_tointeger(L, 4)
  else
    Method := 0;

  if (pc > 2) and (not lua_isnil(L, 3)) then
    destinationAddress := lua_toaddress(L, 3)
  else
  begin
    case method of
      0, 2:
      begin
        destinationAddress := ptruint(VirtualAllocEx(processhandle, nil, size, MEM_COMMIT or
          MEM_RESERVE, PAGE_EXECUTE_READWRITE));
        if destinationAddress = 0 then exit;
      end;

      1, 3:
      begin
        destinationAddress := ptruint(VirtualAlloc(nil, size, MEM_COMMIT or
          MEM_RESERVE, PAGE_EXECUTE_READWRITE));
        if destinationAddress = 0 then exit;
      end;
    end;
  end;

  case method of
    0:
    begin
      temp := VirtualAlloc(nil, size, MEM_COMMIT or MEM_RESERVE, PAGE_EXECUTE_READWRITE);
      try
        if readprocessmemory(processhandle, pointer(sourceAddress), temp, size, ar) then
        begin
          if ar = size then
          begin
            if WriteProcessMemory(processhandle, pointer(destinationAddress), temp, size, ar) then
            begin
              if ar = size then
              begin
                lua_pushinteger(L, destinationAddress);
                exit(1);
              end;
            end;
          end;
        end;

      finally
        VirtualFree(temp, 0, MEM_RELEASE);
      end;
    end;

    1:
    begin
      if readprocessmemory(processhandle, pointer(sourceAddress),
        pointer(destinationAddress), size, ar) then
      begin
        if ar = size then
        begin
          lua_pushinteger(L, destinationAddress);
          exit(1);
        end;
      end;
    end;

    2:
    begin
      if writeprocessmemory(processhandle, pointer(destinationAddress),
        pointer(sourceAddress), size, ar) then
      begin
        if ar = size then
        begin
          lua_pushinteger(L, destinationAddress);
          exit(1);
        end;
      end;
    end;

    3:
    begin
      try
        {$ifdef windows}
        RtlCopyMemory(pointer(destinationAddress), pointer(sourceAddress), size);
{$else}
        copymemory(pointer(destinationAddress), pointer(sourceAddress), size);
        {$endif}
        lua_pushinteger(L, destinationAddress);
        exit(1);
      except
      end;
    end;
  end;
end;

function lua_compare_memory(L: PLua_state): integer; cdecl;
var
  address1, address2: ptruint;
  Method: integer;
  size, i: integer;

  pc: integer;
  temp: Pointer;
  ar: ptruint;

  buf1, buf2: PByteArray;
begin
  Result := 0;
  pc := lua_gettop(L);
  if pc < 3 then exit;

  if pc >= 4 then
    method := lua_tointeger(L, 4)
  else
    method := 0;

  if method = 2 then
    address1 := lua_toaddress(L, 1, True)
  else
    address1 := lua_toaddress(L, 1);

  if method > 0 then
    address2 := lua_toaddress(L, 2, True)
  else
    address2 := lua_toaddress(L, 2);

  size := lua_tointeger(L, 3);

  if size = 0 then exit;

  buf1 := nil;
  buf2 := nil;

  case method of
    0:
    begin
      getmem(buf1, size);
      getmem(buf2, size);
      ReadProcessMemory(processhandle, pointer(address1), buf1, size, ar);
      ReadProcessMemory(processhandle, pointer(address2), buf2, size, ar);
    end;

    1:
    begin
      getmem(buf1, size);
      ReadProcessMemory(processhandle, pointer(address1), buf1, size, ar);
      buf2 := pointer(address2);
    end;

    2:
    begin
      buf1 := pointer(address1);
      buf2 := pointer(address2);
    end;
  end;

  Result := 1;

  {$ifdef windows}
  i:=RtlCompareMemory(buf1,buf2,size);
{$else}
  i := CompareMemRange(buf1, buf2, size);
  {$endif}

  lua_pushboolean(L, i = size);
  if i <> size then
  begin
    lua_pushinteger(L, i);
    Result := 2;
  end;

  case method of
    0:
    begin
      if buf1 <> nil then
        FreeMemAndNil(buf1);

      if buf2 <> nil then
        FreeMemAndNil(buf2);
    end;

    1:
    begin
      if buf1 <> nil then
        freeMemAndNil(buf1);
    end;
  end;

end;

function lua_enable_drm(L: Plua_State): integer; cdecl;
var
  PreferedAltitude: word;
  protected_process: dword;
begin
  Result := 0;

  {$IFDEF windows}
  DBK32Initialize;

  if lua_gettop(L)>=1 then
    PreferedAltitude:=lua_tointeger(L,1)
  else
    PreferedAltitude:=0;

  if lua_gettop(L)>=2 then
  begin
    if lua_isstring(L,2) then
      protected_process:=ce_get_process_id_from_process_name(pchar(Lua_ToString(L,2)))
    else
      protected_process:=lua_tointeger(L,2);
  end
  else
    protected_process:=0;

  result:=1;
  lua_pushboolean(L, dbk_enabledrm(preferedAltitude, GetPEProcess(protected_process)));
{$ENDIF}
end;

function lua_save_opened_file(L: Plua_State): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
    filehandler.commitchanges(Lua_ToString(L, 1))
  else
    Filehandler.commitChanges;

  Result := 0;
end;

function lua_get_opened_file_size(L: Plua_State): integer; cdecl;
begin
  if (filehandler.filedata <> nil) then
  begin
    lua_pushinteger(L, filehandler.filedata.Size);
    Result := 1;
  end
  else
    Result := 0;
end;

function lua_open_file_as_process(L: Plua_State): integer; cdecl;
var
  filename: string;
  is64bit: boolean;
  oldprocessname: string;
  oldprocess: dword;
  oldprocesshandle: thandle;
  parameters: integer;
  startaddress: ptruint;
begin
  Result := 0;

  Result := 1;
  parameters := lua_gettop(L);
  if parameters >= 1 then
  begin
    filename := Lua_ToString(L, 1);

    if parameters >= 2 then
      is64bit := lua_toboolean(L, 2)
    else
      is64bit := False;

    if parameters >= 3 then
      startaddress := lua_tointeger(L, 3)
    else
      startaddress := 0;

    detach_if_possible;
    oldprocessname := copy(mainform.ProcessLabel.Caption, pos('-', mainform.ProcessLabel.Caption) +
      1, length(mainform.ProcessLabel.Caption));
    oldprocess := processID;
    oldprocesshandle := processhandle;

    try
      dbk_file_as_memory(filename, startaddress);

    except
      lua_pushboolean(L, False);
      exit;
    end;

    ProcessHandler.ProcessHandle := THandle(-2);

    MainForm.ProcessLabel.Caption := extractfilename(filename);
    MainForm.mi_save_file.Visible := True;

    ProcessHandler.processid := $FFFFFFFF;

    ProcessHandler.is64Bit := is64bit;

    mainform.open_process_epilogue(oldprocessname, oldprocess, oldprocesshandle, True);

    lua_pushboolean(L, True);
  end;
end;

function lua_get_peb(L: Plua_State): integer; cdecl;
var
  peb: qword;
  pbi: TProcessBasicInformation;
  x: ulong;
begin
  Result := 0;

  {$IFDEF windows}
 if dbk_loaded then
    peb:=dbk_getPEB(GetPEProcess(processid))
  else
  begin
    if NtQueryInformationProcess(processhandle, ProcessBasicInformation, @pbi, sizeof(pbi), @x)=STATUS_SUCCESS then
      peb:=qword(pbi.PebBaseAddress)
    else
      peb:=0;
  end;

  lua_pushinteger(L, peb);
  result:=1;
{$ENDIF}
end;

function lua_create_apc(L: Plua_State): integer; cdecl;
var
  address: ptruint;
begin
  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=1 then
  begin
    address:=lua_toaddress(L,1);
    CreateRemoteAPC(getathreadid(processid), pointer(address));
  end;
{$ENDIF}
end;

function lua_set_assembler_mode(L: Plua_State): integer; cdecl;
var
  mode: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    mode := lua_tointeger(L, 1);
    if mode = 0 then
      processhandler.is64Bit := False;

    if mode = 1 then
      processhandler.is64Bit := True;
  end;
end;

function lua_allocate_memory(l: Plua_State): integer; cdecl;
var
  size: integer;
  a: pointer;
  base: pointer;
  prot: dword;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    size := lua_tointeger(L, 1);
    if lua_gettop(L) >= 2 then
      base := pointer(lua_tointeger(L, 2))
    else
      base := nil;

    if lua_gettop(L) >= 3 then
      prot := lua_tointeger(L, 3)
    else
    begin
      if system_supports_writable_executable_memory then
        prot := PAGE_EXECUTE_READWRITE
      else
        prot := PAGE_READWRITE;
    end;

    a := VirtualAllocEx(processhandle, base, size, MEM_COMMIT or MEM_RESERVE, prot);
    if a = nil then
    begin
      base := find_free_block_for_region(ptruint(base), size);
      a := VirtualAllocEx(processhandle, base, size, MEM_COMMIT or MEM_RESERVE, prot);
      if a = nil then exit(0);
    end;

    lua_pushinteger(L, ptruint(a));
    Result := 1;
  end;
end;

function lua_try(l: Plua_State): integer; cdecl;
begin
  Result := 2;
  if lua_gettop(L) >= 1 then
  begin
    if lua_isfunction(L, 1) then
    begin

      try
        if lua.lua_pcall(L, lua_gettop(L) - 1, LUA_MULTRET, 0) = 0 then
        begin
          lua_pushboolean(L, True);
          lua_insert(L, 1);
          Result := lua_gettop(L);
        end
        else
        begin
          lua_pushboolean(L, False);
          lua_pushvalue(L, -2);
        end;
      except
        on e: Exception do
        begin
          lua_pop(L, lua_gettop(L));
          lua_pop(L, 1);
          lua_pushboolean(L, False);
          lua_pushstring(L, e.message);
        end;
      end;

    end
    else
    begin
      lua_pushboolean(L, False);
      lua_pushstring(L, 'First parameter for try is not a function');
    end;
  end
  else
  begin
    lua_pushboolean(L, False);
    lua_pushstring(L, 'No parameter given');
  end;
end;

function lua_get_system_metrics(l: Plua_State): integer; cdecl;
var
  parameters, nIndex: integer;
begin
  Result := 0;
  parameters := lua_gettop(L);
  if parameters = 1 then
  begin
    nIndex := lua_tointeger(L, -1);
    lua_pop(L, parameters);
    lua_pushinteger(L, GetSystemMetrics(nIndex));
    Result := 1;
  end else
    lua_pop(L, parameters);
end;

function lua_get_screen_dpi(l: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, Screen.PixelsPerInch);
  Result := 1;
end;

function lua_get_screen_height(l: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, screen.Height);
  Result := 1;
end;

function lua_get_screen_width(l: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, screen.Width);
  Result := 1;
end;

function lua_get_work_area_height(l: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, screen.WorkAreaHeight);
  Result := 1;
end;

function lua_get_work_area_width(l: Plua_State): integer; cdecl;
begin
  lua_pushinteger(L, screen.WorkAreaWidth);
  Result := 1;
end;

var
  screencanvas: TCanvas = nil;

function lua_get_screen_canvas(L: PLua_state): integer; cdecl;
begin
  if screencanvas = nil then
  begin
    screencanvas := tcanvas.Create;
    screencanvas.Handle := GetDC(0);
  end;

  luaclass_new_class(L, screencanvas);
  Result := 1;
end;

function lua_get_handle_list(L: PLua_state): integer; cdecl;
var
  shi: PSYSTEM_HANDLE_INFORMATION = nil;
  rl: ulong;
  r: ntstatus;
  i, j: integer;

  filter: integer;
  peprocess: ptruint = 0;
begin
  Result := 0;

  {$IFDEF windows}
  i:=sizeof(SYSTEM_HANDLE_TABLE_ENTRY_INFO)+128*sizeof(SYSTEM_HANDLE_TABLE_ENTRY_INFO);
  getmem(shi,i);

  repeat
    zeromemory(shi,i);
    r:=NtQuerySystemInformation(SystemHandleInformation, shi,i,@rl);
    if r=STATUS_INFO_LENGTH_MISMATCH then
    begin
      FreeMemAndNil(shi);
      i:=i*2-2;
      getmem(shi,i);
    end;

  until (r<>STATUS_INFO_LENGTH_MISMATCH) or (i>256*1024*1024);

  if r=STATUS_INFO_LENGTH_MISMATCH then exit(0);
  if r<>0 then exit(0);

  if lua_gettop(L)>=1 then
  begin
    filter:=lua_tointeger(L,1);

    case filter of
      2:
      begin
        LoadDBK32;
        peprocess:=GetPEProcess(processid);
      end;

      3:
      begin
        LoadDBK32;
        peprocess:=GetPEProcess(GetCurrentProcessId);
        filter:=2;
      end;
    end;
  end
  else
    filter:=0;

  lua_pop(l, lua_gettop(L));

  lua_createtable(L, shi.HandleCount,0);
  j:=0;
  for i:=0 to shi.HandleCount-1 do
  begin
    if (filter=0) or
       ((filter=1) and (shi.list[i].ProcessId=processid)) or
       ((filter=2) and (ptruint(shi.list[i].obj)=peprocess)) then
    begin
      inc(j);
      lua_pushinteger(L,j);
      lua_createtable(L,0,6);

      lua_pushstring(L, 'ProcessID');
      lua_pushinteger(L, shi.list[i].ProcessId);
      lua_settable(L,-3);

      lua_pushstring(L, 'ObjectTypeIndex');
      lua_pushinteger(L, shi.list[i].object_type_index);
      lua_settable(L,-3);

      lua_pushstring(L, 'HandleAttributes');
      lua_pushinteger(L, shi.list[i].handle_attributes);
      lua_settable(L,-3);

      lua_pushstring(L, 'HandleValue');
      lua_pushinteger(L, shi.list[i].handle_value);
      lua_settable(L,-3);

      lua_pushstring(L, 'Object');
      lua_pushinteger(L, ptruint(shi.list[i].obj));
      lua_settable(L,-3);

      lua_pushstring(L, 'GrantedAccess');
      lua_pushinteger(L, shi.list[i].GrantedAccess);
      lua_settable(L,-3);

      lua_settable(L,1);

    end;
  end;

  if shi<>nil then
    FreeMemAndNil(shi);

  result:=1;
{$ENDIF}
end;

function lua_close_remote_handle(L: PLua_state): integer; cdecl;
var
  handle, newhandle: THandle;
  ph: thandle;
begin
  Result := 0;

  {$IFDEF windows}
  if lua_gettop(L)>=1 then
  begin
    handle:=lua_tointeger(L,1);

    if lua_gettop(L)>=2 then
    begin
      ph:=newkernelhandler.openProcess(PROCESS_DUP_HANDLE,false,lua_tointeger(L,2));
      if ph=0 then exit
    end
    else
      ph:=processhandle;

    DuplicateHandle(ph, handle, 0,nil, 0, false, DUPLICATE_CLOSE_SOURCE);

    if (lua_gettop(L)>=2) then
      closehandle(ph);
  end;
{$ENDIF}
end;

function lua_show_selection_list(L: PLua_state): integer; cdecl;
var
  title, Caption: string;
  list: TStringList;
  output: string;
  custom_input: boolean;
  formname: string;
  r: integer;
begin
  if lua_gettop(L) >= 3 then
  begin
    title := Lua_ToString(L, 1);
    Caption := Lua_ToString(L, 2);
    list := lua_to_ce_user_data(L, 3);

    if lua_gettop(L) >= 4 then
      custom_input := lua_toboolean(L, 4)
    else
      custom_input := False;

    if lua_gettop(L) >= 5 then
      formname := Lua_ToString(L, 5)
    else
      formname := '';

    r := show_selection_list(application, title, Caption, list, output, custom_input, nil, formname);

    lua_pushinteger(L, r);
    lua_pushstring(L, output);

    Result := 2;
  end
  else
    Result := 0;

end;

function lua_cpuid(L: PLua_state): integer; cdecl;
var
  a, c: dword;
var
  r: tcpuid_result;
  i: integer;
begin
  if lua_gettop(L) >= 1 then
    a := lua_tointeger(L, 1)
  else
    exit(0);

  if lua_gettop(L) >= 2 then
    c := lua_tointeger(L, 2)
  else
    c := 0;

  r := CPUID(a, c);
  lua_newtable(L);
  i := lua_gettop(L);
  lua_setbasictableentry(L, i, 'EAX', r.eax);
  lua_setbasictableentry(L, i, 'EBX', r.ebx);
  lua_setbasictableentry(L, i, 'ECX', r.ecx);
  lua_setbasictableentry(L, i, 'EDX', r.edx);
  Result := 1;
end;

function lua_gc_set_passive(L: PLua_state): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
    mainform.t_lua_gc_passive.Enabled := lua_toboolean(L, 1);

  Result := 0;
end;

function lua_gc_set_active(L: PLua_state): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
    mainform.t_lua_gc_active.Enabled := lua_toboolean(L, 1);

  if lua_gettop(L) >= 2 then
    mainform.t_lua_gc_active.interval := lua_tointeger(L, 2);

  if lua_gettop(L) >= 3 then
    luagc_min_size := lua_tointeger(L, 3);

  Result := 0;
end;

function lua_get_hotkey_handler_thread(L: PLua_state): integer; cdecl;
begin
  luaclass_new_class(L, hotkeythread);
  Result := 1;
end;

function lua_set_force_cr3_virtual_query_ex(L: PLua_state): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
    force_cr3_virtual_query_ex := lua_toboolean(L, 1);

  Result := 0;
end;

function lua_enum_memory_regions_cr3(L: PLua_state): integer; cdecl;
var
  mbi: TMEMORYBASICINFORMATION;
  cr3: qword;
  maxaddress: qword;
  address: ptruint;
  old_address: ptruint;
  i: integer;
begin
  {$ifdef windows}
  address:=0;

  if lua_gettop(L)>=2 then
    cr3:=lua_tointeger(L,1)
  else
    cr3:=0;

  if lua_gettop(L)>=2 then
    maxAddress:=lua_tointeger(L,2)
  else
    maxaddress:=0;

  lua_newtable(L);
  i:=1;
  while ((maxaddress=0) or (address<maxaddress)) and (newkernelhandler.virtual_query_ex_cr3(cr3, pointer(address),mbi,sizeof(mbi))=sizeof(mbi)) do
  begin
    lua_pushinteger(L,i);
    lua_newtable(L);

    lua_pushstring(L,'BaseAddress');
    lua_pushinteger(L,ptruint(mbi.BaseAddress));
    lua_settable(L,-3);

    lua_pushstring(L,'AllocationBase');
    lua_pushinteger(L,ptruint(mbi.AllocationBase));
    lua_settable(L,-3);

    lua_pushstring(L,'AllocationProtect');
    lua_pushinteger(L,mbi.AllocationProtect);
    lua_settable(L,-3);

    lua_pushstring(L,'RegionSize');
    lua_pushinteger(L,mbi.RegionSize);
    lua_settable(L,-3);

    lua_pushstring(L,'State');
    lua_pushinteger(L,mbi.State);
    lua_settable(L,-3);

    lua_pushstring(L,'Protect');
    lua_pushinteger(L,mbi.Protect);
    lua_settable(L,-3);

    lua_pushstring(L,'Type');
    lua_pushinteger(L,mbi._Type);
    lua_settable(L,-3);

    lua_settable(L,-3);

    old_address:=address;
    address:=address+mbi.RegionSize;
    if address<old_address then break;

    inc(i);
  end;

  result:=1;
{$else}
  Result := 2;
  lua_pushnil(L);
  lua_pushstring(L, 'Not yet implemented');
  {$endif}
end;

function lua_enum_memory_regions(L: PLua_state): integer; cdecl;
var
  mbi: TMEMORYBASICINFORMATION;
  address: ptruint;
  old_address: ptruint;
  i: integer;
  maxAddress: ptruint;
begin
  address := 0;
  if lua_gettop(L) >= 1 then
    maxAddress := lua_tointeger(L, 1)
  else
    maxaddress := 0;

  lua_newtable(L);
  i := 1;
  while ((maxaddress = 0) or (address < maxaddress)) and
    (newkernelhandler.VirtualQueryEx(processhandle, pointer(address), mbi, sizeof(mbi)) = sizeof(mbi)) do
  begin
    lua_pushinteger(L, i);
    lua_newtable(L);

    lua_pushstring(L, 'BaseAddress');
    lua_pushinteger(L, ptruint(mbi.BaseAddress));
    lua_settable(L, -3);

    lua_pushstring(L, 'AllocationBase');
    lua_pushinteger(L, ptruint(mbi.AllocationBase));
    lua_settable(L, -3);

    lua_pushstring(L, 'AllocationProtect');
    lua_pushinteger(L, mbi.AllocationProtect);
    lua_settable(L, -3);

    lua_pushstring(L, 'RegionSize');
    lua_pushinteger(L, mbi.RegionSize);
    lua_settable(L, -3);

    lua_pushstring(L, 'State');
    lua_pushinteger(L, mbi.State);
    lua_settable(L, -3);

    lua_pushstring(L, 'Protect');
    lua_pushinteger(L, mbi.Protect);
    lua_settable(L, -3);

    lua_pushstring(L, 'Type');
    lua_pushinteger(L, mbi._Type);
    lua_settable(L, -3);

    lua_settable(L, -3);

    old_address := address;
    address := address + mbi.RegionSize;
    if address < old_address then break;

    Inc(i);
  end;

  Result := 1;
end;

function lua_enable_windows_symbols(L: PLua_state): integer; cdecl;
begin
  enable_windows_symbols(False);
  Result := 0;
end;

function lua_enable_kernel_symbols(L: PLua_state): integer; cdecl;
begin
  Result := 0;
  symhandler.kernelsymbols := True;
  memory_browser.Kernelmodesymbols1.Checked := True;
  symhandler.reinitialize(True);
end;

function lua_enum_exports(L: PLua_state): integer; cdecl;
var
  address: ptruint;
  path: string;
  self: boolean;
  e: boolean;
  list: TStringList;
  i: integer;
begin

  Result := 0;
  {$IFDEF windows}
  if lua_gettop(L)>=1 then
  begin
    list:=Tstringlist.create;
    try
      if lua_gettop(L)>=2 then
        self:=lua_toboolean(L,2);

      try
        address:=lua_toaddress(L,1,self);
        try
          peinfo_getExportList(address,list);
        except
          exit(0);
        end;
      except
        if lua_isstring(L,1) then
        begin
          path:=Lua_ToString(L,1);
          try
            peinfo_getExportList(path,list);
          except
            exit(0);
          end;
        end;
      end;

      lua_newtable(L);
      for i:=0 to list.count-1 do
      begin
        lua_pushstring(L,list[i]);
        lua_pushinteger(L,ptruint(list.Objects[i]));
        lua_settable(L,-3);
      end;
      result:=1;

    finally
      list.free;
    end;

  end;
{$ENDIF}
end;

function lua_duplicate_handle(L: PLua_state): integer; cdecl;
var
  fromprocess: THandle;
  toprocess: THandle;

  sourcehandle: THandle;
  newhandle: THandle;

  frompid, topid: qword;

  openedfromprocess: boolean = False;
  openedtoprocess: boolean = False;
begin
  Result := 0;
  {$IFDEF windows}
  try

    fromprocess:=GetCurrentProcess;
    toprocess:=processhandle;
    if lua_gettop(L)>=1 then
    begin
      sourcehandle:=lua_tointeger(L,1);

      if lua_gettop(L)>=2 then
      begin
        if lua_gettop(L)>=3 then
        begin
          frompid:=lua_tointeger(L,2);
          topid:=lua_tointeger(L,3);

          if frompid=GetCurrentProcessId then
            fromprocess:=GetCurrentProcess
          else
          if frompid=processid then
            fromprocess:=processhandle
          else
          begin
            fromprocess:=newkernelhandler.openProcess(PROCESS_DUP_HANDLE,false,frompid);
            if fromprocess<>0 then
              openedfromprocess:=true
            else
            begin
              lua_pushnil(L);
              lua_pushstring(L,'Failure opening process '+inttostr(frompid)+' ('+SysErrorMessage(GetLastOSError)+')');
              exit(2);
            end;
          end;

          if topid=GetCurrentProcessId then
            toprocess:=GetCurrentProcess
          else
          if topid=processid then
            toprocess:=processhandle
          else
          begin
            toprocess:=newkernelhandler.openProcess(PROCESS_DUP_HANDLE,false,topid);
            if toprocess<>0 then
              openedtoprocess:=true
            else
            begin
              lua_pushnil(L);
              lua_pushstring(L,'Failure opening process '+inttostr(topid)+' ('+SysErrorMessage(GetLastOSError)+')');
              exit(2);
            end;
          end;
        end
        else
        begin
          if lua_tointeger(L,2)=1 then
          begin
            toprocess:=GetCurrentProcess;
            fromprocess:=processhandle;
          end;
        end;
      end;

      if DuplicateHandle(fromprocess, sourcehandle,toprocess,@newhandle, 0, false, DUPLICATE_SAME_ACCESS) then
      begin
        lua_pushinteger(L,newhandle);
        exit(1);
      end
      else
      begin
        lua_pushnil(L);
        lua_pushstring(L, 'Duplication failed due to :'+SysErrorMessage(GetLastOSError));
        exit(2);
      end;

    end;

  finally
    if openedfromprocess then closehandle(fromprocess);
    if openedtoprocess then closehandle(toprocess);
  end;
{$ENDIF}
end;

function lua_get_operating_system(L: PLua_state): integer; cdecl;
begin
  lua_pushinteger(L,
    {$ifdef windows}
0
    {$else}
    1
    {$endif}
    );
  Result := 1;
end;

function lua_create_color_dialog(L: Plua_State): integer; cdecl;
var
  owner: TComponent;
  cd: TColorDialog;
begin
  Result := 0;

  if lua_gettop(L) = 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  cd := TColorDialog.Create(owner);
  luaclass_new_class(L, cd);
  Result := 1;
end;

function lua_create_color_box(L: Plua_State): integer; cdecl;
var
  owner: TComponent;
  cb: TColorBox;
begin
  Result := 0;

  if lua_gettop(L) = 1 then
    owner := lua_to_ce_user_data(L, 1)
  else
    owner := nil;

  cb := TColorBox.Create(owner);
  luaclass_new_class(L, cb);
  Result := 1;
end;

function lua_create_auto_assembler_form(L: Plua_State): integer; cdecl;
var
  f: tfrm_auto_inject;
begin
  f := tfrm_auto_inject.Create(application);
  if lua_gettop(L) >= 1 then
    f.assemblescreen.Text := Lua_ToString(L, 1);

  f.Show;

  luaclass_new_class(L, f);
  Result := 1;
end;

function lua_get_rtti_class_name(L: Plua_State): integer; cdecl;
var
  address: ptruint;
  ClassName: string;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    address := lua_tointeger(L, 1);
    if get_rtti_class_name(address, ClassName) then
    begin
      lua_pushstring(L, ClassName);
      exit(1);
    end;
  end;

end;

function lua_get_auto_run_path(L: Plua_State): integer; cdecl;
begin
  lua_pushstring(L, autorunpath);
  exit(1);
end;

function lua_extractfilenamewithoutext(L: Plua_State): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
  begin
    lua_pushstring(L, ExtractFileNameWithoutExt(Lua_ToString(L, 1)));
    exit(1);
  end
  else
    exit(0);
end;

function lua_extractfileext(L: Plua_State): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
  begin
    lua_pushstring(L, ExtractFileExt(Lua_ToString(L, 1)));
    exit(1);
  end
  else
    exit(0);
end;

function lua_extract_file_name(L: Plua_State): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
  begin
    lua_pushstring(L, ExtractFileName(Lua_ToString(L, 1)));
    exit(1);
  end
  else
    exit(0);
end;

function lua_extract_file_path(L: Plua_State): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
  begin
    lua_pushstring(L, ExtractFilePath(Lua_ToString(L, 1)));
    exit(1);
  end
  else
    exit(0);

end;

function lua_trim(L: Plua_State): integer; cdecl;
var
  s: string;
begin
  if lua_gettop(L) >= 1 then
  begin
    s := Lua_ToString(L, 1);
    lua_pushstring(L, trim(s));
  end
  else
    lua_pushnil(L);

  Result := 1;
end;

function lua_string_split(L: Plua_State): integer; cdecl;
var
  s: string;
  sep: string;

  arr: TStringDynArray;
  i: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    s := Lua_ToString(L, 1);
    sep := Lua_ToString(L, 2);

    arr := SplitString(s, sep);

    lua_pop(L, lua_gettop(L));
    if lua_checkstack(L, length(arr)) then
    begin
      for i := 0 to length(arr) - 1 do
        lua_pushstring(L, arr[i]);

      Result := length(arr);
    end;
  end;
end;

function lua_string_endswith(L: Plua_State): integer; cdecl;
var
  s, endswith: string;
  ignoreCase: boolean;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    s := Lua_ToString(L, 1);
    endswith := Lua_ToString(L, 2);

    if lua_gettop(L) >= 3 then
      ignorecase := lua_toboolean(L, 3)
    else
      ignorecase := False;

    lua_pushboolean(L, s.EndsWith(endswith, ignorecase));
    Result := 1;
  end;
end;

function lua_string_startswith(L: Plua_State): integer; cdecl;
var
  s, searchstring: string;
  ignoreCase: boolean;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    s := Lua_ToString(L, 1);
    searchstring := Lua_ToString(L, 2);

    if lua_gettop(L) >= 3 then
      ignorecase := lua_toboolean(L, 3)
    else
      ignorecase := False;

    lua_pushboolean(L, s.StartsWith(searchstring, ignorecase));
    Result := 1;
  end;
end;

function lua_register_lua_function_highlight(L: Plua_State): integer; cdecl;
begin
  if luasyntax_string_hash_list <> nil then
    luasyntax_string_hash_list.Add(Lua_ToString(L, -1));

  Result := 0;
end;

function lua_unregister_lua_function_highlight(L: Plua_State): integer; cdecl;
begin
  if luasyntax_string_hash_list <> nil then
    luasyntax_string_hash_list.Remove(Lua_ToString(L, -1));

  Result := 0;
end;

function lua_set_progress_state(L: Plua_State): integer; cdecl;
begin
  {$ifdef windows}
  if lua_gettop(L)>=1 then
    SetProgressState(t_task_bar_progress_state(lua_tointeger(L,1)));
{$endif}
  Result := 0;
end;

function lua_set_progress_value(L: Plua_State): integer; cdecl;
begin
  {$ifdef windows}
  if lua_gettop(L)>=2 then
    SetProgressValue(lua_tointeger(L,1), lua_tointeger(L,2));
{$endif}

  Result := 0;
end;

function _lua_compile(L: Plua_State; isfile: boolean): integer; cdecl;
var
  s: string;
  a: ptruint = 0;

  bytes: tmemorystream = nil;
  symbollist: TStringList = nil;

  errorlog: TStringList = nil;
  bw: size_t;

  targetself: boolean;

  ph: THandle;

  i: integer;
  list: TStringList = nil;
  Count: integer;
  use_kernel_alloc: boolean;

  no_debug: boolean;
  ln: t_source_code_info;
  tr: ttcc_region_list;
  oldprotect: dword;

  mbi: TMEMORYBASICINFORMATION;
begin
  {$ifdef darwin}
  outputdebugstring('lua compile()');
{$endif}

  if lua_gettop(L) >= 1 then
  begin
    if lua_isstring(L, 1) then
    begin
      s := Lua_ToString(L, 1);
    end
    else
    if lua_istable(L, 1) then
    begin
      list := TStringList.Create;
      Count := lua_objlen(L, 1);

      for i := 1 to Count do
      begin
        lua_pushinteger(L, i);
        lua_gettable(L, 1);
        list.add(Lua_ToString(L, -1));
        lua_pop(L, 1);
      end;
    end;

    if (s = '') and ((list = nil) or (list.Count = 0)) then
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'Nothing to compile');
      exit(2);
    end;

    if lua_gettop(L) >= 2 then
      a := lua_toaddress(L, 2)
    else
      a := 0;

    if lua_gettop(L) >= 3 then
      targetself := lua_toboolean(L, 3)
    else
      targetself := False;

    if targetself then
      ph := GetCurrentProcess
    else
      ph := processhandle;

    if lua_gettop(L) >= 4 then
      use_kernel_alloc := lua_toboolean(L, 4)
    else
      use_kernel_alloc := False;

    if lua_gettop(L) >= 5 then
      no_debug := lua_toboolean(L, 5)
    else
      no_debug := False;

    bytes := tmemorystream.Create;
    errorlog := TStringList.Create;

    if isfile and (list = nil) then
    begin
      list := TStringList.Create;
      list.add(s);
    end;

    try

      if a = 0 then
      begin
        {$ifdef darwin}
        outputdebugstring('testcompiling()');
{$endif}
        if ((list = nil) and (not tcc.compileScript(s, $00400000, bytes, nil, nil,
          nil, errorlog, nil, targetself))) or ((list <> nil) and
          (((not isfile) and
          (not tcc.compile_scripts(list, $00400000, bytes, nil, nil, nil, errorlog, targetself))) or
          ((isfile) and
          (not tcc.compile_project(list, $00400000, bytes, nil, nil, nil, errorlog, targetself))))) then
        begin
          lua_pop(L, lua_gettop(L));
          lua_pushnil(L);
          lua_pushstring(L, errorlog.Text);
          if list <> nil then
            FreeAndNil(list);
          exit(2);
        end;

        {$ifdef darwin}
        outputdebugstring('testcompile success');
{$endif}

        {$ifdef windows}
        if use_kernel_alloc then
          a:=ptruint(kernelalloc(bytes.size*2))
        else
{$endif}
        begin
          if system_supports_writable_executable_memory then
          begin
            {$ifdef darwin}
            outputdebugstring('allocating as RWX');
{$endif}
            a := ptruint(VirtualAllocEx(ph, nil, bytes.Size * 2, MEM_RESERVE or
              MEM_COMMIT, PAGE_EXECUTE_READWRITE));
          end
          else
          begin
            {$ifdef darwin}
            outputdebugstring('allocating as RW');
{$endif}
            a := ptruint(VirtualAllocEx(ph, nil, bytes.Size * 2, MEM_RESERVE or
              MEM_COMMIT, PAGE_READWRITE));

            {$ifdef darwin}
            if VirtualQueryEx(ph, pointer(a),mbi,sizeof(mbi))=sizeof(mbi) then
            begin
              outputdebugstring('protect='+mbi.Protect.ToString+' ('+mbi.macProtect.ToString+')');
            end
            else
              outputdebugstring('VirtualQueryEx failed');
{$endif}
          end;
        end;

        if a = 0 then
        begin
          lua_pop(L, lua_gettop(L));
          lua_pushnil(L);
          lua_pushstring(L, 'Allocation error.  Failed to allocate ' + IntToStr(
            bytes.size) + ' bytes of memory');

          if list <> nil then
            FreeAndNil(list);
          exit(2);
        end;

        bytes.Clear;
        errorlog.Clear;
      end;

      symbollist := TStringList.Create;

      if not no_debug then
        ln := t_source_code_info.Create
      else
        ln := nil;

      tr := ttcc_region_list.Create;

      if ((list = nil) and (not tcc.compileScript(s, a, bytes, symbollist, tr, ln,
        errorlog, nil, targetself))) or ((list <> nil) and
        (((not isfile) and
        (not tcc.compile_scripts(list, a, bytes, symbollist, tr, ln, errorlog, targetself))) or
        ((isfile) and
        (not tcc.compile_project(list, a, bytes, symbollist, tr, ln, errorlog, targetself))))) then
      begin
        lua_pop(L, lua_gettop(L));
        lua_pushnil(L);
        lua_pushstring(L, errorlog.Text);

        if list <> nil then
          FreeAndNil(list);

        if symbollist <> nil then
          FreeAndNil(symbollist);

        exit(2);
      end;
      if writeprocessmemory(ph, pointer(a), bytes.memory, bytes.size, bw) then
      begin
        lua_newtable(L);

        for i := 0 to symbollist.Count - 1 do
        begin
          if ptruint(symbollist.objects[i]) < a + bytes.size then
          begin
            lua_pushstring(L, symbollist[i]);
            lua_pushinteger(L, ptruint(symbollist.objects[i]));
            lua_settable(L, -3);
          end;
        end;

        Result := 1;

        if errorlog.Count > 0 then
        begin
          lua_pushstring(L, errorlog.Text);
          Result := 2;
        end;

        if not system_supports_writable_executable_memory then
        begin
          OutputDebugString('Setting protections accordingly');
          for i := 0 to tr.Count - 1 do
          begin
            OutputDebugString(format('%p : %d', [pointer(tr[i].address), tr[i].protection]));
            virtualprotectex(processhandle, pointer(tr[i].address), tr[i].size,
              tr[i].protection, oldprotect);
          end;
        end;
      end
      else
      begin
        lua_pop(L, lua_gettop(L));
        lua_pushnil(L);
        lua_pushstring(L, 'Failure writing memory');
        exit(2);
      end;

    finally
      if symbollist <> nil then FreeAndNil(symbollist);
      FreeAndNil(bytes);
      FreeAndNil(errorlog);
    end;
  end;
end;

function lua_compile(L: Plua_State): integer; cdecl;
begin
  exit(_lua_compile(L, False));
end;

function lua_compilefiles(L: Plua_State): integer; cdecl;
begin
  exit(_lua_compile(L, True));
end;

function lua_add_c_include_path(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
    tcc_add_c_include_path(Lua_ToString(L, 1));
end;

function lua_remove_c_include_path(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
    tcc_remove_c_include_path(Lua_ToString(L, 1));
end;

function lua_compiletcclib(L: Plua_State): integer; cdecl;
var
  libfile: string;
  sname: string;
  address: ptruint;
  slist: t_symbol_list_handler;

  lowest_address: ptruint = 0;
  highest_address: ptruint = 0;
begin

  libfile := debloat_engine_dir + 'tcclib' + PathDelim + 'lib' + PathDelim + 'libtcc1.c';
  if not fileexists(libfile) then
    libfile := debloat_engine_dir + '..' + PathDelim + 'tcclib' + PathDelim + 'lib' + PathDelim + 'libtcc1.c';

  if fileexists(libfile) then
  begin
    lua_settop(L, 0);
    lua_newtable(L);
    lua_pushinteger(L, 1);
    lua_pushstring(L, libfile);
    lua_settable(L, -3);
    Result := lua_compilefiles(L);

    if Result > 0 then
    begin

      if lua_istable(L, -1) then
      begin
        slist := t_symbol_list_handler.Create;
        slist.PID := processhandler.processid;
        slist.Name := 'TCC Library';

        lua_pushnil(L);
        while lua_next(L, -2) <> 0 do
        begin
          sname := Lua_ToString(L, -2);
          address := lua_tointeger(L, -1);
          if lowest_address = 0 then lowest_address := address
          else
            lowest_address := min(lowest_address, address);
          if highest_address = 0 then highest_address := address
          else
            highest_address := max(highest_address, address);

          try
            slist.AddSymbol('tcclib', sname, address, 1);
          except
          end;
          lua_pop(L, 1);
        end;

        slist.AddModule('tcc.lib', libfile, lowest_address, highest_address - lowest_address,
          processhandler.is64Bit);
        symhandler.add_symbol_list(slist);

        lua_pushboolean(L, True);
        exit(1);
      end
      else
        exit;
    end
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L, 'invalid compilation result');
      exit(2);
    end;
  end
  else
  begin
    lua_pushnil(L);
    lua_pushstring(L, libfile + ' could not be found');
    exit(2);
  end;
end;

function lua_dot_net_execute_class_method(L: Plua_State): integer; cdecl;
var
  path: string;
  namespace: string;
  methodname: string;
  ClassName: string;
  parameters: string;

  r: integer;
begin
  if lua_gettop(L) < 5 then
  begin
    lua_pushnil(L);
    lua_pushstring(L,
      'Incorrect parameter count (needed 5: path,namespace,classname,methodname, parameters)');
    exit(2);
  end;

  path := Lua_ToString(L, 1);
  namespace := Lua_ToString(L, 2);
  ClassName := Lua_ToString(L, 3);
  methodname := Lua_ToString(L, 4);
  parameters := Lua_ToString(L, 5);
  r := dot_net_execute_class_method(path, namespace, ClassName, methodname, parameters);
  lua_pushinteger(L, r);
  Result := 1;
end;

function lua_compilecs(L: Plua_State): integer; cdecl;
var
  references: TStringList;
  script: string;
  fn: string;

  core_assembly: string;
begin
  try
    if lua_gettop(L) < 1 then raise Exception.Create('script parameter missing');

    script := Lua_ToString(L, 1);
    references := TStringList.Create;

    try
      if lua_gettop(L) > 1 then
      begin
        if lua_isstring(L, 2) then
          references.add(lua_tostring(L, 2))
        else
        begin
          lua_pushnil(L);
          while lua_next(L, 2) <> 0 do
          begin
            references.add(Lua_ToString(L, -1));
            lua_pop(L, 1);
          end;
        end;
      end;

      if lua_gettop(L) > 2 then
        core_assembly := Lua_ToString(L, 3)
      else
        core_assembly := '';

      fn := compilecsharp(script, references, core_assembly);
      lua_pushstring(L, fn);
      Result := 1;
    finally
      references.Free;
    end;

  except
    on e: Exception do
    begin
      lua_pushnil(L);
      lua_pushstring(L, e.message);
      exit(2);
    end;
  end;
end;

function lua_sign_extend(L: Plua_State): integer; cdecl;
var
  Value: qword;
  most_significant_bit: integer;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    Value := lua_tointeger(L, 1);
    most_significant_bit := lua_tointeger(L, 2);
    if (Value shr most_significant_bit) = 1 then
      Value := Value or ((qword($ffffffffffffffff) shl most_significant_bit));

    lua_pushinteger(L, Value);
    Result := 1;
  end
  else
  begin
    lua_pushnil(L);
    lua_pushstring(L, 'Incorrect paremeters: signExtend(value,mostSignificantBit)');
    exit(2);
  end;
end;

function lua_dark_mode(L: Plua_State): integer; cdecl;
begin
  Result := 1;
  lua_pushboolean(L, should_apps_use_dark_mode);
end;

function lua_get_ce_name(L: Plua_State): integer; cdecl;
begin
  lua_pushstring(L, strDebloatEngine);
  exit(1);
end;

function lua_get_temp_folder(L: Plua_State): integer; cdecl;
begin
  lua_pushstring(L, GetTempDir);
  exit(1);
end;

function lua_delete_file(L: Plua_State): integer; cdecl;
var
  s: string;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    s := Lua_ToString(L, 1);
    lua_pushboolean(L, DeleteFile(s));
    exit(1);
  end;
end;

function lua_file_exists(L: Plua_State): integer; cdecl;
var
  s: string;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    s := Lua_ToString(L, 1);
    lua_pushboolean(L, FileExists(s));
    exit(1);
  end;
end;

function lua_get_next_readable_page_cr3(L: Plua_State): integer; cdecl;
var
  cr3: qword;
  address: qword;
  newaddress: ptruint;
begin

  Result := 0;
  {$ifdef windows}
  if lua_gettop(L)>=2 then
  begin
    cr3:=lua_tointeger(L,1) and MAXPHYADDRMASKPB;
    address:=lua_toaddress(L,2);

    if get_next_readable_page_cr3(cr3, address, newaddress) then
    begin
      lua_pushinteger(L,newaddress);
      result:=1;
    end;

  end;
{$endif}
end;

function lua_get_page_info_cr3(L: Plua_State): integer; cdecl;
var
  cr3: qword;
  address: qword;
  mbi: TMEMORYBASICINFORMATION;
begin
  Result := 0;
  {$ifdef windows}
  if lua_gettop(L)>=2 then
  begin
    cr3:=lua_tointeger(L,1) and MAXPHYADDRMASKPB;
    address:=lua_toaddress(L,2);

    if get_page_info_cr3(cr3,address,mbi) then
    begin
      lua_newtable(L);

      lua_pushstring(L,'BaseAddress');
      lua_pushinteger(L,ptruint(mbi.BaseAddress));
      lua_settable(L,-3);

      lua_pushstring(L,'RegionSize');
      lua_pushinteger(L,mbi.RegionSize);
      lua_settable(L,-3);

      lua_pushstring(L,'Protect');
      lua_pushinteger(L,mbi.Protect);
      lua_settable(L,-3);

      result:=1;
    end;
  end;
{$endif}
end;

function lua_grow_memory_region(L: Plua_State): integer; cdecl;
var
  address: qword;
  paddress: pointer;
  newsize: integer;
  mbi, mbi2: TMemoryBasicInformation;

  mem: pointer;
  bc: size_t;
  p: dword;
  r: boolean;
begin
  {$ifdef windows}
  if processid=GetCurrentProcessId then
  begin
    lua_pushnil(L);
    lua_pushstring(L,'Can''t grow memoryregions inside myself');
    exit(2);
  end;

  result:=0;
  if lua_Gettop(L)>=2 then
  begin
    address:=lua_toaddress(L,1);
    newsize:=lua_tointeger(L,2);

    ntsuspendProcess(processhandle);

    try
      if virtualqueryex(processhandle, pointer(address), mbi, sizeof(mbi))=sizeof(mbi) then
      begin
        if mbi._Type<>MEM_PRIVATE then
        begin
          lua_pushnil(L);
          lua_pushstring(L,'Can only resize private type memory');
          exit(2);
        end;

        if mbi.State<>MEM_COMMIT then
        begin
          lua_pushnil(L);
          lua_pushstring(L,'Must be commited memory');
          exit(2);
        end;

        if mbi.RegionSize>newsize then
        begin
          lua_pushnil(L);
          lua_pushstring(L,'New size is smaller than the given region');
          exit(2);
        end;

        if (ptruint(mbi.BaseAddress) and qword(not qword($fff)))<>ptruint(mbi.AllocationBase) then
        begin
          lua_pushnil(L);
          lua_pushstring(L,'Can only resize a standalone memoryregion');
          exit(2);
        end;

        if virtualqueryex(processhandle, pointer(address+mbi.RegionSize), mbi2, sizeof(mbi2))<>sizeof(mbi2) then
        begin
          lua_pushnil(L);
          lua_pushstring(L,'Failure obtaining subsequent memoryregion info');
          exit(2);
        end;

        if mbi2.State<>MEM_FREE then
        begin
          lua_pushnil(L);
          lua_pushstring(L,'Failure growing the region as the next region is not free');
          exit(2);
        end;

        mem:=getmem(newsize);
        ZeroMemory(mem,newsize);

        try

          r:=ReadProcessMemory(processhandle, pointer(mbi.BaseAddress), mem, mbi.RegionSize,bc);

          if (not r) or (bc<>mbi.RegionSize) then
          begin
            lua_pushnil(L);
            lua_pushstring(L,'Failure reading original memory');
            exit(2);
          end;

          if not VirtualFreeEx(processhandle, mbi.BaseAddress, 0, MEM_RELEASE) then
          begin
            lua_pushnil(L);
            lua_pushstring(L,'Failure releasing the original memoryregion');
            exit(2);
          end;

          paddress:=VirtualAllocEx(processhandle,mbi.BaseAddress,newsize,MEM_COMMIT or MEM_RESERVE, PAGE_EXECUTE_READWRITE);

          if (paddress=nil) or (paddress<>mbi.BaseAddress) then
          begin
            errorbeep;

            paddress:=VirtualAllocEx(processhandle,mbi.BaseAddress,mbi.RegionSize,MEM_COMMIT or MEM_RESERVE, PAGE_EXECUTE_READWRITE);

            if (paddress=nil) or (paddress<>mbi.BaseAddress) then
            begin
              errorbeep;
              errorbeep;

              lua_pushnil(L);
              lua_pushstring(L,'Failure allocating memory at the original region. Failed to restore original allocation. ALL DATA LOST, EXPECT MEMORY ERRORS!');
              exit(2);
            end;

            if not WriteProcessMemory(processhandle, mbi.BaseAddress,mem,mbi.RegionSize,bc) then
            begin
              lua_pushnil(L);
              lua_pushstring(L,'Failure allocating memory at the original region. Restoration of data failed. ALL DATA LOST!');
              exit(2);
            end;

            VirtualProtectEx(processhandle, mbi.BaseAddress, mbi.RegionSize, mbi.Protect,p);

            lua_pushnil(L);
            lua_pushstring(L,'Failure allocating memory at the original region. No data lost');
            exit(2);
          end;

          r:=WriteProcessMemory(processhandle, mbi.BaseAddress,mem,newsize,bc);

          if (not r) or (bc<>newsize) then
          begin
            lua_pushnil(L);
            lua_pushstring(L,'Failure restoring data in reallocated block. ALL DATA LOST!');
            exit(2);
          end;

          lua_pushinteger(L,ptruint(mbi.BaseAddress)+mbi.RegionSize);
          exit(1);
        finally
          freemem(mem);
        end;
      end
      else
      begin
        lua_pushnil(L);
        lua_pushstring(L,'Failure obtaining target memory information');
        exit(2);
      end;
    finally
      ntResumeProcess(processhandle);
    end
  end;
{$else}
  exit(0);
  {$endif}
end;

function lua_get_global_variable(L: Plua_State): integer; cdecl;
var
  s: string;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    s := Lua_ToString(L, 1);

    lua_getglobal(lua_vm, PChar(s));

    Result := 1;

    case lua_type(lua_vm, -1) of
      LUA_TNIL: lua_pushnil(L);
      LUA_TBOOLEAN: lua_pushboolean(L, lua_toboolean(lua_vm, -1));
      LUA_TLIGHTUSERDATA: lua_pushlightuserdata(L, lua_to_ce_user_data(lua_vm, -1));
      LUA_TNUMBER: lua_pushnumber(L, lua_tonumber(lua_vm, -1));
      LUA_TSTRING: lua_pushstring(L, Lua_ToString(lua_vm, -1));
      LUA_TUSERDATA: lua_pushlightuserdata(L, lua_touserdata(lua_vm, -1));
      else
        Result := 0;
    end;

    lua_pop(lua_vm, 1);
  end;

end;

function lua_set_global_variable(L: Plua_State): integer; cdecl;
var
  s: string;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin
    s := Lua_ToString(L, 1);

    case lua_type(L, 2) of
      LUA_TNIL: lua_pushnil(lua_vm);
      LUA_TBOOLEAN: lua_pushboolean(lua_vm, lua_toboolean(L, -1));
      LUA_TLIGHTUSERDATA: lua_pushlightuserdata(L, lua_to_ce_user_data(lua_vm, -1));
      LUA_TNUMBER: lua_pushnumber(lua_vm, lua_tonumber(L, -1));
      LUA_TSTRING: lua_pushstring(lua_vm, Lua_ToString(L, -1));
      LUA_TUSERDATA: lua_pushlightuserdata(lua_vm, lua_touserdata(L, -1));
      else
        exit(0);
    end;

    lua_setglobal(lua_vm, PChar(s));
    lua_pushboolean(L, True);
    exit(1);
  end;
end;

function lua_release_debug_files(L: Plua_State): integer; cdecl;
begin
  symhandler.stop_symbol_loader_thread;
  exit(0);
end;

function lua_enum_registered_symbols(L: Plua_State): integer; cdecl;
var
  list: t_userdefined_symbols_list;
  s: integer;
  i: integer;
begin
  list := [];
  symhandler.enumerate_userdefined_symbols(list);

  lua_createtable(L, length(list), 0);
  for i := 0 to length(list) - 1 do
  begin
    s := 2;
    if list[i].allocsize > 0 then Inc(s, 2);
    if list[i].do_not_save then Inc(s);

    lua_pushinteger(L, i + 1);
    lua_createtable(L, 0, s);

    lua_pushstring(L, 'symbolname');
    lua_pushstring(L, list[i].symbolname);
    lua_settable(L, -3);
    lua_pushstring(L, 'address');
    lua_pushinteger(L, list[i].address);
    lua_settable(L, -3);

    if list[i].allocsize > 0 then
    begin
      lua_pushstring(L, 'allocsize');
      lua_pushinteger(L, list[i].allocsize);
      lua_settable(L, -3);
      lua_pushstring(L, 'processid');
      lua_pushinteger(L, list[i].processid);
      lua_settable(L, -3);
    end;

    if list[i].do_not_save then
    begin
      lua_pushstring(L, 'donotsave');
      lua_pushboolean(L, list[i].do_not_save);
      lua_settable(L, -3);
    end;

    lua_settable(L, -3);
  end;

  Result := 1;
end;

function lua_delete_all_userdefined_symbols(L: Plua_State): integer; cdecl;
begin
  symhandler.delete_all_userdefined_symbols;
  exit(0);
end;

function lua_load_ce_server_extension(L: Plua_State): integer; cdecl;
var
  c: tce_connection;
begin
  c := getConnection;

  if c <> nil then
  begin
    if processhandle <> 0 then
    begin
      lua_pushboolean(L, c.loadExtension(processhandle));
      exit(1);
    end
    else
    begin
      lua_pushboolean(L, False);
      lua_pushstring(L, 'No process open');
      exit(2);
    end;
  end
  else
  begin
    lua_pushboolean(L, False);
    lua_pushstring(L, 'Not connected');
    exit(2);
  end;
end;

function lua_is_connected_to_ce_server(L: Plua_State): integer; cdecl;
begin
  lua_pushboolean(L, getConnection <> nil);
  Result := 1;
end;

function lua_get_ce_server_path(L: Plua_State): integer; cdecl;
begin
  if getconnection <> nil then
    lua_pushstring(L, getconnection.get_server_path)
  else
    lua_pushnil(L);

  Result := 1;
end;

{$ifdef darwin}
function lua_create_mach_thread(L: Plua_State):integer; cdecl;
var
  address: qword;
  created_thread: thread_act_t;
  ca64: TARM64CONTEXT;

  stack: pointer;
  i: integer;
begin
  result:=0;
  if lua_gettop(L)>=1 then
  begin
    address:=lua_tointeger(L,1);

    stack:=VirtualAllocEx(processhandle,nil,64*1024,MEM_RESERVE or MEM_COMMIT, PAGE_READWRITE);
    if stack=nil then
    begin
      lua_pushnil(L);
      lua_pushstring(L,'stack creation failure');
      exit(2);
    end;
    if macport.thread_create(processhandle, created_thread)=0 then
    begin

      if processhandler.system_architecture=arch_arm then
      begin
        ca64.ContextFlags:=MACAARCH64_CONTEXT_ALL;
        macport.get_thread_context_arm64(created_thread,ca64);
        ca64.SP:=ptruint(stack)+64*1024-1;
        ca64.SP:=ca64.SP and $ffffffffffffff80;
        ca64.PC:=address;

        macport.set_thread_context_arm64(created_thread, ca64);

        i:=ResumeThread(created_thread);

        lua_pushinteger(L,i);
        lua_pushinteger(L, created_thread);
        exit(2);
      end
      else
      begin
      end;
    end
    else
    begin
      lua_pushnil(L);
      lua_pushstring(L,'thread_create failure');
      exit(2);
    end;

  end;

end;
{$endif}

function lua_invert_color(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if lua_gettop(L) >= 1 then
  begin
    lua_pushinteger(L, InvertColor(lua_tointeger(L, 1)));
    Result := 1;
  end;
end;

function lua_convert_to_utf8(L: Plua_State): integer; cdecl;
var
  s: rawbytestring;
  b: pbytearray;
  p: pchar;
  size: size_t;

  cp: TSystemCodePage;
begin
  Result := 0;
  if lua_gettop(L) >= 2 then
  begin

    if lua_istable(L, 1) then
    begin
      size := lua_objlen(L, 2);
      getmem(b, size + 1);
      read_bytes_from_table(L, 1, b, size);
      b[size] := 0;
      setlength(s, size);
      copymemory(@s[1], b, size);

      freemem(b);
    end
    else
    begin
      p := lua_tolstring(L, 1, @size);
      setlength(s, size);
      copymemory(@s[1], b, size);
    end;

    cp := lua_tointeger(L, 2);

    SetCodePage(s, cp, False);
    SetCodePage(s, CP_UTF8, True);

    lua_pushstring(L, s);
  end;

end;

function lua_sync_symbols_now(L: Plua_State): integer; cdecl;
var
  retrieve_only: boolean;
begin
  if lua_gettop(L) >= 1 then
    retrieve_only := lua_toboolean(L, 1)
  else
    retrieve_only := False;

  sync_symbols_now(retrieve_only);
  Result := 0;
end;

function lua_set_thread_safety_check(L: Plua_State): integer; cdecl;
begin
  if lua_gettop(L) >= 1 then
    threadsafetycheck := lua_toboolean(L, 1);

  Result := 0;
end;

function lua_gdb_connected(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if (current_debugger_interface <> nil) and (current_debugger_interface is
    tgdb_server_debugger_interface) then
  begin
    lua_pushboolean(L, tgdb_server_debugger_interface(current_debugger_interface).isConnected);
    Result := 1;
  end;
end;

function lua_gdb_stopped(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if (current_debugger_interface <> nil) and (current_debugger_interface is
    tgdb_server_debugger_interface) then
  begin
    lua_pushboolean(L, tgdb_server_debugger_interface(current_debugger_interface).isStopped);
    Result := 1;
  end;
end;

function lua_gdb_break(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if (current_debugger_interface <> nil) and (current_debugger_interface is
    tgdb_server_debugger_interface) then
  begin
    tgdb_server_debugger_interface(current_debugger_interface).obtain_lock;
    tgdb_server_debugger_interface(current_debugger_interface).suspend_process;

    lua_pushboolean(L, True);
    Result := 2;
  end;
end;

function lua_gdb_get_current_instructionpointer(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if (current_debugger_interface <> nil) and (current_debugger_interface is
    tgdb_server_debugger_interface) then
  begin
    lua_pushinteger(L, tgdb_server_debugger_interface(
      current_debugger_interface).currentprogramcounter);
    Result := 1;
  end;
end;

function lua_gdb_set_current_instructionpointer(L: Plua_State): integer; cdecl;
var
  a: ptruint;
begin
  Result := 0;
  if (lua_gettop(L) >= 1) and (current_debugger_interface <> nil) and
    (current_debugger_interface is tgdb_server_debugger_interface) then
  begin
    a := lua_toaddress(L, 1);

    tgdb_server_debugger_interface(current_debugger_interface).currentprogramcounter := a;
  end;
end;

function lua_gdb_resumefrombreak(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if (current_debugger_interface <> nil) and (current_debugger_interface is
    tgdb_server_debugger_interface) then
  begin

    tgdb_server_debugger_interface(current_debugger_interface).resume_process;
    tgdb_server_debugger_interface(current_debugger_interface).ReleaseLock;
    Result := 1;
  end;
end;

function lua_gdb_command(L: Plua_State): integer; cdecl;
var
  s: string;
  timeout: dword;
  r: string;
begin
  Result := 0;
  if (current_debugger_interface <> nil) and (current_debugger_interface is
    tgdb_server_debugger_interface) then
  begin
    if lua_gettop(L) >= 1 then
      s := Lua_ToString(L, 1)
    else
      s := '';

    if lua_gettop(L) >= 2 then
      timeout := lua_tointeger(L, 2)
    else
      timeout := 2000;

    r := tgdb_server_debugger_interface(current_debugger_interface).debug_packet(s, timeout);

    lua_pushstring(L, r);
    Result := 1;
  end;
end;

function lua_gdb_getcurrentstopreason(L: Plua_State): integer; cdecl;
begin
  Result := 0;
  if (current_debugger_interface <> nil) and (current_debugger_interface is
    tgdb_server_debugger_interface) and tgdb_server_debugger_interface(
    current_debugger_interface).isStopped then
  begin
    lua_pushstring(L, tgdb_server_debugger_interface(
      current_debugger_interface).get_current_stop_packet);
    Result := 1;
  end;
end;

procedure init_limited_luastate(L: Plua_State);
begin
  luaL_openlibs(L);

  lua_register(L, 'print', print);
  lua_register(L, 'sleep', lua_sleep);
  lua_register(L, 'cheatEngineIs64Bit', cheat_engine_is64_bit);
  lua_register(L, 'targetIs64Bit', target_is64_bit);

  lua_register(L, 'targetIsX86', target_is_x86);
  lua_register(L, 'targetIsArm', target_is_arm);
  lua_register(L, 'targetIsAndroid', target_is_android);
  {$ifdef darwin}
  lua_register(L, 'targetIsRosetta', target_is_rosetta);

{$endif}

  lua_register(L, 'getABI', get_abi);

  lua_register(L, 'readBytes', readbytes);
  lua_register(L, 'writeBytes', writebytes);
  lua_register(L, 'readByte', read_short_integer);
  lua_register(L, 'readShortInteger', read_short_integer);
  lua_register(L, 'readSmallInteger', read_small_integer);
  lua_register(L, 'readInteger', readInteger);
  lua_register(L, 'readQword', readQword);
  lua_register(L, 'readPointer', read_pointer);
  lua_register(L, 'readFloat', readFloat);
  lua_register(L, 'readDouble', readDouble);
  lua_register(L, 'readString', readString);
  lua_register(L, 'readByteLocal', read_short_integer_local);
  lua_register(L, 'readShortIntegerLocal', read_short_integer_local);
  lua_register(L, 'readSmallIntegerLocal', read_small_integer_local);
  lua_register(L, 'readIntegerLocal', read_integer_local);
  lua_register(L, 'readQwordLocal', read_qword_local);
  lua_register(L, 'readPointerLocal', read_pointer_local);
  lua_register(L, 'readFloatLocal', read_float_local);
  lua_register(L, 'readDoubleLocal', read_double_local);
  lua_register(L, 'readStringLocal', read_string_local);

  lua_register(L, 'writeShortInteger', write_short_integer);
  lua_register(L, 'writeByte', write_short_integer);
  lua_register(L, 'writeSmallInteger', write_small_integer);
  lua_register(L, 'writeInteger', writeInteger);
  lua_register(L, 'writeQword', writeQword);
  lua_register(L, 'writePointer', write_pointer);
  lua_register(L, 'writeFloat', writeFloat);
  lua_register(L, 'writeDouble', writeDouble);
  lua_register(L, 'writeString', writeString);
  lua_register(L, 'writeByteLocal', write_short_integer_local);
  lua_register(L, 'writeShortIntegerLocal', write_short_integer_local);
  lua_register(L, 'writeSmallIntegerLocal', write_small_integer_local);
  lua_register(L, 'writeIntegerLocal', write_integer_local);
  lua_register(L, 'writeQwordLocal', write_qword_local);
  lua_register(L, 'writePointerLocal', write_pointer_local);
  lua_register(L, 'writeFloatLocal', write_float_local);
  lua_register(L, 'writeDoubleLocal', write_double_local);
  lua_register(L, 'writeStringLocal', write_string_local);

  lua_register(L, 'readBytesLocal', read_bytes_local);
  lua_register(L, 'writeBytesLocal', write_bytes_local);
  lua_register(L, 'getAddress', getAddress);
  lua_register(L, 'getAddressSafe', get_address_safe);

  lua_register(L, 'getCurrentThreadID', lua_get_current_thread_id);
  lua_register(L, 'inMainThread', in_main_thread);
  lua_register(L, 'synchronize', lua_synchronize);
  lua_register(L, 'queue', lua_queue);

  lua_register(L, 'pause', pause);
  lua_register(L, 'unpause', unpause);

  lua_register(L, 'autoAssemble', auto_assemble_lua);
  lua_register(L, 'autoAssembleCheck', auto_assemble_check_lua);
  lua_register(L, 'assemble', lua_assemble);
  lua_register(L, 'deAlloc', de_alloc_lua);
  lua_register(L, 'deAllocLocal', de_alloc_local_lua);
  lua_register(L, 'showMessage', show_message_lua);
  lua_register(L, 'inputQuery', input_query_lua);
  lua_register(L, 'getPixel', getPixel);
  lua_register(L, 'getMousePos', getMousePos);
  lua_register(L, 'setMousePos', setMousePos);
  lua_register(L, 'createTableEntry', create_table_entry);
  lua_register(L, 'getTableEntry', get_table_entry);

  lua_register(L, 'createSection', lua_create_section);
  lua_register(L, 'mapViewOfSection', lua_map_view_of_section);
  lua_register(L, 'unMapViewOfSection', lua_un_map_view_of_section);

  lua_register(L, 'getSystemMetrics', lua_get_system_metrics);

  lua_register(L, 'getScreenHeight', lua_get_screen_height);
  lua_register(L, 'getScreenWidth', lua_get_screen_width);
  lua_register(L, 'getScreenDPI', lua_get_screen_dpi);

  lua_register(L, 'getWorkAreaHeight', lua_get_work_area_height);
  lua_register(L, 'getWorkAreaWidth', lua_get_work_area_width);

  lua_register(L, 'getScreenCanvas', lua_get_screen_canvas);
  lua_register(L, 'getHandleList', lua_get_handle_list);
  lua_register(L, 'closeRemoteHandle', lua_close_remote_handle);

  lua_register(L, 'injectDLL', inject_dll);
  lua_register(L, 'injectLibrary', inject_dll);

  lua_register(L, 'getGlobalVariable', lua_get_global_variable);
  lua_register(L, 'setGlobalVariable', lua_set_global_variable);

  lua_register(L, 'loadPlugin', load_plugin);

  lua_register(L, 'getCEVersion', get_ce_version);

  lua_register(L, 'utf8ToAnsi', lua_utf8_to_ansi);
  lua_register(L, 'UTF8ToAnsi', lua_utf8_to_ansi);
  lua_register(L, 'ansiToUtf8', lua_ansito_utf8);
  lua_register(L, 'ansiToUTF8', lua_ansito_utf8);

  lua_register(L, 'fullAccess', full_access);
  lua_register(L, 'setMemoryProtection', lua_set_memory_protection);

  lua_register(L, 'waitForSections', wait_for_sections);
  lua_register(L, 'waitForExports', wait_for_exports);
  lua_register(L, 'waitForDotNet', wait_for_dot_net);
  lua_register(L, 'waitForPDB', wait_for_pdb);
  lua_register(L, 'waitforExports', wait_for_exports);
  lua_register(L, 'waitforDotNet', wait_for_dot_net);
  lua_register(L, 'waitforPDB', wait_for_pdb);
  lua_register(L, 'searchPDBWhileLoading', search_pdb_while_loading);
  lua_register(L, 'reinitializeSymbolhandler', reinitialize_symbolhandler);
  lua_register(L, 'reinitializeDotNetSymbolhandler', reinitialize_dot_net_symbolhandler);
  lua_register(L, 'reinitializeSelfSymbolhandler', reinitialize_self_symbolhandler);
  lua_register(L, 'enumModules', enum_modules);

  initialize_lua_disassembler(L);
  initialize_lua_canvas(L);

  lua_register(L, 'releaseDebugFiles', lua_release_debug_files);
  lua_register(L, 'enumRegisteredSymbols', lua_enum_registered_symbols);

  lua_register(L, 'deleteAllRegisteredSymbols', lua_delete_all_userdefined_symbols);

  lua_register(L, 'isConnectedToCEServer', lua_is_connected_to_ce_server);
  lua_register(L, 'getCEServerPath', lua_get_ce_server_path);

  lua_register(L, 'invertColor', lua_invert_color);

  lua_register(L, 'convertToUTF8', lua_convert_to_utf8);

  lua_register(L, 'syncSymbolsNow', lua_sync_symbols_now);

  lua_register(L, 'setThreadSafetyCheck', lua_set_thread_safety_check);

  initialize_lua_network_interface(L);

  {$ifdef darwin}
  lua_register(L, 'createMachThread', lua_create_mach_thread);
{$endif}

end;

procedure initialize_lua;
var
  s: TStringList;
  k32: THandle;
  i: integer;
  l: PLUA_STATE;
begin
  {$ifdef darwin}
  if not assigned(luaL_newstate) then
  begin
    lua.initialize_lua;

    if not assigned(luaL_newstate) then
    begin
      outputdebugstring('Invalid lua config');
      exit;
    end;
  end;
{$endif}

  if thread_lua_vm <> nil then
    thread_lua_vm := nil;

  if _lua_vm <> nil then
    _lua_vm := nil;

  _lua_vm := lua_open();

  L := lua_vm;
  if L <> nil then
  begin

    lua_atpanic(L, lua_panic);
    init_limited_luastate(L);

    initialize_lua_memory_record;

    lua_register(L, 'mouse_event', lua_mouse_event);
    lua_register(L, 'isKeyPressed', is_key_pressed);
    lua_register(L, 'keyDown', keyDown);
    lua_register(L, 'keyUp', keyUp);
    lua_register(L, 'doKeyPress', doKeyPress);
    lua_register(L, 'getProcessIDFromProcessName', get_process_id_from_process_name);
    lua_register(L, 'openProcess', openProcess);
    lua_register(L, 'debugProcess', debugProcess);
    lua_register(L, 'debug_getBreakpointList', debug_get_breakpoint_list);
    lua_register(L, 'debug_isDebugging', debug_is_debugging);
    lua_register(L, 'debug_getCurrentDebuggerInterface', debug_get_current_debugger_interface);
    lua_register(L, 'debug_canBreak', debug_can_break);
    lua_register(L, 'debug_breakThread', debug_break_thread);
    lua_register(L, 'debug_isBroken', debug_is_broken);
    lua_register(L, 'debug_isStepping', debug_is_stepping);
    lua_register(L, 'debug_setBreakpoint', debug_set_breakpoint);
    lua_register(L, 'debug_setBreakpointForThread', debug_set_breakpoint_for_thread);
    lua_register(L, 'debug_removeBreakpoint', debug_remove_breakpoint);
    lua_register(L, 'debug_continueFromBreakpoint', debug_continue_from_breakpoint);

    lua_register(L, 'debug_addThreadToNoBreakList', debug_add_thread_to_no_break_list);
    lua_register(L, 'debug_removeThreadFromNoBreakList', debug_remove_thread_from_no_break_list);

    lua_register(L, 'debug_getContext', get_debug_context);
    lua_register(L, 'debug_setContext', setDebugContext);
    lua_register(L, 'debug_updateGUI', debug_update_gui);

    lua_register(L, 'getDebugContext', get_debug_context);
    lua_register(L, 'setDebugContext', setDebugContext);

    lua_register(L, 'closeCE', close_ce);
    lua_register(L, 'hideAllCEWindows', hide_all_ce_windows);
    lua_register(L, 'unhideMainCEwindow', unhide_main_c_ewindow);

    initialize_lua_groupbox;

    lua_register(L, 'createLabel', createLabel);
    lua_register(L, 'createSplitter', createSplitter);
    lua_register(L, 'createPaintBox', create_paint_box);

    lua_register(L, 'messageDialog', messageDialog);
    lua_register(L, 'speedhack_setSpeed', speedhack_set_speed);
    lua_register(L, 'speedhack_getSpeed', speedhack_get_speed);

    lua_register(L, 'getAutoAttachList', get_auto_attach_list);

    lua_register(L, 'generateAPIHookScript', generate_api_hook_script_lua);
    lua_register(L, 'createProcess', createProcess);
    lua_register(L, 'AOBScan', aob_scan);
    lua_register(L, 'AOBScanUnique', aob_scan_unique);
    lua_register(L, 'AOBScanModuleUnique', aob_scan_module_unique);

    lua_register(L, 'getOpenedProcessID', get_opened_process_id);
    lua_register(L, 'getOpenedProcessHandle', get_opened_process_handle);

    lua_register(L, 'getModuleSize', get_module_size);

    lua_register(L, 'getNameFromAddress', get_name_from_address);
    lua_register(L, 'inModule', in_module);
    lua_register(L, 'inSystemModule', in_system_module);
    lua_register(L, 'getCommonModuleList', get_common_module_list);

    initialize_lua_image;

    initialize_lua_raster_image;

    initialize_lua_generic_hotkey;

    initialize_lua_object;
    initialize_lua_component;

    initialize_lua_control;

    initialize_lua_win_control;

    initialize_lua_strings;
    initialize_lua_stringlist;

    initialize_lua_form;
    initialize_lua_panel;

    initialize_lua_edit;

    initialize_lua_memo;

    initialize_lua_button;

    lua_register(L, 'createToggleBox', create_toggle_box);

    initialize_lua_checkbox;
    initialize_lua_radio_group;
    initialize_lua_listbox;
    initialize_lua_check_listbox;
    initialize_lua_combobox;
    initialize_lua_progress_bar;
    initialize_lua_trackbar;

    initialize_lua_listcolumn;
    initialize_lua_collection;

    initialize_lua_list_columns;

    initialize_lua_list_item;

    initialize_lua_list_items;

    initialize_lua_listview;
    initialize_lua_treeview;
    initialize_lua_timer;

    lua_register(L, 'openDialog_execute', openDialog_execute);
    lua_register(L, 'createOpenDialog', create_open_dialog);
    lua_register(L, 'createSaveDialog', create_save_dialog);
    lua_register(L, 'createSelectDirectoryDialog', create_select_directory_dialog);

    lua_register(L, 'createMemoryStream', create_memory_stream);
    lua_register(L, 'createFileStream', create_file_stream);
    lua_register(L, 'createStringStream', create_string_stream);

    Lua_register(L, 'getSettingsForm', get_settings_form);
    Lua_register(L, 'getMemoryViewForm', get_memory_view_form);
    Lua_register(L, 'getMainForm', get_main_form);
    Lua_register(L, 'getAddressList', get_address_list);
    Lua_register(L, 'getFreezeTimer', get_freeze_timer);
    Lua_register(L, 'getUpdateTimer', get_update_timer);

    lua_register(L, 'setGlobalKeyPollInterval', set_global_key_poll_interval);
    lua_register(L, 'setGlobalDelayBetweenHotkeyActivation',
      set_global_delay_between_hotkey_activation);

    initialize_lua_memory_view;
    initialize_lua_table_file;

    initialize_lua_xm_player;

    Lua_register(L, 'writeRegionToFile', write_region_to_file);
    Lua_register(L, 'readRegionFromFile', read_region_from_file);

    Lua_register(L, 'registerSymbol', register_symbol);
    Lua_register(L, 'unregisterSymbol', unregister_symbol);
    Lua_register(L, 'getSymbolInfo', get_symbol_info);

    Lua_register(L, 'resetLuaState', reset_lua_state);
    Lua_register(L, 'reloadSettingsFromRegistry', reload_settings_from_registry);

    initialize_lua_debloat_component;

    initialize_memory_record_hotkey;

    initialize_lua_addresslist;

    Lua_register(L, 'createMemScan', create_mem_scan);
    Lua_register(L, 'getCurrentMemscan', get_current_memscan);

    initialize_memscan;
    initialize_foundlist;

    Lua_register(L, 'supportDebloatEngine', support_debloat_engine);
    Lua_register(L, 'fuckDebloatEngine', fuck_debloat_engine);

    lua_register(L, 'inheritsFromObject', inherits_from_object);
    lua_register(L, 'inheritsFromComponent', inherits_from_component);
    lua_register(L, 'inheritsFromControl', inheritsFromControl);
    lua_register(L, 'inheritsFromWinControl', inherits_from_win_control);

    Lua_register(L, 'beep', beep);

    lua_register(L, 'dbk_initialize', dbk_initialize);
    lua_register(L, 'dbk_useKernelmodeOpenProcess', dbk_use_kernelmode_open_process);
    lua_register(L, 'dbk_useKernelmodeProcessMemoryAccess',
      dbk_use_kernelmode_process_memory_access);
    lua_register(L, 'dbk_useKernelmodeQueryMemoryRegions',
      dbk_use_kernelmode_query_memory_regions);
    lua_register(L, 'dbk_usePhysicalMemoryAccess', dbk_use_physical_memory_access);
    lua_register(L, 'dbk_setSaferPhysicalMemoryScanning', dbk_set_safer_physical_memory_scanning);

    lua_register(L, 'dbk_readPhysicalMemory', lua_dbk_readphysicalmemory);
    lua_register(L, 'dbk_writePhysicalMemory', lua_dbk_writephysicalmemory);

    lua_register(L, 'dbk_getPEProcess', dbk_get_pe_process);
    lua_register(L, 'dbk_getPEThread', dbk_get_pe_thread);
    lua_register(L, 'dbk_executeKernelMemory', dbk_execute_kernel_memory);
    lua_register(L, 'dbk_readMSR', dbk_read_msr);
    lua_register(L, 'dbk_writeMSR', dbk_write_msr);

    lua_register(L, 'dbk_getCR0', dbk_get_cr0);
    lua_register(L, 'dbk_getCR3', dbk_get_cr3);
    lua_register(L, 'dbk_getCR4', dbk_get_cr4);
    lua_register(L, 'dbk_test', lua_dbk_test);
    lua_register(L, 'deengvm_getCR0', deengvm_get_cr0);
    lua_register(L, 'deengvm_getCR3', deengvm_get_cr3);
    lua_register(L, 'deengvm_getCR4', deengvm_get_cr4);
    lua_register(L, 'deengvm_readMSR', lua_deengvm_read_msr);
    lua_register(L, 'deengvm_writeMSR', lua_deengvm_write_msr);
    lua_register(L, 'deengvm_jtagbp', lua_deengvm_jtagbp);
    lua_register(L, 'deengvm_readPhysicalMemory', lua_deengvm_readphysicalmemory);
    lua_register(L, 'deengvm_writePhysicalMemory', lua_deengvm_writephysicalmemory);
    lua_register(L, 'deengvm_psod', lua_deengvm_psod);
    lua_register(L, 'deengvm_getNMIcount', lua_deengvm_get_nm_icount);
    lua_register(L, 'deengvm_get_statistics', lua_deengvm_get_statistics);
    lua_register(L, 'deengvm_debug_setSpinlockTimeout', lua_deengvm_debug_set_spinlock_timeout);
    lua_register(L, 'deengvm_watch_writes', lua_deengvm_watch_writes);
    lua_register(L, 'deengvm_watch_reads', lua_deengvm_watch_reads);
    lua_register(L, 'deengvm_watch_executes', lua_deengvm_watch_executes);
    lua_register(L, 'deengvm_watch_retrievelog', lua_deengvm_watch_retrievelog);
    lua_register(L, 'deengvm_watch_disable', lua_deengvm_watch_disable);
    lua_register(L, 'deengvm_watch_getstatus', lua_dmvm_watch_getstatus);

    lua_register(L, 'deengvm_cloak_activate', lua_deengvm_cloak_activate);
    lua_register(L, 'deengvm_cloak_deactivate', lua_deengvm_cloak_deactivate);
    lua_register(L, 'deengvm_cloak_readOriginal', lua_deengvm_cloak_read_original);
    lua_register(L, 'deengvm_cloak_writeOriginal', lua_deengvm_cloak_write_original);
    lua_register(L, 'deengvm_changeregonbp', lua_deengvm_changeregonbp);
    lua_register(L, 'deengvm_removechangeregonbp', lua_deengvm_removechangeregonbp);

    lua_register(L, 'deengvm_traceonbp', lua_deengvm_traceonbp);
    lua_register(L, 'deengvm_traceonbp_getstatus', lua_deengvm_traceonbp_getstatus);
    lua_register(L, 'deengvm_traceonbp_stoptrace', lua_deengvm_traceonbp_stoptrace);
    lua_register(L, 'deengvm_traceonbp_remove', lua_deengvm_traceonbp_remove);
    lua_register(L, 'deengvm_traceonbp_retrievelog', lua_deengvm_traceonbp_retrievelog);

    lua_register(L, 'deengvm_bp_getBrokenThreadListSize',
      lua_deengvm_bp_get_broken_thread_list_size);
    lua_register(L, 'deengvm_bp_getBrokenThreadEventShort',
      lua_deengvm_bp_get_broken_thread_event_short);
    lua_register(L, 'deengvm_bp_getBrokenThreadEventFull',
      lua_deengvm_bp_get_broken_thread_event_full);
    lua_register(L, 'deengvm_bp_setBrokenThreadEventFull',
      lua_deengvm_bp_set_broken_thread_event_full);
    lua_register(L, 'deengvm_bp_resumeBrokenThread', lua_deengvm_bp_resume_broken_thread);
    lua_register(L, 'deengvm_bp_getProcessAndThreadIDFromEvent',
      lua_deengvm_bp_get_process_and_thread_id_from_event);

    lua_register(L, 'deengvm_ept_reset', lua_deengvm_ept_reset);
    lua_register(L, 'deengvm_log_cr3_start', lua_deengvm_log_cr3_start);
    lua_register(L, 'deengvm_log_cr3_stop', lua_deengvm_log_cr3_stop);
    lua_register(L, 'deengvm_registerPlugin', lua_deengvm_register_plugin);
    lua_register(L, 'deengvm_raisePMI', lua_deengvm_raise_pmi);
    lua_register(L, 'deengvm_ultimap2_hideRangeUsage', lua_deengvm_ultimap2_hide_range_usage);
    lua_register(L, 'deengvm_ultimap_getDebugInfo', lua_deengvm_ultimap_get_debug_info);

    lua_register(L, 'deengvm_setTSCAdjust', lua_deengvm_set_tsc_adjust);
    lua_register(L, 'deengvm_speedhack_setSpeed', lua_deengvm_speedhack_set_speed);

    lua_register(L, 'deengvm_enableTSCHook', lua_deengvm_enable_tsc_hook);
    lua_register(L, 'deengvm_disableTSCHook', lua_deengvm_disable_tsc_hook);

    lua_register(L, 'deengvm_findCR3', lua_deengvm_find_cr3);
    lua_register(L, 'deengvm_hidephysicalmemory', lua_deengvm_hidephysicalmemory);
    lua_register(L, 'deengvm_hidephysicalmemoryall', lua_deengvm_hidephysicalmemoryall);

    lua_register(L, 'getPageInfoCR3', lua_get_page_info_cr3);
    lua_register(L, 'getNextReadablePageCR3', lua_get_next_readable_page_cr3);

    lua_register(L, 'dbk_getPhysicalAddress', dbk_get_physical_address);
    lua_register(L, 'dbk_writesIgnoreWriteProtection', dbk_writes_ignore_write_protection);

    lua_register(L, 'getPhysicalAddressCR3', lua_get_physical_address_cr3);
    lua_register(L, 'readProcessMemoryCR3', lua_read_process_memory_cr3);
    lua_register(L, 'writeProcessMemoryCR3', lua_write_process_memory_cr3);

    lua_register(L, 'allocateSharedMemoryLocal', allocate_shared_memory_local);
    lua_register(L, 'deallocateSharedMemoryLocal', deallocate_shared_memory_local);

    lua_register(L, 'allocateSharedMemory', allocate_shared_memory);
    lua_register(L, 'deallocateSharedMemory', deallocate_shared_memory);
    lua_register(L, 'getDebloatEngineDir', get_debloat_engine_dir);
    lua_register(L, 'getDebloatEngineProcessID', lua_get_debloat_engine_process_id);

    lua_register(L, 'disassemble', disassemble_lua);
    lua_register(L, 'splitDisassembledString', split_disassembled_string);
    lua_register(L, 'getInstructionSize', get_instruction_size);
    lua_Register(L, 'getPreviousOpcode', get_previous_opcode);
    lua_Register(L, 'disassembleBytes', disassembleBytes);

    initialize_graphic_control;

    lua_register(L, 'disassemblerview_getSelectedAddress', disassemblerview_get_selected_address);
    lua_register(L, 'disassemblerview_setSelectedAddress', disassemblerview_set_selected_address);
    lua_register(L, 'disassemblerview_onSelectionChange', disassemblerview_on_selection_change);

    lua_register(L, 'hexadecimalview_getTopAddress', hexadecimalview_get_top_address);
    lua_register(L, 'hexadecimalview_setTopAddress', hexadecimalview_set_top_address);
    lua_register(L, 'hexadecimalview_onAddressChange', hexadecimalview_on_address_change);
    lua_register(L, 'hexadecimalview_onByteSelect', hexadecimalview_on_byte_select);

    lua_register(L, 'getForegroundProcess', get_foreground_process);

    lua_register(L, 'getFormCount', getFormCount);
    lua_register(L, 'getForm', getForm);
    lua_register(L, 'registerFormAddNotification', register_form_add_notification);
    Lua_Register(L, 'unregisterFormAddNotification', unregister_form_add_notification);

    lua_register(L, 'onAutoGuess', on_auto_guess);
    lua_register(L, 'onAPIPointerChange', on_api_pointer_change);

    lua_register(L, 'setAPIPointer', set_api_pointer);

    lua_register(L, 'deengvm_initialize', deengvm_initialize);
    lua_register(L, 'deengvm_setKeys', deengvm_set_keys);
    lua_register(L, 'deengvm_getMemory', lua_deengvm_get_memory);
    lua_register(L, 'deengvm_addMemory', deengvm_add_memory);

    lua_register(L, 'shellExecute', lua_shell_execute);
    lua_register(L, 'runCommand', lua_run_command);

    lua_register(L, 'getTickCount', get_tick_count_lua);
    lua_register(L, 'rdtsc', lua_rdtsc);

    lua_register(L, 'processMessages', ProcessMessages);

    lua_register(L, 'integerToUserData', integer_to_user_data);
    lua_register(L, 'userDataToInteger', user_data_to_integer);

    lua_register(L, 'writeToClipboard', writeToClipboard);
    lua_register(L, 'readFromClipboard', readFromClipboard);

    lua_register(L, 'createBitmap', createBitmap);
    lua_register(L, 'createPNG', create_png);
    lua_register(L, 'createJpeg', create_jpeg);
    lua_register(L, 'createIcon', createIcon);
    lua_register(L, 'errorOnLookupFailure', error_on_lookup_failure);
    lua_register(L, 'waitforsymbols', lua_waitforsymbols);

    lua_register(L, 'getWindowlist', get_window_list_lua);
    lua_register(L, 'getWindowList', get_window_list_lua);

    lua_register(L, 'getProcesslist', get_processlist_lua);
    lua_register(L, 'getProcessList', get_processlist_lua);
    lua_register(L, 'getThreadlist', get_threadlist_lua);
    lua_register(L, 'getThreadList', get_threadlist_lua);

    Lua_register(L, 'loadTable', lua_load_table);
    Lua_register(L, 'saveTable', lua_save_table);
    Lua_register(L, 'signTable', lua_sign_table);

    Lua_register(L, 'detachIfPossible', lua_detach_if_possible);
    Lua_register(L, 'getComment', getComment);
    Lua_register(L, 'setComment', setComment);
    Lua_register(L, 'getHeader', getHeader);
    Lua_register(L, 'setHeader', setHeader);

    lua_register(L, 'createClass', lua_create_class);
    lua_register(L, 'createComponentClass', lua_create_component_class);

    lua_register(L, 'openLuaServer', open_lua_server);

    lua_register(L, 'registerAutoAssemblerCommand', lua_register_auto_assembler_command);
    lua_register(L, 'unregisterAutoAssemblerCommand', lua_unregister_auto_assembler_command);

    lua_register(L, 'registerSymbolLookupCallback', lua_register_symbol_lookup_callback);
    lua_register(L, 'unregisterSymbolLookupCallback', lua_unregister_symbol_lookup_callback);
    lua_register(L, 'registerAddressLookupCallback', lua_register_address_lookup_callback);
    lua_register(L, 'unregisterAddressLookupCallback', lua_unregister_address_lookup_callback);

    lua_register(L, 'registerGlobalDisassembleOverride', lua_register_global_disassemble_override);
    lua_register(L, 'unregisterGlobalDisassembleOverride',
      lua_unregister_global_disassemble_override);

    lua_register(L, 'registerGlobalStructureListUpdateNotification',
      lua_register_global_structure_list_update_notification);
    lua_register(L, 'unregisterGlobalStructureListUpdateNotification',
      lua_unregister_global_structure_list_update_notification);

    lua_register(L, 'registerStructureDissectOverride', lua_register_structure_dissect_override);
    lua_register(L, 'unregisterStructureDissectOverride',
      lua_unregister_structure_dissect_override);

    lua_register(L, 'registerStructureNameLookup', lua_register_structure_name_lookup);
    lua_register(L, 'unregisterStructureNameLookup', lua_unregister_structure_name_lookup);

    lua_register(L, 'registerAssembler', lua_register_assembler);
    lua_register(L, 'unregisterAssembler', lua_unregister_assembler);

    lua_register(L, 'registerAutoAssemblerPrologue', lua_register_auto_assembler_prologue);
    lua_register(L, 'unregisterAutoAssemblerPrologue', lua_unregister_auto_assembler_prologue);

    lua_register(L, 'registerStructureAndElementListCallback',
      lua_register_structure_and_element_list_callback);
    lua_register(L, 'unregisterStructureAndElementListCallback',
      lua_unregister_structure_and_element_list_callback);

    lua_register(L, 'registerSpeedhackCallbacks', lua_register_speedhack_callbacks);
    lua_register(L, 'unregisterSpeedhackCallbacks', lua_unregister_speedhack_callbacks);

    lua_register(L, 'shortCutToText', lua_short_cut_to_text);
    lua_register(L, 'textToShortCut', lua_text_to_short_cut);

    lua_register(L, 'checkSynchronize', lua_check_synchronize);

    lua_register(L, 'playSound', lua_play_sound);

    lua_register(L, 'outputDebugString', lua_output_debug_string);
    lua_register(L, 'broadcastEnvironmentUpdate', broadcast_environment_update);
    lua_register(L, 'getUserRegistryEnvironmentVariable', get_user_registry_environment_variable);
    lua_register(L, 'setUserRegistryEnvironmentVariable', set_user_registry_environment_variable);

    lua_register(L, 'createRef', createRef);
    lua_register(L, 'getRef', getRef);
    lua_register(L, 'destroyRef', destroy_ref);

    lua_register(L, 'activateProtection', activate_protection);
    lua_register(L, 'getLuaEngine', get_lua_engine);
    lua_register(L, 'createLuaEngine', create_lua_engine);
    lua_register(L, 'getApplication', getApplication);

    lua_Register(L, 'stringToMD5String', lua_string_to_md5_string);
    lua_register(L, 'convertKeyComboToString', lua_convert_key_combo_to_string);
    lua_register(L, 'restoreSeDebugPrivilege', restore_se_debug_privilege);

    lua_register(L, 'translate', lua_translate);
    lua_register(L, 'translateID', lua_translateid);
    lua_register(L, 'loadPOFile', lua_load_po_file);
    lua_register(L, 'getTranslationFolder', lua_get_translation_folder);

    lua_register(L, 'registerBinUtil', lua_register_bin_util);
    lua_register(L, 'setPointerSize', set_pointer_size);
    lua_register(L, 'getPointerSize', getPointerSize);

    lua_register(L, 'executeCode', execute_code);
    lua_register(L, 'executeCodeEx', execute_code_ex);
    lua_register(L, 'executeMethod', executeMethod);

    lua_register(L, 'createExecuteMethodStub', create_execute_method_stub);
    lua_register(L, 'createExecuteCodeExStub', create_execute_code_ex_stub);

    lua_register(L, 'executeCodeLocal', execute_code_local);
    lua_register(L, 'executeCodeLocalEx', execute_code_local_ex);

    lua_register(L, 'md5file', md5file);
    lua_register(L, 'md5memory', md5memory);

    lua_register(L, 'allocateKernelMemory', allocate_kernel_memory);
    lua_register(L, 'freeKernelMemory', free_kernel_memory);

    lua_register(L, 'mapMemory', lua_map_memory);
    lua_register(L, 'unmapMemory', lua_unmap_memory);

    lua_register(L, 'lockMemory', lua_lock_memory);
    lua_register(L, 'unlockMemory', lua_unlock_memory);

    lua_register(L, 'sendMessage', lua_send_message);
    lua_register(L, 'sendMessageTimeout', lua_send_message_timeout);

    lua_register(L, 'findWindow', lua_find_window);
    lua_register(L, 'getWindow', lua_get_window);
    lua_register(L, 'getWindowProcessID', lua_get_window_process_id);
    lua_register(L, 'getWindowCaption', lua_get_window_caption);
    lua_register(L, 'getWindowClassName', lua_get_window_class_name);
    lua_register(L, 'getForegroundWindow', lua_get_foreground_window);

    lua_register(L, 'getXBox360ControllerKeyPress', get_x_box360_controller_key_press);
    lua_register(L, 'getXBox360ControllerState', get_x_box360_controller_state);
    lua_register(L, 'setXBox360ControllerVibration', set_x_box360_controller_vibration);

    lua_register(L, 'registerAutoAssemblerTemplate', lua_register_auto_assembler_template);
    lua_register(L, 'unregisterAutoAssemblerTemplate', lua_unregister_auto_assembler_template);
    lua_register(L, 'getUniqueAOB', lua_get_unique_aob);
    lua_register(L, 'addSnapshotAsComment', lua_add_snapshot_as_comment);
    lua_register(L, 'getNextAllocNumber', lua_get_next_alloc_number);

    lua_register(L, 'generateCodeInjectionScript', lua_generate_code_injection_script);
    lua_register(L, 'generateAOBInjectionScript', lua_generate_aob_injection_script);
    lua_register(L, 'generateFullInjectionScript', lua_generate_full_injection_script);

    lua_register(L, 'loadFontFromStream', lua_load_font_from_stream);
    lua_register(L, 'unloadLoadedFont', lua_unload_loaded_font);

    lua_register(L, 'speak', lua_speak);
    lua_register(L, 'speakEnglish', lua_speak_english);

    lua_register(L, 'getFileVersion', lua_get_file_version);
    lua_register(L, 'getDebloatEngineFileVersion', lua_get_debloat_engine_file_version);

    lua_register(L, 'hookWndProc', lua_hook_wnd_proc);
    lua_register(L, 'unhookWndProc', lua_unhook_wnd_proc);

    lua_register(L, 'registerEXETrainerFeature', lua_register_exe_trainer_feature);
    lua_register(L, 'unregisterEXETrainerFeature', lua_unregister_exe_trainer_feature);

    lua_register(L, 'encodeFunction', lua_encode_function);
    lua_register(L, 'decodeFunction', lua_decode_function);

    lua_register(L, 'encodeFunctionEx', lua_encode_function_ex);

    lua_register(L, 'getFileList', lua_get_file_list);
    lua_register(L, 'getDirectoryList', lua_get_directory_list);

    lua_register(L, 'connectToCEServer', lua_connect_to_ce_server);

    lua_register(L, 'copyMemory', lua_copy_memory);
    lua_register(L, 'enableDRM', lua_enable_drm);

    lua_register(L, 'openFileAsProcess', lua_open_file_as_process);
    lua_register(L, 'getOpenedFileSize', lua_get_opened_file_size);
    lua_register(L, 'saveOpenedFile', lua_save_opened_file);

    lua_register(L, 'getPEB', lua_get_peb);

    lua_register(L, 'createAPC', lua_create_apc);
    lua_register(L, 'setAssemblerMode', lua_set_assembler_mode);
    lua_register(L, 'allocateMemory', lua_allocate_memory);

    lua_register(L, 'try', lua_try);

    lua_register(L, 'showSelectionList', lua_show_selection_list);
    lua_register(L, 'cpuid', lua_cpuid);
    lua_register(L, 'gc_setPassive', lua_gc_set_passive);
    lua_register(L, 'gc_setActivate', lua_gc_set_passive);
    lua_register(L, 'gc_setActive', lua_gc_set_passive);

    lua_register(L, 'getHotkeyHandlerThread', lua_get_hotkey_handler_thread);
    lua_register(L, 'enumMemoryRegions', lua_enum_memory_regions);
    lua_register(L, 'enumMemoryRegionsCR3', lua_enum_memory_regions_cr3);
    lua_register(L, 'setForceCR3VirtualQueryEx', lua_set_force_cr3_virtual_query_ex);

    lua_register(L, 'enableWindowsSymbols', lua_enable_windows_symbols);
    lua_register(L, 'enableKernelSymbols', lua_enable_kernel_symbols);

    lua_register(L, 'compareMemory', lua_compare_memory);

    lua_register(L, 'enumExports', lua_enum_exports);
    lua_register(L, 'duplicateHandle', lua_duplicate_handle);

    lua_register(L, 'getOperatingSystem', lua_get_operating_system);
    lua_register(L, 'createColorDialog', lua_create_color_dialog);
    lua_register(L, 'createColorBox', lua_create_color_box);
    lua_register(L, 'createAutoAssemblerForm', lua_create_auto_assembler_form);
    lua_register(L, 'getRTTIClassName', lua_get_rtti_class_name);

    lua_register(L, 'getAutoRunPath', lua_get_auto_run_path);
    lua_register(L, 'getAutorunPath', lua_get_auto_run_path);
    lua_register(L, 'extractFileName', lua_extract_file_name);
    lua_register(L, 'extractFileExt', lua_extractFileExt);
    lua_register(L, 'extractFileNameWithoutExt', lua_extractFileNameWithoutExt);
    lua_register(L, 'extractFilePath', lua_extract_file_path);

    lua_register(L, 'registerLuaFunctionHighlight', lua_register_lua_function_highlight);
    lua_register(L, 'unregisterLuaFunctionHighlight', lua_unregister_lua_function_highlight);

    lua_register(L, 'setProgressState', lua_set_progress_state);
    lua_register(L, 'setProgressValue', lua_set_progress_value);

    lua_register(L, 'compile', lua_compile);
    lua_register(L, 'compileFiles', lua_compilefiles);
    lua_register(L, 'compileTCCLib', lua_compiletcclib);

    lua_register(L, 'addCIncludePath', lua_add_c_include_path);
    lua_register(L, 'removeCIncludePath', lua_remove_c_include_path);

    lua_register(L, 'dotNetExecuteClassMethod', lua_dot_net_execute_class_method);
    lua_register(L, 'compileCS', lua_compilecs);
    lua_register(L, 'compileCSharp', lua_compilecs);
    lua_register(L, 'compilecsharp', lua_compilecs);

    lua_register(L, 'signExtend', lua_sign_extend);

    lua_register(L, 'darkMode', lua_dark_mode);
    lua_register(L, 'getCEName', lua_get_ce_name);
    lua_register(L, 'getTempFolder', lua_get_temp_folder);
    lua_register(L, 'fileExists', lua_file_exists);
    lua_register(L, 'deleteFile', lua_delete_file);

    lua_register(L, 'growMemoryRegion', lua_grow_memory_region);

    lua_register(L, 'loadCEServerExtension', lua_load_ce_server_extension);

    lua_register(L, 'gdb_connected', lua_gdb_connected);
    lua_register(L, 'gdb_stopped', lua_gdb_stopped);
    lua_register(L, 'gdb_break', lua_gdb_break);
    lua_register(L, 'gdb_resumefrombreak', lua_gdb_resumefrombreak);
    lua_register(L, 'gdb_command', lua_gdb_command);
    lua_register(L, 'gdb_getcurrentstopreaon', lua_gdb_getcurrentstopreason);

    lua_register(L, 'gdb_setCurrentInstructionPointer', lua_gdb_set_current_instructionpointer);
    lua_register(L, 'gdb_getCurrentInstructionPointer', lua_gdb_get_current_instructionpointer);

    initialize_lua_remote_thread;

    initialize_lua_custom_control;
    initialize_lua_picture;
    initialize_lua_pen;
    initialize_lua_brush;
    initialize_lua_font;

    initialize_lua_menu;

    initialize_lua_debug;
    initialize_lua_thread;
    initialize_lua_graphic;
    initialize_lua_old_d3d_hook;
    initialize_lua_d3d_hook;
    initialize_lua_structure;
    initialize_lua_region;
    initialize_lua_disassembler(L);
    initialize_lua_dissect_code;
    initialize_lua_byte_table;
    initialize_lua_binary;
    initialize_lua_pipe_client;
    {$IFDEF windows}

    initialize_lua_pipe_server;
{$ENDIF}
    initialize_lua_symbol_list_handler;
    initialize_lua_find_dialog;
    initialize_lua_settings;
    initialize_lua_page_control;

    initialize_lua_calendar;
    initialize_lua_rip_relative_scanner;

    initialize_lua_structure_frm;
    initialize_lua_internet;
    initialize_lua_custom_type;
    initialize_lua_sql;
    {$IFDEF windows}
    initialize_lua_module_loader;
{$ENDIF}
    initialize_lua_pointer_value_list;
    initialize_lua_write_log;

    initialize_lua_diagram;
    initialize_lua_ultimap2;
    initialize_lua_code_filter;
    initialize_lua_syn_edit;
    initialize_lua_custom_image_list;
    initialize_lua_dot_net_pipe;
    initialize_lua_remote_executor;
    initialize_lua_ce_custom_button;
    initialize_lua_virtual_string_tree;

    s := TStringList.Create;
    try
      s.add('package.path = package.path .. ";?.lua";');
      {$ifdef darwin}
      s.add('package.path = package.path .. [[;'+get_c_edir+'?.lua]]');
      s.add('package.path = package.path .. [[;'+extractfiledir(extractfiledir(application.exename))+'/Lua/?.lua]]');
{$endif}

      {$ifdef cpu64}
      s.add('package.cpath = package.cpath .. [[;'+get_c_edir+'clibs64'+pathdelim+'?'+{$ifdef windows}'.dll'{$endif}{$ifdef darwin}'.dylib'{$endif}+']]');
      s.add('package.cpath = package.cpath .. [[;.'+pathdelim+'clibs64'+pathdelim+'?'+{$ifdef windows}'.dll'{$endif}{$ifdef darwin}'.dylib'{$endif}+']]');
{$else}
      s.add('package.cpath = package.cpath .. [[;' + get_c_edir + 'clibs32' + pathdelim + '?' +
        {$ifdef windows}
'.dll'
        {$endif}
        {$ifdef darwin}
'.dylib'
        {$endif}
        +']]');
      s.add('package.cpath = package.cpath .. [[;.' + pathdelim + 'clibs32' + pathdelim + '?' +
        {$ifdef windows}
'.dll'
        {$endif}
        {$ifdef darwin}
'.dylib'
        {$endif}
        +']]');
      {$endif}
      s.add('stringlist_getCount=strings_getCount');
      s.add('stringlist_getString=strings_getString');
      s.add('stringlist_add=strings_add');
      s.add('stringlist_remove=strings_remove');

      s.add('memrec_setDescription = memoryrecord_setDescription');
      s.add('memrec_getDescription = memoryrecord_getDescription');
      s.add('memrec_getAddress = memoryrecord_getAddress');
      s.add('memrec_setAddress = memoryrecord_setAddress');
      s.add('memrec_getType = memoryrecord_getType');
      s.add('memrec_setType = memoryrecord_setType');
      s.add('memrec_getValue = memoryrecord_getValue');
      s.add('memrec_setValue = memoryrecord_setValue');
      s.add('memrec_getScript = memoryrecord_getScript');
      s.add('memrec_isActive = memoryrecord_isActive');
      s.add('memrec_freeze = memoryrecord_freeze');
      s.add('memrec_unfreeze = memoryrecord_unfreeze');
      s.add('memrec_setColor = memoryrecord_setColor');
      s.add('memrec_appendToEntry = memoryrecord_appendToEntry');
      s.add('memrec_delete = memoryrecord_delete');
      s.add('getAddressFromName = getAddress');

      s.add('timer_onInterval = timer_onTimer');

      {$ifdef windows}
      k32:=loadlibrary('kernel32.dll');
      s.add('windows_OpenProcess=0x'+inttohex(ptruint(getProcAddress(k32, 'OpenProcess')),8));
      s.add('windows_ReadProcessMemory=0x'+inttohex(ptruint(getProcAddress(k32, 'ReadProcessMemory')),8));
      s.add('windows_WriteProcessMemory=0x'+inttohex(ptruint(getProcAddress(k32, 'WriteProcessMemory')),8));
      s.add('windows_VirtualQueryEx=0x'+inttohex(ptruint(getProcAddress(k32, 'VirtualQueryEx')),8));

      s.add('dbk_OpenProcess=0x'+inttohex(ptruint(@DBK32functions.OP),8));
      s.add('dbk_NtOpenProcess=0x'+inttohex(ptruint(@DBK32functions.NOP),8));
      s.add('dbk_ReadProcessMemory=0x'+inttohex(ptruint(@DBK32functions.RPM),8));
      s.add('dbk_WriteProcessMemory=0x'+inttohex(ptruint(@DBK32functions.WPM),8));
      s.add('dbk_VirtualQueryEx=0x'+inttohex(ptruint(@DBK32functions.VQE),8));
      s.add('dbk_ReadPhysicalMemory=0x'+inttohex(ptruint(@DBK32functions.ReadPhysicalMemory),8));
      s.add('dbk_WritePhysicalMemory=0x'+inttohex(ptruint(@DBK32functions.WritePhysicalMemory),8));
      s.add('VirtualQueryExPhysical=0x'+inttohex(ptruint(@VirtualQueryExPhysical),8));

      s.add('deengvm_ReadPhysicalMemory=0x'+inttohex(ptruint(@vmxfunctions.deengvm_read_physical_memory),8));
      s.add('deengvm_WritePhysicalMemory=0x'+inttohex(ptruint(@vmxfunctions.deengvm_write_physical_memory),8));

      s.add('deengvm_block_interrupts=0x'+inttohex(ptruint(@vmxfunctions.deengvm_block_interrupts),8));
      s.add('deengvm_raise_privilege=0x'+inttohex(ptruint(@vmxfunctions.deengvm_raise_privilege),8));
      s.add('deengvm_restore_interrupts=0x'+inttohex(ptruint(@vmxfunctions.deengvm_restore_interrupts),8));
      s.add('deengvm_changeselectors=0x'+inttohex(ptruint(@vmxfunctions.deengvm_changeselectors),8));

      s.add('clWindow=0x'+inttohex(clWindow,8));
      s.add('clWindowText=0x'+inttohex(clWindowtext,8));
{$endif}

      s.add('math.log10=function(v) return math.log(v,10) end');
      s.add('loadstring=load');
      s.add('unpack=table.unpack');
      s.add('package.loaders=package.searchers');

      s.add('math.pow=function(x,y) return x^y end');
      s.add('math.atan2=math.atan');
      s.add('math.ldexp=function(x,exp) return x * 2.0^exp end');
      s.add('math.mod=math.fmod');
      s.add('string.gfind=string.gmatch');

      s.add('BinUtils={}');
      s.add('math.randomseed(os.time())');

      lua_do_script(s.Text);

      s.Clear;
      s.add('function printf(...) print(string.format(...)) end');
      s.add('registerLuaFunctionHighlight("printf")');
      lua_do_script(s.Text);

      lua_getglobal(L, 'string');
      lua_pushstring(L, 'split');
      lua_pushcfunction(L, lua_string_split);
      lua_settable(L, -3);

      lua_pushstring(L, 'endsWith');
      lua_pushcfunction(L, lua_string_endswith);
      lua_settable(L, -3);

      lua_pushstring(L, 'startsWith');
      lua_pushcfunction(L, lua_string_startswith);
      lua_settable(L, -3);

      lua_pushstring(L, 'trim');
      lua_pushcfunction(L, lua_trim);
      lua_settable(L, -3);
      lua_pop(L, 1);

      lua_getglobal(L, 'math');
      i := lua_gettop(L);

      lua_pushstring(L, 'frexp');
      lua_pushcfunction(L, lua_frexp);
      lua_settable(L, i);

      lua_pushstring(L, 'cosh');
      lua_pushcfunction(L, lua_cosh);
      lua_settable(L, i);

      lua_pushstring(L, 'sinh');
      lua_pushcfunction(L, lua_sinh);
      lua_settable(L, i);

      lua_pushstring(L, 'tanh');
      lua_pushcfunction(L, lua_tanh);
      lua_settable(L, i);

      lua_settop(L, i - 1);

      {$ifdef darwin}
      autorunpath:=extractfiledir(extractfiledir(Application.ExeName))+'/Lua/Autorun/';
{$else}
      autorunpath := debloat_engine_dir + 'autorun' + pathdelim;
      {$endif}

    finally
      s.Free;
    end;
  end;

end;

var
  tm: TThreadManager;
  old_release_thread_vars: procedure;
{$ifdef DEBUGTHREADERRORS}
  old_end_thread_handler: TEndThreadHandler;
{$endif}

procedure release_lua_thread_vars;
var
  s: pstring;
begin
  if thread_lua_vm <> nil then
  begin
    if thread_lua_ref <> 0 then
      lua_unref(thread_lua_vm, thread_lua_ref);

    thread_lua_vm := nil;
  end;

  if assigned(old_release_thread_vars) then
    old_release_thread_vars();

end;

{$ifdef DEBUGTHREADERRORS}

procedure ThreadError(data: Exception);
begin
  MessageDlg('Error in thread '+GetThreadName+':'+data.Message, mtError,[mbok],0);
end;

Procedure end_thread_handler(ExitCode : DWord);
var m: tmethod;
begin
  if not TThread.CurrentThread.FreeOnTerminate then
  begin
    if TThread.CurrentThread.FatalException<>nil then
    begin
      m.code:=@threadError;
      m.data:=TThread.CurrentThread.FatalException;
      tthread.Synchronize(nil, TThreadMethod(m));
    end;
  end;

  if assigned(old_end_thread_handler) then
    old_end_thread_handler(Exitcode);
end;
{$endif}

initialization
  _lua_cs := TCriticalSection.Create;
  luarefcs := TCriticalSection.Create;

  GetThreadManager(tm);
  old_release_thread_vars := tm.ReleaseThreadVars;
  tm.ReleaseThreadVars := @release_lua_thread_vars;

  {$ifdef DEBUGTHREADERRORS}
  old_end_thread_handler:=tm.EndThread;
  tm.EndThread:=@end_thread_handler;
{$endif}

  SetThreadManager(tm);

  initialize_lua;

finalization
  if _lua_vm <> nil then
  begin
    lua_close(_lua_vm);
    _lua_vm := nil;
  end;

  if _lua_cs <> nil then
  begin
    _lua_cs.Free;
    _lua_cs := nil;
  end;

end.
