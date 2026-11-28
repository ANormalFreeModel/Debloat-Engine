program debloatengine;

{$mode objfpc}{$H+}

uses
  avlnodepoolfix,
  {$ifdef darwin}
  cthreads,

{$endif}
  First,
  {$IFDEF UNIX}{$IFDEF UseCThreads}
  cthreads,
  {$ENDIF}{$ENDIF}
  Interfaces,
  {$ifdef darwin}
  macport, macportdefines,coresymbolication, macexceptiondebuggerinterface,
  macCreateRemoteThread, macumm, machotkeys, macPipe,
{$endif}
  betterControls,
  Controls,
  SysUtils,
  Forms,
  LazUTF8,
  Dialogs,
  SynCompletion,
  MainUnit,
  CEDebugger,
  NewKernelHandler,
  CEFuncProc,
  ProcessHandlerUnit,
  symbolhandler,
  Assemblerunit,
  hypermode,
  byteinterpreter,
  addressparser,
  autoassembler,
  ProcessWindowUnit,
  MainUnit2,
  Filehandler,
  deengvmPhysicalMemoryHandler,
  frameHotkeyConfigUnit,
  formsettingsunit,
  HotkeyHandler,
  formhotkeyunit,
  AdvancedOptionsUnit,
  inputboxtopunit,
  plugin,
  pluginexports,
  tlgUnit,
  aboutunit,
  frmProcesswatcherExtraUnit,
  frmProcessWatcherUnit,
  ModuleSafetyUnit,
  frmExcludeHideUnit,
  HotKeys,
  TypePopup,
  CommentsUnit,
  FoundCodeUnit,
  foundlisthelper,
  unrandomizer,
  SaveFirstScan,
  savedscanhandler,
  memscan,
  formDifferentBitSizeUnit,
  formAddressChangeUnit,
  Changeoffsetunit,
  speedhack2,
  formPointerOrPointeeUnit,
  AccessCheck,
  formmemoryregionsunit,
  OpenSave,
  formProcessInfo,
  frmautoinjectunit,
  MenuItemExtra,
  MemoryBrowserFormUnit,
  disassemblerviewlinesunit,
  disassemblerviewunit,
  PasteTableentryFRM,
  frmBreakpointlistunit,
  DissectCodeThread,
  DissectCodeunit,
  Valuechange,
  FindWindowUnit,
  stacktrace2,
  frmstacktraceunit,
  frmBreakThreadUnit,
  FormDebugStringsUnit,
  frmDissectwindowUnit,
  frmCapturedTimersUnit,
  frmEnumerateDLLsUnit,
  frmThreadlistunit,
  frmMemoryAllocHandlerUnit,
  circularBuffer,
  PEInfoFunctions,
  PEInfounit,
  FileMapping,
  frmFindstaticsUnit,
  frmModifyRegistersUnit,
  frmHeapsUnit,
  savedisassemblyfrm,
  frmSaveMemoryRegionUnit,
  frmLoadMemoryunit,
  formAddToCodeList,
  frmFillMemoryUnit,
  frmCodecaveScannerUnit,
  frmSelectionlistunit,
  symbolconfigunit,
  frmFloatingPointPanelUnit,
  frmTracerUnit,
  DriverList,
  frmRegistersunit,
  formChangedAddresses,
  frmGDTunit,
  frmIDTunit,
  frmDisassemblyscanunit,
  frmReferencedStringsUnit,
  StructuresAddElementfrm,
  Structuresfrm,
  PointerscannerSettingsFrm,
  simpleaobscanner,
  PointerscanresultReader,
  pointervaluelist,
  rescanhelper,
  pointerscannerfrm,
  VirtualMemory,
  ValueFinder,
  frmRescanPointerUnit,
  SyncObjs2,
  ManualModuleLoader,
  SynHighlighterAA,
  APIhooktemplatesettingsfrm,
  frmAAEditPrefsUnit,
  disassembler,
  hexviewunit,
  guisafecriticalsection,
  debugeventhandler,
  formFoundcodeListExtraUnit,
  debuggertypedefinitions,
  addresslist,
  MemoryRecordUnit,
  ThreadlistExFRM,
  windows7taskbar,
  tablist,
  frmStructuresConfigUnit,
  VEHDebugSharedMem,
  DebuggerInterface,
  DebuggerInterfaceAPIWrapper,
  frmDebugEventsUnit,
  changelist,
  tableconverter,
  DBK32functions,
  debug,
  multicpuexecution,
  vmxfunctions,
  frmPagingUnit,
  bigmemallochandler,
  CustomTypeHandler,
  LuaHandler,
  frmLuaEngineUnit,
  frmMemviewPreferencesUnit,
  frmBreakpointConditionUnit,
  frmTracerConfigUnit,
  frmStackViewUnit,
  luaJit,
  ScrollBoxEx,
  fileaccess,
  ceguicomponents,
  formdesignerunit,
  LuaCaller,
  LuaSyntax,
  cesupport,
  trainergenerator,
  genericHotkey,
  frmExeTrainerGeneratorUnit,
  luafile,
  xmplayer_server,
  xmplayer_defines,
  ExtraTrainerComponents,
  frmAdConfigUnit,
  IconStuff,
  cetranslator,
  frmStringMapUnit,
  MemFuncs,
  frmStringPointerScanUnit,
  frmStructPointerRescanUnit,
  sharedMemory,
  disassemblerComments,
  frmFilePatcherUnit,
  LuaCanvas,
  LuaPen,
  LuaFont,
  LuaBrush,
  LuaPicture,
  LuaMenu,
  LuaDebug,
  frmUltimapUnit,
  DBK64SecondaryLoader,
  frmHotkeyExUnit,
  SymbolListHandler,
  networkInterface,
  networkInterfaceApi,
  networkConfig,
  LuaThread,
  LuaGraphic,
  LuaProgressBar,
  d3dhookUnit,
  LuaOldD3DHook,
  LuaWinControl,
  frmSetCrosshairUnit,
  StructuresFrm2,
  scrollTreeView,
  frmStructures2ElementInfoUnit,
  frmStructureLinkerUnit,
  LuaMemoryRecord,
  LuaStructure,
  LuaForm,
  regionex,
  LuaRegion,
  frmgroupscanalgoritmgeneratorunit,
  vartypestrings,
  LuaXMPlayer,
  groupscancommandparser,
  LuaMemscan,
  LuaFoundlist,
  LuaRadioGroup,
  RemoteMemoryManager,
  LuaRasterImage,
  multilineinputqueryunit,
  LuaDebloatComponent,
  LuaAddresslist,
  frmDriverLoadedUnit,
  memdisplay,
  frmSortPointerlistUnit,
  LuaClassArray,
  LuaObject,
  LuaComponent,
  LuaControl,
  LuaStrings,
  LuaStringlist,
  LuaCustomControl,
  LuaGraphicControl,
  LuaPanel,
  LuaImage,
  LuaButton,
  LuaCheckbox,
  LuaClass,
  LuaGroupbox,
  LuaListbox,
  LuaCombobox,
  LuaTrackbar,
  LuaCollectionItem,
  LuaListcolumn,
  LuaEdit,
  LuaMemo,
  LuaCollection,
  LuaListColumns,
  LuaListItem,
  LuaListItems,
  LuaListview,
  LuaTimer,
  LuaGenericHotkey,
  LuaFileDialog,
  LuaStream,
  LuaTableFile,
  LuaMemoryRecordHotkey,
  LuaMemoryView,
  LuaD3DHook,
  CustomBase85,
  frmMemoryViewExUnit,
  LuaDisassembler,
  LuaDissectCode,
  LuaByteTable,
  LuaBinary,
  frmD3DHookSnapshotConfigUnit,
  frmsnapshothandlerUnit,
  frmSaveSnapshotsUnit,
  frmD3DTrainerGeneratorOptionsUnit,
  lua_server,
  frmAssemblyScanUnit,
  frmManualStacktraceConfigUnit,
  cvconst,
  NetworkDebuggerInterface,
  DisassemblerArm,
  LastDisassembleData,
  elfsymbols,
  assemblerArm,
  frmPointerscanConnectDialogUnit,
  PageMap,
  CELazySocket,
  PointerscanNetworkCommands,
  frmpointerrescanconnectdialogunit,
  frmMergePointerscanResultSettingsUnit,
  AddresslistEditor,
  FrmMemoryRecordDropdownSettingsUnit,
  frmMemrecComboboxUnit,
  tracerIgnore,
  DotNetPipe,
  DotNetTypes,
  LuaPipeServer,
  LuaPipe,
  LuaPipeClient,
  CEListviewItemEditor,
  LuaTreeview,
  LuaTreeNodes,
  LuaTreeNode,
  LuaCalendar,
  LuaSymbolListHandler,
  LuaFindDialog,
  LuaCommonDialog,
  LuaSettings,
  frmReferencedFunctionsUnit,
  LuaPageControl,
  DebugHelper,
  frmNetworkDataCompressionUnit,
  lazcontrols,
  LuaApplication,
  ProcessList,
  pointeraddresslist,
  frmResumePointerscanUnit,
  frmSetupPSNNodeUnit,
  PointerscanWorker,
  PointerscanStructures,
  PointerscanController,
  zstreamext,
  PointerscanConnector,
  PointerscanNetworkStructures,
  AsyncTimer,
  PointerscanSettingsIPConnectionList,
  MemoryStreamReader,
  commonTypeDefs,
  Parsers,
  Globals,
  NullStream,
  RipRelativeScanner,
  LuaRIPRelativeScanner,
  VirtualQueryExCache,
  disassemblerthumb,
  AccessedMemory,
  LuaStructureFrm,
  MemoryQuery,
  pointerparser,
  GnuAssembler,
  binutils,
  deengvmLoadManual,
  mikmod,
  frmEditHistoryUnit,
  LuaInternet,
  xinput,
  frmUltimap2Unit,
  cpuidunit,
  libipt,
  DPIHelper,
  Graphics,
  fontSaveLoadRegistry,
  registry,
  frmWatchlistUnit,
  frmWatchListAddEntryUnit,
  frmBusyUnit,
  FindDialogFix,
  LuaCustomType,
  LuaSQL,
  bCrypt,
  feces,
  askToRunLuaScript,
  frmDEENGVMWatchConfigUnit,
  frmStructuresNewStructureUnit,
  frmDotNetObjectListUnit,
  vextypedef,
  frmFindDialogUnit,
  frmRearrangeStructureListUnit,
  autoassemblerexeptionhandler,
  frmstructurecompareunit,
  addressedit,
  frmChangedAddressesCommonalityScannerUnit,
  ceregistry,
  LuaRemoteThread,
  LuaManualModuleLoader,
  symbolhandlerstructs,
  frmOpenFileAsProcessDialogUnit,
  BetterDLLSearchPath,
  UnexpectedExceptionsHelper,
  frmExceptionRegionListUnit,
  frmExceptionIgnoreListUnit,
  frmcodefilterunit,
  CodeFilterCallOrAllDialog,
  frmBranchMapperUnit,
  frmSymbolEventTakingLongUnit,
  LuaCheckListBox,
  textrender,
  diagramtypes,
  diagramblock,
  diagram,
  LuaDiagram,
  LuaDiagramBlock,
  LuaDiagramLink,
  diagramlink,
  BreakpointTypeDef,
  frmFoundlistPreferencesUnit,
  LuaHeaderSections,
  frmDebuggerAttachTimeoutUnit,
  debloatecoins,
  frmMicrotransactionsUnit,
  frmSyntaxHighlighterEditor,
  LuaCustomImageList,
  dotnethost,
  rttihelper,
  cefreetype,
  LuaDotNetPipe,
  LuaRemoteExecutor,
  autoassemblercode,
  CSharpCompiler,
  newhintwindow,
  memrecDataStructures,
  LuaCECustomButton,
  DEENGVMDebuggerInterface,
  frmCR3SwitcherUnit,
  tcclib,
  sourcecodehandler,
  frmSourceDisplayUnit,
  disassemblerarm64,
  contexthandler,
  DisAssemblerARM32,
  frmAnchorEditor,
  disassemblerArm32Thumb,
  iptnative,
  iptlogdisplay,
  LuaVirtualStringTree,
  userbytedisassembler,
  LuaNetworkInterface,
  libcepack,
  symbolsync,
  gdbserverconnectdialog,
  GDBServerDebuggerInterface;

  {$R debloatengine.res}
  {$R appicon.res}
  {$IFDEF windows}
{$ifdef cpu32}
{$SetPEFlags $20}
{$endif}

{$ENDIF}

  {$R sounds.res}
  {$ifdef altname}
{$R Images_alt.res}
{$else}
  {$R Images.res}
  {$endif}

  procedure handle_parameters;
  var
    i: integer;
    mainformvisible: boolean;
    p: string;
    tabletoload: string;
    origin: string;
  begin
    tabletoload := '';
    origin := '';
    mainformvisible := True;

    try

      for i := 1 to Paramcount do
      begin
        p := ParamStr(i);

        if p <> '' then
        begin
          {$ifdef darwin}
        if p='hasrights' then continue;
{$endif}

          if p[1] = '-' then
          begin
            if uppercase(copy(p, 1, 8)) = '-ORIGIN:' then
              origin := AnsiDequotedStr(copy(p, 9, length(p) - 8), '"');

          end
          else
          if (pos('.CETRAINER', uppercase(p)) > 0) or (pos('.CT', uppercase(p)) > 0) then
          begin
            lua_do_script('package.path = package.path .. [[;' + ExtractFilePath(p) + '?.lua]];');

            mainformvisible := uppercase(ExtractFileExt(p)) <> '.CETRAINER';

            tabletoload := p;
          end;
        end;

      end;

      if tabletoload <> '' then
      begin
        if not fileexists(tabletoload) then
        begin
          if fileexists(WinCPToUTF8(tabletoload)) then
            tabletoload := WinCPToUTF8(tabletoload)
          else
          if fileexists(UTF8ToWinCP(tabletoload)) then
            tabletoload := UTF8ToWinCP(tabletoload);
        end;

        if origin = '' then
          origin := ExtractFilePath(tabletoload);

        if origin <> '' then
          lua_do_script('TrainerOrigin=[[' + origin + ']]');

        try
          try
            if mainformvisible then load_settings_from_registry;
            load_table(tabletoload, False);
            MainForm.Savedialog1.FileName := tabletoload;
          finally
            if ExtractFileName(tabletoload) = 'CET_TRAINER.CETRAINER' then
              DeleteFile(tabletoload);
          end;
        except
          on e: Exception do
          begin
            MessageDlg('Failure loading the trainer. Reason :' + e.message, mtError, [mbOK], 0);
            application.Terminate;
          end;
        end;
      end
      else
        load_settings_from_registry;
    except
    end;

    for i := 0 to mainform.LuaForms.Count - 1 do
      if tce_form(mainform.luaforms[i]).Visible then
      begin
        try
          tce_form(mainform.luaforms[i]).ShowInTaskBar := stAlways;
          tce_form(mainform.luaforms[i]).formstyle := fsStayOnTop;
          tce_form(mainform.luaforms[i]).formstyle := fsNormal;

          application.title := tce_form(mainform.luaforms[i]).Caption;
          application.icon := tce_form(mainform.luaforms[i]).Icon;
        except

        end;

        break;
      end;

    {$ifdef darwin}
  frmmacumm.visible:=true;
{$else}
    mainform.Visible := mainformvisible;
    {$endif}
  end;

type
  t_form_fucker = class
  private
    procedure add_form_event(Sender: TObject; Form: TCustomForm);
  end;

  procedure t_form_fucker.add_form_event(Sender: TObject; Form: TCustomForm);
  begin
    if (form <> nil) and (overridefont <> nil) then
    begin
      if (form is TsynCompletionForm) = False then
        form.Font := overridefont;
    end;
  end;

  procedure set_scaled_true;
  begin
    application.Scaled := True;
  end;

var
  i: integer;

  ff: t_form_fucker;
  r: TRegistry;

  path: string;
  noautorun: boolean;

begin
  Application.Title := 'Debloat Engine';
  {$ifdef darwin}
  macPortFixRegPath;
{$endif}
  outputdebugstring('start');

  Application.Initialize;

  {$ifdef windows}
  register_dark_mode_hint_handler;
{$endif}

  overridefont := nil;
  noautorun := False;

  get_c_edir;
  do_translation;

  is_trainer := False;
  for i := 1 to Paramcount do
  begin
    if pos('.CETRAINER', uppercase(ParamStr(i))) > 0 then
    begin
      is_trainer := True;

      if pos('CET_TRAINER.CETRAINER', uppercase(ParamStr(i))) > 0 then
        is_exe_trainer := True;

      break;
    end;
  end;

  if is_trainer then set_scaled_true;

  if not is_trainer then
  begin
    {$ifdef darwin}
    macPortFixRegPath;
{$endif}

    r := TRegistry.Create;

    r.RootKey := HKEY_CURRENT_USER;

    if r.OpenKey('\Software\' + strDebloatEngine, False) then
    begin
      if r.ValueExists('RunAsAdmin') then
      begin
        if r.readbool('RunAsAdmin') then
        begin
          ask_about_running_as_admin := False;
          requiresAdmin;
        end;
      end;

      if r.ValueExists('Override Default Font') then
      begin
        if r.ReadBool('Override Default Font') then
        begin
          if r.OpenKey('Font', False) then
          begin
            overridefont := TFont.Create;
            load_font_from_registry(overridefont, r);

            ff := t_form_fucker.Create;
            screen.AddHandlerFormAdded(@ff.add_form_event);

          end;
        end;
      end;
    end;
  end;

  for i := 1 to Paramcount do
  begin
    if Copy(uppercase(ParamStr(i)), 1, 9) = 'FONTSIZE=' then
    begin
      try
        if overridefont = nil then
          overridefont := TFont.Create;

        overridefont.size := StrToInt(copy(ParamStr(i), 10, length(ParamStr(i))));
        ff := t_form_fucker.Create;
        screen.AddHandlerFormAdded(@ff.add_form_event);

      except
      end;
    end;

    if uppercase(ParamStr(i)) = 'NOAUTORUN' then
      noautorun := True;
  end;

  symhandler_initialize;

  Application.ShowMainForm := False;
  Application.CreateForm(TMainForm, MainForm);
  Application.CreateForm(t_memory_browser, memory_browser);
  Application.CreateForm(tform_settings, form_settings);
  Application.CreateForm(t_advanced_options, advanced_options);
  Application.CreateForm(t_comments, Comments);
  Application.CreateForm(t_type_form, type_form);
  {$ifdef darwin}
  Application.CreateForm(TfrmMacUmm, frmMacUmm);
{$endif}

  initcetitle;
  {$ifdef darwin}
  macPortFixRegPath;
{$endif}

  initialize_lua_scripts(noautorun);

  handle_parameters;

  OutputDebugString('Starting CE');

  Application.Run;
end.
