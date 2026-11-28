unit frmExeTrainerGeneratorUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport, math, LCLIntf,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics,
  ExtCtrls, Dialogs, StdCtrls, ComCtrls, Menus, CEFuncProc, IconStuff, zstream,
  registry, MainUnit2, symbolhandler, lua, lualib, lauxlib, betterControls;

type
  t_file_data = class
    filepath: string;
    filename: string;
    folder: string;
  end;

  tfrm_exe_trainer_generator = class(TForm)
    Button1: TButton;
    btn_generate_trainer: TButton;
    btn_add_file: TButton;
    btn_remove_file: TButton;
    Button3: TButton;
    cb_kernel_debug: TCheckBox;
    cb_speedhack: TCheckBox;
    cb_veh_debug: TCheckBox;
    cb_mod_player: TCheckBox;
    cb_d3d_hook: TCheckBox;
    cb_dot_net: TCheckBox;
    cb_c_code: TCheckBox;
    cb_includes: TCheckBox;
    combo_compression: TComboBox;
    GroupBox1: TGroupBox;
    GroupBox2: TGroupBox;
    GroupBox3: TGroupBox;
    GroupBox4: TGroupBox;
    Image1: TImage;
    Label1: TLabel;
    ListView1: TListView;
    mi_edit_folder: TMenuItem;
    OpenDialog1: TOpenDialog;
    Panel1: TPanel;
    Panel2: TPanel;
    Panel3: TPanel;
    Panel4: TPanel;
    pm_files: TPopupMenu;
    cb_tiny: TRadioButton;
    cb_gigantic: TRadioButton;
    rb32: TRadioButton;
    rb64: TRadioButton;
    SelectDirectoryDialog1: TSelectDirectoryDialog;
    procedure btn_add_file_click(Sender: TObject);
    procedure btn_remove_file_click(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure btn_generate_trainer_click(Sender: TObject);
    procedure Button3Click(Sender: TObject);
    procedure cb_c_code_change(Sender: TObject);
    procedure cb_trainersize_change(Sender: TObject);
    procedure FormActivate(Sender: TObject);
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCloseQuery(Sender: TObject; var CanClose: boolean);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure list_view1_context_popup(Sender: TObject; MousePos: TPoint; var Handled: boolean);
    procedure ListView1SelectItem(Sender: TObject; Item: TListItem; Selected: boolean);
    procedure mi_edit_folder_click(Sender: TObject);
    procedure pm_files_popup(Sender: TObject);
  private
    saving: boolean;
    archive: Tcompressionstream;
    _archive: TMemoryStream;

    updatehandle: thandle;
    filecount: integer;

    added_files: TStringList;

    procedure addFile(filename: string; folder: string = '');
    procedure addFolder(basepath: string; folder: string = '');
  public
    filename: string;
    procedure addFiletoList(fn: string);
    procedure add_dir_to_list(dir: string);
  end;

var
  frm_exe_trainer_generator: tfrm_exe_trainer_generator;

  exe_trainer_features: array of record
    featurename: string;
    functionid: integer;
    cb: TCheckBox;
    end;

implementation

uses MainUnit, ceguicomponents, OpenSave, Globals, LuaHandler, commonTypeDefs,
  libcepack;

resourcestring
  rs_saving = 'Saving...';
  rs_generate = 'Generate';
  rsupdate_failed = 'Failure updating the trainer resource information: %d';
  rs_failure_on_writing = 'failure on writing';
  rs_icon_update_error = 'icon update error';
  rs_failure_opening_the_trainer_for_resource_updates =
    'Failure opening the trainer ' +
    'for resource updates. Make sure you do not watch the creation';
  rs_the_trainer_has_been_successfully_generated =
    'The trainer has been ' + 'successfully generated';
  rsNone = 'None';
  rs_fastest = 'Fastest';
  rsDefault = 'Default';
  rs_max = 'Max';
  rs_new_foldername = 'New foldername';
  rs_ce_trainer_maker = 'CE trainer maker';
  rs_archive = ' ARCHIVE:';
  rs_decompressor = ' DECOMPRESSOR:';
  rs_invalid_icon = '(Invalid icon)';
  rs_invalid_icon_type = '(Invalid icon type)';
  rs_trainer_file_missing = 'Copying %s.dat to %s failed. Please make sure the '
    + 'file still exists';

procedure tfrm_exe_trainer_generator.FormActivate(Sender: TObject);
begin

end;

var
  roti: integer;

function rot: string;
begin
  Result := '';
  roti := (roti + 1) mod 8;
  case roti of
    0: Result := '-';
    1: Result := '\';
    2: Result := '|';
    3: Result := '/';
    4: Result := '-';
    5: Result := '\';
    6: Result := '|';
    7: Result := '/';
  end;

end;

procedure tfrm_exe_trainer_generator.addFolder(basepath: string; folder: string = '');
var
  dirinfo: TSearchRec;
  r: integer;
begin
  if (folder <> '') and ((folder[1] = '\') or (folder[1] = '/')) then
    folder := '';

  if not basepath.EndsWith(PathDelim) then
    basepath := basepath + PathDelim;

  zeromemory(@dirinfo, sizeof(TSearchRec));
  r := FindFirst(basepath + '*.*', FaAnyfile, DirInfo);
  while (r = 0) do
  begin
    if (DirInfo.Attr and FaVolumeId <> FaVolumeID) then
    begin
      if ((DirInfo.Attr and FaDirectory) <> FaDirectory) then
        addFile(basepath + DirInfo.Name, folder)
      else
      begin
        if (DirInfo.Name[1] <> '.') then
          addFolder(basepath + DirInfo.Name, folder + PathDelim + dirinfo.Name);
      end;
    end;

    r := FindNext(DirInfo);
  end;
end;

procedure tfrm_exe_trainer_generator.addFile(filename: string; folder: string = '');
var
  f: tmemorystream;
  currentfile: string;

  size: dword;
  i: qword;
  block: qword;
begin
  folder := trim(folder);
  if (folder <> '') and ((folder[1] = '\') or (folder[1] = '/')) then
    folder := '';

  if added_files.IndexOf(folder + filename) <> -1 then exit;

  f := TMemoryStream.Create;
  try
    f.LoadFromFile(filename);
    f.position := 0;
    size := f.size;

    currentfile := extractfilename(filename);
    size := length(currentfile);
    archive.Write(size, sizeof(size));
    archive.Write(currentfile[1], size);

    size := length(folder);
    archive.Write(size, sizeof(size));
    archive.Write(folder[1], size);

    size := f.size;
    archive.Write(size, sizeof(size));

    i := f.size;
    while i > 0 do
    begin
      block := min(qword(256 * 1024), i);
      archive.CopyFrom(f, block);
      Dec(i, block);

      btn_generate_trainer.Caption := rs_saving + rot;
      application.ProcessMessages;
    end;
    Inc(filecount);

    added_files.add(folder + filename);
  finally
    f.Free;
    btn_generate_trainer.Caption := rs_generate;
  end;
end;

procedure tfrm_exe_trainer_generator.btn_generate_trainer_click(Sender: TObject);
var
  DECOMPRESSOR: TMemorystream;
  CETRAINER: string;
  icon: tmemorystream;

  z: ticon;

  ii: PICONDIR;
  gii: PGRPICONDIR absolute ii;

  compression: Tcompressionlevel;
  i, j, t, t2, ltop: integer;

  tiny: boolean;

  basefile: string;

  filepath: string;
  relpath: string;
begin
  {$ifdef windows}
  try
    added_files:=tstringlist.create;

    tiny:=cb_tiny.Checked;

    CETRAINER:=ExtractFilePath(filename)+'CET_TRAINER.CETRAINER';

    if tiny then
    begin

      MainForm.frmLuaTableScript.assemblescreen.BeginUpdate;
      MainForm.frmLuaTableScript.assemblescreen.Lines.Insert(0, 'RequiredCEVersion='+floattostr(ce_version));
      MainForm.frmLuaTableScript.assemblescreen.Lines.Insert(1, 'if (getCEVersion==nil) or (getCEVersion()<RequiredCEVersion) then');
      MainForm.frmLuaTableScript.assemblescreen.Lines.Insert(2, '  messageDialog(''Please install '+strDebloatEngine+' ''..RequiredCEVersion, mtError, mbOK)');
      MainForm.frmLuaTableScript.assemblescreen.Lines.Insert(3, '  closeCE()');
      MainForm.frmLuaTableScript.assemblescreen.Lines.Insert(4, 'end');
    end;

    try
      save_table(CETRAINER, true);
    finally
      if tiny then
      begin

        for i:=0 to 4 do
          MainForm.frmLuaTableScript.assemblescreen.Lines.Delete(0);

        MainForm.frmLuaTableScript.assemblescreen.EndUpdate;
      end;
    end;

    btn_generate_trainer.caption:=rs_saving+rot;
    btn_generate_trainer.enabled:=false;
    saving:=true;

    application.ProcessMessages;
    try
      if tiny then basefile:='tiny' else basefile:='standalonephase1';

      if (not fileexists(debloat_engine_dir+basefile+'.dat')) then
      begin
        if (fileexists(debloat_engine_dir+basefile+'.cepack')) then
          ceunpackfile(debloat_engine_dir+basefile+'.cepack', debloat_engine_dir+basefile+'.dat', true);
      end;

      if CopyFile(debloat_engine_dir+basefile+'.dat', filename) then
      begin
        updatehandle:=BeginUpdateResourceA(pchar(filename), false);
        if updatehandle<>0 then
        begin
          _archive:=TMemorystream.create;

          if not tiny then
          begin

            filecount:=0;
            _archive.WriteBuffer(filecount, sizeof(filecount));

            case combo_compression.itemindex of
              0: compression:=clnone;
              1: compression:=clfastest;
              2: compression:=cldefault;
              3: compression:=clmax;
            end;

            archive:=Tcompressionstream.create(compression, _archive, true);

            decompressor:=TMemorystream.create;

            if (not fileexists(debloat_engine_dir+'standalonephase2.dat')) and
               (fileexists(debloat_engine_dir+'standalonephase2.cepack')) then
              ceunpackfile(debloat_engine_dir+'standalonephase2.cepack', debloat_engine_dir+'standalonephase2.dat', true);

            decompressor.LoadFromFile(debloat_engine_dir+'standalonephase2.dat');

            addfile(CETRAINER);
            deletefile(cetrainer);

            for i:=0 to listview1.Items.Count-1 do
              addfile(t_file_data(listview1.items[i].data).filepath, t_file_data(listview1.items[i].data).folder);

            addfile(debloat_engine_dir+'defines.lua');

            if rb32.checked then
            begin
              addfile(debloat_engine_dir+'debloatengine-i386.exe');

              addfile(debloat_engine_dir+'lua53-32.dll');
              addfile(debloat_engine_dir+'win32\dbghelp.dll','win32');

              if cb_speedhack.checked then
                addfile(debloat_engine_dir+'speedhack-i386.dll');

              if cb_veh_debug.checked then
                addfile(debloat_engine_dir+'vehdebug-i386.dll');

              if cb_kernel_debug.checked then
              begin
                addfile(debloat_engine_dir+'ntsysmgr32.sys');
                addfile(debloat_engine_dir+'ntsysmgr64.sys');
                addfile(debloat_engine_dir+'debloatengine-i386.exe.sig');
              end;

              if cb_mod_player.checked then
                addfile(debloat_engine_dir+'libmikmod32.dll');

              if cb_c_code.checked then
                addfile(debloat_engine_dir+'tcc32-32.dll');
            end
            else
            begin
              addfile(debloat_engine_dir+'debloatengine-x86_64.exe');
              addfile(debloat_engine_dir+'lua53-64.dll');

              if cb_speedhack.checked then
                addfile(debloat_engine_dir+'speedhack-x86_64.dll');

              if cb_veh_debug.checked then
                addfile(debloat_engine_dir+'vehdebug-x86_64.dll');

              if cb_kernel_debug.checked then
              begin
                addfile(debloat_engine_dir+'ntsysmgr64.sys');
                addfile(debloat_engine_dir+'debloatengine-x86_64.exe.sig');
              end;

              if cb_mod_player.checked then
                addfile(debloat_engine_dir+'libmikmod64.dll');

              if cb_c_code.checked then
                addfile(debloat_engine_dir+'tcc64-64.dll');
            end;

            if cb_includes.checked then
              addfolder(debloat_engine_dir+'include','include');

            if cb_dot_net.checked then
            begin
              addfile(debloat_engine_dir+'DotNetDataCollector32.exe');
              addfile(debloat_engine_dir+'DotNetDataCollector64.exe');
            end;

            if cb_d3d_hook.checked then
            begin
              addfile(debloat_engine_dir+'overlay.fx');
              if rb32.checked then
              begin
                addfile(debloat_engine_dir+'d3dhook.dll');
                addfile(debloat_engine_dir+'ced3d9hook.dll');
                addfile(debloat_engine_dir+'ced3d10hook.dll');
                addfile(debloat_engine_dir+'ced3d11hook.dll');
              end
              else
              begin
                addfile(debloat_engine_dir+'d3dhook64.dll');
                addfile(debloat_engine_dir+'ced3d9hook64.dll');
                addfile(debloat_engine_dir+'ced3d10hook64.dll');
                addfile(debloat_engine_dir+'ced3d11hook64.dll');
              end;
            end;

            for i:=0 to length(exe_trainer_features)-1 do
              if (exe_trainer_features[i].cb<>nil) and exe_trainer_features[i].cb.checked then
              begin
                try
                  ltop:=lua_gettop(lua_vm);
                  lua_rawgeti(lua_vm, LUA_REGISTRYINDEX, exe_trainer_features[i].functionid);
                  if lua_pcall(lua_vm, 0,1,0)=0 then
                  begin
                    if lua_istable(lua_vm,-1) then
                    begin
                      t:=lua_gettop(lua_vm);
                      for j:=1 to lua_objlen(lua_vm, t) do
                      begin
                        lua_pushinteger(lua_vm, j);
                        lua_gettable(lua_vm, t);
                        if lua_istable(lua_vm, -1) then
                        begin
                          t2:=lua_gettop(lua_vm);
                          lua_pushstring(lua_vm,'PathToFile');
                          lua_gettable(lua_vm, t2);
                          if lua_isstring(lua_vm, -1) then
                            filepath:=Lua_ToString(lua_vm,-1)
                          else
                            filepath:='';

                          lua_pop(lua_vm,1);

                          if filepath<>'' then
                          begin
                            lua_pushstring(lua_vm,'RelativePath');
                            lua_gettable(lua_vm, t2);
                            if lua_isstring(lua_vm, -1) then
                              relpath:=Lua_ToString(lua_vm,-1)
                            else
                              relpath:='';

                            lua_pop(lua_vm,1);

                            addFile(filepath,relpath);
                          end;

                        end;
                        lua_pop(lua_vm,1);
                      end;
                    end;
                  end;

                finally
                  lua_settop(lua_vm,ltop);
                end;
              end;

            archive.free;

            pinteger(_archive.Memory)^:=filecount;

          end
          else
            _archive.LoadFromFile(CETRAINER);

          try

            if not UpdateResourceA(updatehandle, RT_RCDATA, 'ARCHIVE', 0, _archive.memory, _archive.size) then
              raise exception.create(rs_failure_on_writing+rs_archive+inttostr(
                getlasterror()));

            if not tiny then
            begin

              if not UpdateResourceA(updatehandle, RT_RCDATA, 'DECOMPRESSOR', 0, decompressor.memory, decompressor.size) then
                raise exception.create(rs_failure_on_writing+rs_decompressor+inttostr(
                  getlasterror()));
            end;

            icon:=tmemorystream.create;
            try
              image1.picture.icon.SaveToStream(icon);

              z:=TIcon.create;

              ii:=icon.memory;

              if ii.idType=1 then
              begin
                if ii.idCount>0 then
                begin

                  if not updateResourceA(updatehandle,pchar(RT_ICON),MAKEINTRESOURCE(1),1033, pointer(ptruint(icon.Memory)+ii.icondirentry[0].dwImageOffset), ii.icondirentry[0].dwBytesInRes) then
                    raise exception.create(rs_icon_update_error+' 2');

                  gii.idCount:=1;
                  gii.icondirentry[0].id:=1;
                  if not updateResourceA(updatehandle,pchar(RT_GROUP_ICON),MAKEINTRESOURCE(101),1033, gii, sizeof(TGRPICONDIR)+sizeof(TGRPICONDIRENTRY)) then
                    raise exception.create(rs_icon_update_error+' 3');

                end
                else
                  raise exception.create(rs_icon_update_error+' 4 '+rs_invalid_icon);
              end
              else
                raise exception.create(rs_icon_update_error+' 5 '+rs_invalid_icon_type);
            finally
              icon.free;

            end;

          finally
            if not EndUpdateResource(updatehandle, false) then
              raise exception.create(format(rsupdate_failed,[getLastError]));
          end;
        end else raise exception.create(
          rs_failure_opening_the_trainer_for_resource_updates);

        showmessage(rs_the_trainer_has_been_successfully_generated);
      end
      else
        showMessage(Format(rs_trainer_file_missing, [debloat_engine_dir+basefile, filename]));

    finally
      if _archive<>nil then
        freeandnil(_archive);

      saving:=false;
      btn_generate_trainer.enabled:=true;

      if added_files<>nil then
        freeandnil(added_files);
    end;

  except
    on e: exception do
      MessageDlg(e.message, mtError,[mbok],0);
  end;
  {$else}
  raise Exception.Create('not implemented yet');
  {$endif}
end;

procedure tfrm_exe_trainer_generator.add_dir_to_list(dir: string);
var
  dirinfo: TSearchRec;
  r: integer;
begin
  ZeroMemory(@DirInfo, sizeof(TSearchRec));

  while dir[length(dir)] = pathdelim do
    dir := copy(dir, 1, length(dir) - 1);

  {$warn 5044 off}

  r := FindFirst(dir + pathdelim + '*.*', FaAnyfile, DirInfo);
  while (r = 0) do
  begin
    if (DirInfo.Attr and FaVolumeId <> FaVolumeID) then
    begin
      if ((DirInfo.Attr and FaDirectory) <> FaDirectory) then
        addFiletoList(dir + pathdelim + DirInfo.Name)
      else
      begin
        if (DirInfo.Name[1] <> '.') then
          add_dir_to_list(dir + pathdelim + DirInfo.Name);
      end;
    end;

    r := FindNext(DirInfo);
  end;

  {$warn 5044 on}
  FindClose(DirInfo);
end;

procedure tfrm_exe_trainer_generator.addFiletoList(fn: string);
var
  f: t_file_data;
  d: string;
  li: TListItem;
begin
  f := t_file_data.Create;
  f.filepath := fn;
  f.filename := extractfilename(fn);

  d := ExtractFilePath(fn);
  d := ExtractRelativepath(debloat_engine_dir, d);
  if (pos(':', d) > 0) or (pos('..', d) > 0) then
    d := '';

  f.folder := d;

  li := listview1.Items.Add;
  li.Caption := f.filename;
  li.SubItems.Add(d);
  li.Data := f;
end;

procedure tfrm_exe_trainer_generator.Button3Click(Sender: TObject);
begin
  if SelectDirectoryDialog1.Execute then
    add_dir_to_list(SelectDirectoryDialog1.FileName);
end;

procedure tfrm_exe_trainer_generator.cb_c_code_change(Sender: TObject);
begin
  cb_includes.Checked := cb_c_code.Checked;
end;

procedure tfrm_exe_trainer_generator.cb_trainersize_change(Sender: TObject);
begin
  groupbox1.Enabled := cb_gigantic.Checked;
  GroupBox2.Enabled := cb_gigantic.Checked;
  rb32.Enabled := cb_gigantic.Checked;
  rb64.Enabled := cb_gigantic.Checked;
  cb_speedhack.Enabled := cb_gigantic.Checked;
  cb_veh_debug.Enabled := cb_gigantic.Checked;
  cb_mod_player.Enabled := cb_gigantic.Checked;
  cb_kernel_debug.Enabled := cb_gigantic.Checked;

  label1.Enabled := cb_gigantic.Checked;
  combo_compression.Enabled := cb_gigantic.Checked;

  GroupBox3.Enabled := cb_gigantic.Checked;
  ListView1.Enabled := cb_gigantic.Checked;
  Button3.Enabled := cb_gigantic.Checked;

  btn_add_file.Enabled := cb_gigantic.Checked;
  btn_remove_file.Enabled := listview1.Selected <> nil;

end;

procedure tfrm_exe_trainer_generator.Button1Click(Sender: TObject);
begin
  image1.picture.icon := pick_icon;
end;

procedure tfrm_exe_trainer_generator.btn_add_file_click(Sender: TObject);
var
  i: integer;
begin
  if opendialog1.Execute then
  begin
    for i := 0 to opendialog1.Files.Count - 1 do
      addFileToList(opendialog1.Files[i]);
  end;
end;

procedure tfrm_exe_trainer_generator.btn_remove_file_click(Sender: TObject);
var
  i: integer;
begin
  i := 0;
  while i < listview1.items.Count do
  begin
    if listview1.Items[i].Selected then
    begin
      t_file_data(listview1.items[i].Data).Free;
      listview1.items.Delete(i);
    end
    else
      Inc(i);
  end;

end;

procedure tfrm_exe_trainer_generator.FormClose(Sender: TObject; var CloseAction: TCloseAction);
var
  i: integer;
begin
  closeaction := cafree;
  frm_exe_trainer_generator := nil;

  for i := 0 to ListView1.Items.Count - 1 do
    t_file_data(listview1.items[i].Data).Free;

  for i := 0 to length(exe_trainer_features) - 1 do
    if exe_trainer_features[i].cb <> nil then
      FreeAndNil(exe_trainer_features[i].cb);
end;

procedure tfrm_exe_trainer_generator.FormCloseQuery(Sender: TObject; var CanClose: boolean);
begin
  canclose := not saving;
end;

procedure tfrm_exe_trainer_generator.FormCreate(Sender: TObject);
var
  s, s2: string;
  i: integer;
begin
  combo_compression.Items.Clear;
  with combo_compression.Items do
  begin
    add(rsNone);
    add(rs_fastest);
    add(rsDefault);
    add(rs_max);
  end;
  combo_compression.ItemIndex := 3;

  OpenDialog1.InitialDir := debloat_engine_dir;
  SelectDirectoryDialog1.InitialDir := debloat_engine_dir;

  s := lowercase(mainform.frmLuaTableScript.assemblescreen.Text);

  cb_speedhack.Checked := pos('speedhack_', s) > 0;
  cb_mod_player.Checked := (pos('xmplayer_', s) > 0) or (pos('xmplayer.', s) > 0);
  cb_kernel_debug.Checked := pos('dbk_', s) > 0;
  cb_d3d_hook.Checked := pos('created3dhook', s) > 0;
  cb_dot_net.Checked := symhandler.has_dot_net_access or (pos('dotnet', s) > 0);

  for i := 0 to mainform.addresslist.Count - 1 do
  begin

    if mainform.addresslist[i].VarType = vt_auto_assembler then
    begin
      if mainform.addresslist[i].auto_assembler_data.script <> nil then
      begin
        s := mainform.addresslist[i].auto_assembler_data.script.Text;
        s2 := uppercase(s);

        if (not cb_c_code.Checked) then
        begin
          if (pos('{$C}', s2) > 0) or (pos('{$CCODE', s2) > 0) then
            cb_c_code.Checked := True;
        end;

        if (cb_c_code.Checked) then
        begin
          if pos('#include', s) > 0 then
          begin
            cb_includes.Checked := True;
            break;
          end;
        end;
      end;
    end;
  end;

  if mainform.LuaForms.Count = 1 then
    image1.Picture.Icon := tce_form(mainform.LuaForms[0]).icon
  else
    for i := 0 to mainform.LuaForms.Count - 1 do
      if tce_form(mainform.LuaForms[i]).Name = 'TRAINERFORM' then
      begin

        image1.Picture.Icon := tce_form(mainform.LuaForms[i]).icon;
        break;
      end;

  for i := 0 to length(exe_trainer_features) - 1 do
    if exe_trainer_features[i].featurename <> '' then
    begin
      exe_trainer_features[i].cb := TCheckBox.Create(self);
      exe_trainer_features[i].cb.Caption := exe_trainer_features[i].featurename;
      exe_trainer_features[i].cb.Parent := GroupBox2;
    end;
end;

procedure tfrm_exe_trainer_generator.FormShow(Sender: TObject);
var
  i, s: integer;
  {$ifdef windows}
  cbi: TComboboxInfo;
  {$endif}
  extrasize: integer;
begin
  i := max(max(button3.Width, btn_add_file.Width), btn_remove_file.Width);

  button3.Width := i;
  btn_add_file.Width := i;
  btn_remove_file.Width := i;
  groupbox3.Constraints.MinHeight := panel1.Height;

  {$ifdef windows}
  cbi.cbSize:=sizeof(cbi);
  if GetComboBoxInfo(combo_compression.handle, @cbi) then
    extrasize:=cbi.rcButton.Right-cbi.rcButton.Left+cbi.rcItem.Left
  else
  {$endif}
  extrasize := 16;

  s := 0;
  for i := 0 to combo_compression.Items.Count - 1 do
    s := max(s, canvas.GetTextWidth(combo_compression.items[i]));

  combo_compression.Constraints.MinWidth := s + extrasize;
end;

procedure tfrm_exe_trainer_generator.list_view1_context_popup(Sender: TObject;
  MousePos: TPoint; var Handled: boolean);
begin

end;

procedure tfrm_exe_trainer_generator.ListView1SelectItem(Sender: TObject;
  Item: TListItem; Selected: boolean);
begin
  btn_remove_file.Enabled := listview1.Selected <> nil;
end;

procedure tfrm_exe_trainer_generator.mi_edit_folder_click(Sender: TObject);
var
  z: t_file_data;
begin
  if listview1.Selected <> nil then
  begin
    z := t_file_data(listview1.Selected.Data);
    InputQuery(rs_new_foldername, rs_ce_trainer_maker, z.folder);
    listview1.Selected.SubItems[0] := z.folder;
  end;
end;

procedure tfrm_exe_trainer_generator.pm_files_popup(Sender: TObject);
begin
  mi_edit_folder.Enabled := ListView1.Selected <> nil;

end;

initialization
  {$I frmExeTrainerGeneratorUnit.lrs}

end.
