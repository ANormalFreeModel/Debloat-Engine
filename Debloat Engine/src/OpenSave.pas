unit OpenSave;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
     macport,
  {$endif}
  {$ifdef windows}
     windows,
  {$endif}
  Forms, LCLIntf, registry, SysUtils, AdvancedOptionsUnit, CommentsUnit,
  CEFuncProc, Classes,{$ifdef windows}shellapi,{$endif}
  StdCtrls, Graphics, Controls,
  tableconverter, ExtCtrls, Dialogs, NewKernelHandler, hotkeyhandler, structuresfrm,
  StructuresFrm2, ComCtrls, dom, xmlread, xmlwrite, FileUtil, ceguicomponents,
  zstream, luafile, disassemblerComments, commonTypeDefs, lazutf8, betterControls;

const
  _current_table_version = 45;

var
  current_table_version: dword = _current_table_version;
  last_loaded_table_version: dword = _current_table_version;
  iscetrainer: integer = 0;

procedure protecttrainer(filename: string);
procedure unprotecttrainer(filename: string; stream: TStream);
procedure save_table(Filename: string; protect: boolean = False;
  dont_deactivate_designer_forms: boolean = True);
procedure load_table(Filename: string; merge: boolean);
procedure save_cem(Filename: string; address: ptrUint; size: dword);
procedure LoadXML(doc: TXMLDocument; merge: boolean; is_trainer: boolean = False);
procedure save_xml(doc: TXMLDocument; dont_deactivate_designer_forms: boolean = False;
  skipsign: boolean = False); overload;
procedure save_xml(filename: string; dont_deactivate_designer_forms: boolean = False;
  skipsign: boolean = False); overload;

type
  memory_record_v10 = record
    Description: string;
    Address: ptrUint;
    interpretableaddress: string;
    VarType: byte;
    unicode: boolean;
    is_pointer: boolean;
    pointers: array of tce_pointer;
    Bit: byte;
    bitlength: integer;
    Frozen: boolean;
    frozen_value: int64;
    OldValue: string;
    Frozendirection: integer;
    Group: byte;
    show_as_hex: boolean;
    autoassemblescript: string;
    allocs: tce_alloc_array;
  end;

type
  memory_record_v6 = record
    Description: string;
    Address: dword;
    interpretableaddress: string;
    VarType: byte;
    unicode: boolean;
    is_pointer: boolean;
    pointers: array of tce_pointer;
    Bit: byte;
    bitlength: integer;
    Frozen: boolean;
    frozen_value: int64;
    OldValue: string;
    Frozendirection: integer;
    Group: byte;
    show_as_hex: boolean;
    autoassemblescript: string;
    allocs: tce_alloc_array;
  end;

  memory_record_v5 = record
    Description: string;
    Address: dword;
    VarType: byte;
    Unicode: boolean;
    is_pointer: boolean;
    pointers: array of tce_pointer;
    Bit: byte;
    bitlength: integer;
    Frozen: boolean;
    frozen_value: int64;
    Frozendirection: integer;
    Group: byte;
    show_as_hex: boolean;
  end;

  memory_record_v4 = record
    Description: string[50];
    Address: dword;
    VarType: byte;
    is_pointer: boolean;
    pointers: array of tce_pointer;
    Bit: byte;
    bitlength: integer;
    Frozen: boolean;
    frozen_value: int64;
    Frozendirection: integer;
    Group: byte;
    show_as_hex: boolean;
  end;

  memory_record_v3 = record
    Description: string[50];
    Address: dword;
    VarType: byte;
    is_pointer: boolean;
    pointers: array of tce_pointer;
    Bit: byte;
    bitlength: integer;
    Frozen: boolean;
    frozen_value: int64;
    Frozendirection: integer;
    Group: byte;
  end;

  memory_record_v2 = record
    Description: string[50];
    Address: dword;
    VarType: byte;
    Bit: byte;
    bitlength: integer;
    Frozen: boolean;
    frozen_value: int64;
    Frozendirection: integer;
    Group: byte;
  end;

  memory_record_v1 = record
    Description: string[50];
    Address: dword;
    VarType: byte;
    Bit: byte;
    bitlength: integer;
    Frozen: boolean;
    frozen_value: int64;
    Group: byte;
    x, y: dword;
  end;

type
  memory_recordcet3 = record
    Description: string[50];
    Address: dword;
    VarType: byte;
    Bit: byte;
    Frozen: boolean;
    frozen_value: int64;
    Group: byte;
  end;

type
  memory_record_old = record
    Description: string[50];
    Address: dword;
    VarType: byte;
    Frozen: boolean;
    frozen_value: Dword;
  end;

  {$ifdef net}
var processhandle: thandle;
  {$endif}

resourcestring
  strunknowncomponent = 'There is a unknown component in the trainer! compnr=';

implementation

uses MainUnit, mainunit2, symbolhandler, symbolhandlerstructs, LuaHandler,
  formsettingsunit {$ifdef windows},frmExeTrainerGeneratorUnit, trainergenerator{$endif},
  ProcessHandlerUnit, parsers{$ifdef windows},feces{$endif} , asktorunluascript;

resourcestring
  str_corrupt_icon = 'The icon has been corrupted';
  str_cant_load_filepatcher = 'The file patcher can''t be loaded by ' + strDebloatEngine + '!';
  str_not_ace_trainer = 'This is not a ' + str_trainer + ' made by ' + strDebloatEngine +
    ' (If it is a ' + str_trainer + ' at all!)';
  str_unknown_trainer_version = 'This version of ' + strDebloatEngine +
    ' doesn''t know how to read this ' + str_trainer + '! ' + str_trainer + 'version=';
  str_cant_load_protectedfile = 'This ' + str_trainer + ' is protected from being opened by ' +
    strDebloatEngine + '. Now go away!!!';
  rs_this_table_contains_a_lua_script_do_you_want_to_run_it =
    'This table contains a lua script. Do you want to run it?';
  rs_error_executing_this_table_s_lua_script = 'Error executing this table''s lua script: %s';
  rs_error_executing_this_table_s_lua_script_entry =
    'Error executing this table''s lua script named %s: %s';
  rs_the_region_at_was_partially_or_completly_unreadable =
    'The region at %s was partially or completely unreadable';
  rs_the_version_of_is_incompatible_with_this_ce_version =
    'The version of %s is incompatible with this ' + strDebloatEngine + ' version';
  rs_doesn_t_contain_needed_information_where_to_place_the_memor =
    '%s doesn''t contain needed information where to place the memory';
  rs_this_is_not_a_valid_cheat_table = 'This is not a valid ' + str_cheat_table_lower;
  rs_this_is_not_a_valid_xml_file = 'This is not a valid xml file';
  rs_unknown_extention = 'Unknown extension';
  rs_you_can_only_protect_a_file_if_it_has_an_cetrainer_extension =
    'You can only protect a file if it has an .CETRAINER extension';
  rs_error_saving = 'Error saving...';
  rs_ask_if_stupid = 'Generating a ' + str_trainer_lower + ' with the current state of the cheat '
    + 'table will likely result in a completely useless ' + str_trainer_lower +
    ' that does ' + 'nothing. Are you sure?';
  rs_os_there_is_a_newer_versionif_debloat_engine_out_etc =
    'There is a newer version of ' + strDebloatEngine +
    ' out. It''s recommended to use that version instead';
  rs_os_this_cheat_table_is_corrupt = 'This ' + str_cheat_table_lower + ' is corrupt';
  rs_invalid_lua_for_trainer = 'The lua script in this ' + str_trainer_lower +
    ' has some issues and will therefore not load';

type
  t_hint_window_x = class(THintWindow)
  private
    i: TImage;
  protected
    procedure DoCreate; override;
    procedure DoDestroy; override;
  end;

  t_hint_window_x_class = class of t_hint_window_x;

  t_image_hint = class
  public
    procedure signature_show_hint(Sender: TObject; HintInfo: PHintInfo);
  end;

var
  sigimage: TPicture;

procedure t_hint_window_x.DoDestroy;
begin
  if i <> nil then
    FreeAndNil(i);
end;

procedure t_hint_window_x.DoCreate;
begin
  inherited docreate;
  i := TImage.Create(self);
  i.Picture.Assign(sigimage);
  i.AutoSize := True;
  i.top := 0;
  i.left := 0;
  i.parent := self;

  autosize := True;
end;

procedure t_image_hint.signature_show_hint(Sender: TObject; HintInfo: PHintInfo);
var
  p: tpoint;
begin
  hintinfo.HintWindowClass := t_hint_window_x;
  hintinfo.HintColor := clWhite;
  p.x := MainForm.lbl_signed.Left + MainForm.lbl_signed.Width div 2;
  p.y := 0;
  p := MainForm.panel4.ClientToScreen(p);

  p.y := p.y - sigimage.Height;
  p.x := p.x - sigimage.Width div 2;
  hintinfo.HintPos := p;
end;

var
  imagehint: t_image_hint;

procedure LoadXML(doc: TXMLDocument; merge: boolean; is_trainer: boolean = False);
var
  cheat_table: TDOMNode;
  Files, Forms, Entries, Codes, Symbols, Comments, luascript, luascriptentry,
  d_comments: TDOMNode;
  code_entry, symbol_entry: TDOMNode;
  Structures, Structure: TDOMNode;

  filenode: TDOMNode;
  form: TDOmNode;
  f: tce_form;
  lf: t_luafile;

  tempnode: TDOMNode;
  i, j: integer;
  s: string;

  is_code_list_group_header: boolean;

  tempbefore: array of byte;
  tempactual: array of byte;
  tempafter: array of byte;
  tempaddress: ptrUint;
  tempdescription, tempmodulename: string;
  tempoffset: dword;
  tempsymbolname: string;

  symbolname: string;
  li: tlistitem;

  r: integer;
  reg: Tregistry;
  version: integer;

  tempstruct: t_dissected_struct;
  svstring: string;
  sv: integer;

  signed: boolean = False;
  signedstring: string = '';

  ask: tfrm_lua_script_question;
  image: tpicture;
  imagepos: integer = 0;

  cle: t_code_list_entry;
  entry_color: TColor;

  has_lua_script: boolean = False;
  uses_script_entries: boolean = False;
  combined_lua_script: TStringList;
  current_lua_script: string;
begin
  lua_do_script('tableIsLoading=true');
  LUA_functioncall('onTableLoad', [True]);

  try
    signed := False;
    image := nil;
    Forms := nil;
    Entries := nil;
    Codes := nil;
    Symbols := nil;
    Structures := nil;
    Comments := nil;
    LuaScript := nil;

    if not merge then
    begin
      i := 0;
      while i < mainform.LuaForms.Count do
      begin

        if not tce_form(mainform.Luaforms[i]).do_not_save_in_table then
        begin
          tce_form(mainform.Luaforms[i]).Free;
          mainform.Luaforms.Delete(i);
        end
        else
          Inc(i);
      end;

      for i := 0 to mainform.lua_files.Count - 1 do
        mainform.lua_files[i].Free;

      mainform.lua_files.Clear;

      while frm_structures2.Count > 0 do
        tfrm_structures2(frm_structures2[0]).Free;

      while dissected_structs.Count > 0 do
        t_dissected_struct(dissected_structs[0]).Free;

      mainform.addresslist.Clear;
    end;

    cheat_table := doc.FindNode('CheatTable');
    if cheat_table <> nil then
    begin

      signed :=
      {$ifdef windows}
is_properly_signed(TDOMElement(cheat_table), signedstring, imagepos, image)
        {$else}
        False
      {$endif}
      ;

      try
        tempnode := cheat_table.Attributes.GetNamedItem('DebloatEngineTableVersion');
      except
        tempnode := nil;
      end;

      if tempnode <> nil then
      begin
        try
          version := StrToInt(tempnode.TextContent);
          if (version > current_table_version) then
            ShowMessage(rs_os_there_is_a_newer_versionif_debloat_engine_out_etc);

          last_loaded_table_version := version;
        except
          ShowMessage(rs_os_this_cheat_table_is_corrupt);
        end;
      end;

      Files := cheat_table.FindNode('Files');
      Forms := cheat_table.FindNode('Forms');
      Entries := cheat_table.FindNode('CheatEntries');
      Codes := cheat_table.FindNode('CheatCodes');
      Symbols := cheat_table.FindNode('UserdefinedSymbols');
      Structures := cheat_table.FindNode('Structures');
      Comments := cheat_table.FindNode('Comments');
      LuaScript := cheat_table.FindNode('LuaScript');
      d_comments := cheat_table.FindNode('DisassemblerComments');
    end;

    if Files <> nil then
    begin
      for i := 0 to files.Childnodes.Count - 1 do
      begin
        filenode := files.ChildNodes.item[i];
        lf := t_luafile.createFromXML(filenode);
        mainform.lua_files.add(lf);
      end;
    end;

    if Forms <> nil then
    begin
      for i := 0 to Forms.ChildNodes.Count - 1 do
      begin
        form := Forms.ChildNodes.Item[i];

        if (form.Attributes <> nil) and (form.Attributes.GetNamedItem('Class') <> nil) and
          (uppercase(form.Attributes.GetNamedItem('Class').TextContent) = 'TTRAINERFORM') then
        {$ifdef windows}
          f:=t_trainer_form.CreateNew(nil)
          {$else}
          raise Exception.Create('This CE version has no trainer support yet')
        {$endif}
        else
          f := tce_form.createnew(nil);

        f.LoadFromXML(form);

        mainform.LuaForms.Add(f);
      end;
    end;

    if mainform.mi_resync_forms_with_lua <> nil then
      mainform.mi_resync_forms_with_lua.click;

    if entries <> nil then
      mainform.addresslist.load_table_xml_from_node(entries);

    if codes <> nil then
    begin
      for i := 0 to codes.ChildNodes.Count - 1 do
      begin
        code_entry := codes.ChildNodes[i];

        if code_entry.NodeName = 'CodeEntry' then
        begin
          is_code_list_group_header := False;
          entry_color := clWindowText;

          if (code_entry.Attributes <> nil) then
          begin
            if (code_entry.Attributes.GetNamedItem('GroupHeader') <> nil) then
              is_code_list_group_header := code_entry.Attributes.GetNamedItem('GroupHeader').TextContent = '1';
            if (code_entry.Attributes.GetNamedItem('Color') <> nil) then
              entry_color := StrToInt('$' + code_entry.Attributes.GetNamedItem('Color').TextContent);

            if (entry_color = Graphics.clWindowText) or
              (entry_color = Graphics.clDefault) then
              entry_color := clWindowtext;
          end;

          tempnode := code_entry.FindNode('Description');
          if tempnode <> nil then
            tempdescription := tempnode.TextContent
          else
            tempdescription := '...';

          if not is_code_list_group_header then
          begin
            tempnode := code_entry.FindNode('AddressString');
            if tempnode <> nil then
              tempsymbolname := tempnode.TextContent
            else
              tempsymbolname := '';

            tempaddress := 0;
            tempnode := code_entry.FindNode('Address');
            if tempnode <> nil then
            begin
              try
                tempaddress := str_to_q_word_ex('$' + tempnode.TextContent);
              except
              end;
            end;

            tempnode := code_entry.FindNode('ModuleName');
            if tempnode <> nil then
              tempmodulename := tempnode.TextContent
            else
              tempmodulename := '';

            tempoffset := 0;
            tempnode := code_entry.FindNode('ModuleNameOffset');
            if tempnode <> nil then
            begin
              try
                tempoffset := StrToInt('$' + tempnode.TextContent);
              except

              end;
            end;

            tempnode := code_entry.FindNode('Before');
            if tempnode <> nil then
            begin
              setlength(tempbefore, tempnode.ChildNodes.Count);
              for j := 0 to tempnode.ChildNodes.Count - 1 do
              begin
                try
                  tempbefore[j] := StrToInt('$' + tempnode.ChildNodes[j].TextContent);
                except

                end;
              end;
            end else
              setlength(tempbefore, 0);

            tempnode := code_entry.FindNode('Actual');
            if tempnode <> nil then
            begin
              setlength(tempactual, tempnode.ChildNodes.Count);
              for j := 0 to tempnode.ChildNodes.Count - 1 do
              begin
                try
                  tempactual[j] := StrToInt('$' + tempnode.ChildNodes[j].TextContent);
                except

                end;
              end;
            end else
              setlength(tempactual, 0);

            tempnode := code_entry.FindNode('After');
            if tempnode <> nil then
            begin
              setlength(tempafter, tempnode.ChildNodes.Count);
              for j := 0 to tempnode.ChildNodes.Count - 1 do
              begin
                try
                  tempafter[j] := StrToInt('$' + tempnode.ChildNodes[j].TextContent);
                except

                end;
              end;
            end else
              setlength(tempafter, 0);
          end;

          with advanced_options do
          begin
            cle := t_code_list_entry.Create;
            cle.color := entry_color;

            if not is_code_list_group_header then
            begin
              cle.code := t_advanced_options_code_record.Create;

              setlength(cle.code.before, length(tempbefore));
              for j := 0 to length(tempbefore) - 1 do
                cle.code.before[j] := tempbefore[j];

              setlength(cle.code.actualopcode, length(tempactual));
              for j := 0 to length(tempactual) - 1 do
                cle.code.actualopcode[j] := tempactual[j];

              setlength(cle.code.after, length(tempafter));
              for j := 0 to length(tempafter) - 1 do
                cle.code.after[j] := tempafter[j];

              if tempsymbolname <> '' then
                cle.code.symbolname := tempsymbolname
              else
              begin
                if tempmodulename = '' then
                  cle.code.symbolname := inttohex(tempaddress, 8)
                else
                  cle.code.symbolname := tempmodulename + '+' + inttohex(tempoffset, 1);
              end;
            end;

            li := lv_codelist.Items.Add;
            li.Data := cle;
            if is_code_list_group_header then
              li.Caption := tempdescription
            else
            begin
              li.Caption := cle.code.symbolname;
              li.SubItems.Add(tempdescription);
            end;
          end;

        end;
      end;
    end;

    if symbols <> nil then
    begin
      for i := 0 to symbols.ChildNodes.Count - 1 do
      begin
        symbol_entry := symbols.ChildNodes[i];
        if symbol_entry.NodeName = 'SymbolEntry' then
        begin
          tempnode := symbol_entry.FindNode('Name');
          if tempnode <> nil then
            symbolname := tempnode.TextContent
          else
            symbolname := '...';

          tempnode := symbol_entry.FindNode('Address');
          if tempnode <> nil then
          begin
            try
              symhandler.delete_userdefined_symbol(symbolname);
              symhandler.add_userdefined_symbol(tempnode.TextContent, symbolname);
            except

            end;
          end;

        end;
      end;
    end;

    if Structures <> nil then
    begin
      svstring := TDOMElement(structures).GetAttribute('StructVersion');
      if svstring = '' then
        sv := 1
      else
        sv := StrToInt(svstring);

      for i := 0 to Structures.ChildNodes.Count - 1 do
      begin
        Structure := Structures.ChildNodes[i];
        if sv >= 2 then
          tempstruct := t_dissected_struct.create_from_xml_node(structure)
        else
          tempstruct := t_dissected_struct.create_from_outdated_xml_node(structure);

        tempstruct.add_to_global_struct_list;
      end;

      for i := 0 to dissected_structs.Count - 1 do
        t_dissected_struct(dissected_structs[i]).fill_delay_loaded_childstructs;
    end;

    if d_comments <> nil then
      dassemblercomments.load_from_xml_node(d_comments);

    Commentsunit.Comments.Memo1.Clear;
    if comments <> nil then
    begin
      s := '';
      for i := 1 to length(comments.textcontent) do
      begin
        if not (comments.textcontent[i] in [#13, #10]) then
          s := s + comments.textcontent[i]
        else
        begin
          if s <> '' then
          begin

            Commentsunit.Comments.Memo1.Lines.add(s);
            s := '';
          end;
        end;
      end;
      if s <> '' then
        Commentsunit.Comments.Memo1.Lines.add(s);
    end;

    mainform.frmLuaTableScript.TabCount := 1;
    mainform.frmLuaTableScript.assemblescreen.Text := '';

    combined_lua_script := TStringList.Create;

    if luaScript <> nil then
    begin
      if luascript.HasChildNodes then
      begin
        i := 0;
        luascriptentry := luascript.FirstChild;
        while luascriptentry <> nil do
        begin
          if luascriptentry.NodeName = 'LuaScriptEntry' then
          begin
            uses_script_entries := True;
            mainform.frmLuaTableScript.TabCount := i + 1;
            mainForm.frmLuaTableScript.tab_script[i] := ansitoutf8(luascriptentry.TextContent);

            if (luascriptentry.Attributes.GetNamedItem('Name') <> nil) then
            begin
              s := luascriptentry.Attributes.GetNamedItem('Name').TextContent;
              mainForm.frmLuaTableScript.tablist.TabText[i] := s;
            end;

            if mainForm.frmLuaTableScript.tab_script[i] <> '' then
              has_lua_script := True;

            combined_lua_script.Add('---------- : ' + mainForm.frmLuaTableScript.tablist.TabText[i] +
              ' : --------');
            combined_lua_script.AddText(mainForm.frmLuaTableScript.tab_script[i]);
            combined_lua_script.Add('');
            combined_lua_script.Add('');

            Inc(i);
          end;

          luascriptentry := luascriptentry.NextSibling;
        end;
      end;

      if not uses_script_entries then
      begin
        mainform.frmLuaTableScript.assemblescreen.Text := ansitoutf8(luascript.TextContent);
        if mainform.frmLuaTableScript.assemblescreen.Text <> '' then
          has_lua_script := True;

        combined_lua_script.AddText(mainform.frmLuaTableScript.assemblescreen.Text);
      end;
    end;

    if has_lua_script then
    begin
      if (not is_trainer) and (iscetrainer = 0) then
      begin
        reg := TRegistry.Create;
        try
          Reg.RootKey := HKEY_CURRENT_USER;

          if Reg.OpenKey('\Software\' + strDebloatEngine, False) then
          begin
            if reg.ValueExists('LuaScriptAction') then
              i := reg.ReadInteger('LuaScriptAction')
            else
              i := 1;

            case i of
              0: r := mrYes;
              1, 2:
              begin
                if (i = 1) and signed then r := mrYes
                else
                begin
                  ask := tfrm_lua_script_question.Create(application);
                  ask.script.Lines.Text := combined_lua_script.Text;
                  ask.lua_script_action := i;
                  r := ask.showmodal;

                  reg.WriteInteger('LuaScriptAction', ask.lua_script_action);

                  ask.Free;
                end;
              end;

              3: r := mrNo;
            end;
          end;

        finally
          reg.Free;
        end;

      end
      else
        r := mrYes;

      if r = mrYes then
      begin
        try
          for i := 0 to mainform.frmLuaTableScript.TabCount - 1 do
          begin
            if mainform.frmLuaTableScript.TabCount > 1 then
              current_lua_script := mainform.frmLuaTableScript.tablist.TabText[i];

            lua_do_script(mainform.frmLuaTableScript.tab_script[i]);
          end;
        except
          on e: Exception do
          begin

            if is_trainer then
            begin
              MessageDlg(rs_invalid_lua_for_trainer, mtError, [mbOK], 0);
              Application.Terminate;
              exit;

            end
            else
            begin
              if mainform.frmLuaTableScript.TabCount > 1 then
                MessageDlg(Format(rs_error_executing_this_table_s_lua_script_entry,
                  [current_lua_script, e.message]), mtError, [mbOK], 0)
              else
                MessageDlg(Format(rs_error_executing_this_table_s_lua_script, [e.message]),
                  mtError, [mbOK], 0);
            end;

          end;
        end;
      end;

    end;

    combined_lua_script.Free;

    mainform.lbl_signed.Anchors := [];
    mainform.lbl_signed.AnchorSideTop.control := mainform.Panel4;
    mainform.lbl_signed.AnchorSideTop.side := asrCenter;
    mainform.lbl_signed.AnchorSideLeft.control := mainform.Panel4;
    mainform.lbl_signed.AnchorSideLeft.Side := asrCenter;
    mainform.lbl_signed.Anchors := [akTop, akLeft];

    if signed then
    begin
      mainform.lbl_signed.Caption := signedstring;
      mainform.lbl_signed.Visible := True;

      if image <> nil then
      begin
        if MainForm.imgSignature = nil then
          MainForm.imgSignature := TImage.Create(mainform);

        MainForm.imgSignature.Name := 'imgSignature';
        MainForm.imgSignature.AutoSize := True;
        MainForm.imgSignature.Anchors := [];

        MainForm.imgSignature.Parent := MainForm.panel4;

        case imagepos of
          1:
          begin

            MainForm.imgSignature.AnchorSideTop.Control := mainform.panel4;
            MainForm.imgSignature.AnchorSideTop.Side := asrCenter;
            MainForm.imgSignature.AnchorSideLeft.Control := mainform.panel4;
            MainForm.imgSignature.AnchorSideLeft.Side := asrCenter;
            MainForm.imgSignature.Anchors := [akTop, akLeft];
          end;

          2:
          begin

            MainForm.imgSignature.AnchorSideTop.Control := mainform.panel4;
            MainForm.imgSignature.AnchorSideTop.Side := asrTop;
            MainForm.imgSignature.AnchorSideLeft.Control := mainform.panel4;
            MainForm.imgSignature.AnchorSideLeft.Side := asrCenter;
            MainForm.imgSignature.Anchors := [akTop, akLeft];

            mainform.lbl_signed.Anchors := [];
            mainform.lbl_signed.AnchorSideTop.control := MainForm.imgSignature;
            mainform.lbl_signed.AnchorSideTop.side := asrBottom;
            mainform.lbl_signed.Anchors := [akTop, akLeft];
          end;

          3:
          begin

            mainform.lbl_signed.Anchors := [];
            mainform.lbl_signed.AnchorSideTop.control := MainForm.panel4;
            mainform.lbl_signed.AnchorSideTop.side := asrTop;
            mainform.lbl_signed.Anchors := [akTop, akLeft];

            MainForm.imgSignature.AnchorSideTop.Control := mainform.lbl_signed;
            MainForm.imgSignature.AnchorSideTop.Side := asrBottom;
            MainForm.imgSignature.AnchorSideLeft.Control := mainform.lbl_signed;
            MainForm.imgSignature.AnchorSideLeft.Side := asrCenter;
            MainForm.imgSignature.Anchors := [akTop, akLeft];
          end;

          4:
          begin

            MainForm.imgSignature.AnchorSideTop.Control := mainform.panel4;
            MainForm.imgSignature.AnchorSideTop.Side := asrCenter;
            MainForm.imgSignature.AnchorSideRight.Control := mainform.lbl_signed;
            MainForm.imgSignature.AnchorSideRight.Side := asrLeft;
            MainForm.imgSignature.Anchors := [akTop, akRight];
          end;

          5:
          begin

            MainForm.imgSignature.AnchorSideTop.Control := mainform.panel4;
            MainForm.imgSignature.AnchorSideTop.Side := asrCenter;
            MainForm.imgSignature.AnchorSideLeft.Control := mainform.lbl_signed;
            MainForm.imgSignature.AnchorSideLeft.Side := asrRight;
            MainForm.imgSignature.Anchors := [akTop, akLeft];
          end;

          6:
          begin

            MainForm.imgSignature.AnchorSideTop.Control := mainform.panel4;
            MainForm.imgSignature.AnchorSideTop.Side := asrTop;
            MainForm.imgSignature.AnchorSideLeft.Control := mainform.panel4;
            MainForm.imgSignature.AnchorSideLeft.Side := asrCenter;
            MainForm.imgSignature.Anchors := [akTop, akLeft];

            MainForm.imgSignature.Hint := signedstring;
            MainForm.imgSignature.ShowHint := True;

            mainform.lbl_signed.Visible := False;
          end;

          7:
          begin

            MainForm.imgSignature.Visible := False;

            if imagehint = nil then
              imagehint := t_image_hint.Create;

            if sigimage = nil then
              sigimage := tpicture.Create;

            sigimage.Assign(image);

            mainform.lbl_signed.OnShowHint := imagehint.signature_show_hint;
            mainform.lbl_signed.Hint := 'Do not look at this, it''s ugly';
            mainform.lbl_signed.ShowHint := True;

          end;

        end;

        MainForm.imgSignature.Picture.Assign(image);

        FreeAndNil(image);

        mainform.lbl_signed.BringToFront;

      end
      else
      begin
        if MainForm.imgSignature <> nil then
          FreeAndNil(MainForm.imgSignature);
      end;
    end
    else
    begin
      mainform.lbl_signed.Visible := False;
      if mainform.imgSignature <> nil then
        FreeAndNil(mainform.imgSignature);
    end;

  finally
    lua_do_script('tableIsLoading=false');

    LUA_functioncall('onTableLoad', [False]);

    if image <> nil then
      FreeAndNil(image);
  end;

end;

procedure save_cem(Filename: string; address: ptrUint; size: dword);
var
  memfile: TFilestream;
  buf: pointer;
  temp: ptruint;
  a: qword;
begin
  memfile := Tfilestream.Create(filename, fmCreate);
  buf := nil;
  try
    getmem(buf, size);
    if readprocessmemory(processhandle, pointer(address), buf, size, temp) then
    begin
      memfile.WriteBuffer(PChar('DEBLOATENGINE')^, 11);
      temp := 2;
      memfile.WriteBuffer(temp, 4);
      a := address;
      memfile.WriteBuffer(a, 8);
      memfile.WriteBuffer(buf^, size);
    end else
      messagedlg(Format(rs_the_region_at_was_partially_or_completly_unreadable, [IntToHex(address, 8)]),
        mtError, [mbOK], 0);
  finally
    FreeAndNil(memfile);
    freememandnil(buf);
  end;
end;

procedure load_cem(filename: string);
var
  memfile: TFilestream;
  check: pchar;
  mem: pointer;
  temp: dword;
  size: dword;
begin
  check := nil;
  try
    memfile := Tfilestream.Create(filename, fmopenread);
    getmem(check, 12);
    memfile.ReadBuffer(check^, 11);
    check[11] := #0;
    if check = 'DEBLOATENGINE' then
    begin
      memfile.ReadBuffer(temp, 4);
      if temp <> 1 then raise Exception.Create(
          Format(rs_the_version_of_is_incompatible_with_this_ce_version, [filename]));
      memfile.ReadBuffer(temp, 4);

      size := memfile.Size - memfile.Position;
      getmem(mem, size);
      memfile.ReadBuffer(mem^, size);

      RewriteCode(processhandle, temp, mem, size);
    end else
      raise Exception.Create(Format(rs_doesn_t_contain_needed_information_where_to_place_the_memor,
        [filename]));
  finally
    freememandnil(check);
    FreeAndNil(memfile);

  end;
end;

procedure load_ct(filename: string; merge: boolean);
var
  ctfile: TFilestream = nil;
  x: pchar = nil;
  doc: TXMLDocument = nil;
  unprotectedstream: TMemorystream = nil;

  isProtected: boolean;
begin
  x := nil;
  isProtected := False;
  unprotectedstream := nil;
  ctfile := nil;
  doc := nil;
  ctfile := Tfilestream.Create(filename, fmopenread or fmsharedenynone);

  mainform.addresslist.Items.BeginUpdate;
  try
    getmem(x, 12);
    ctfile.ReadBuffer(x^, 11);
    x[11] := #0;
    FreeAndNil(ctfile);

    if uppercase(copy(x, 1, 5)) <> '<?XML' then
    begin

      if X = 'DEBLOATENGINE' then
      begin
        doc := convert_cheat_table_to_xml(filename);
      end
      else
      begin

        iscetrainer := 1;
        isProtected := True;
        unprotectedstream := tmemorystream.Create;

        unprotecttrainer(filename, unprotectedstream);
        unprotectedstream.Position := 0;

        ReadXMLFile(doc, unprotectedstream);
      end;
    end;

    try
      if doc = nil then
        ReadXMLFile(doc, filename);

      LoadXML(doc, merge, uppercase(extractfileext(utf8tosys(filename))) = '.CETRAINER');
      if isProtected then
        mainform.isProtected := True;
    except
      on e: Exception do
        raise Exception.Create(rs_this_is_not_a_valid_cheat_table + ' (' + e.message + ')');
    end;

  finally
    if x <> nil then
    begin
      freememandnil(x);

    end;

    if ctfile <> nil then
      FreeAndNil(ctfile);

    if doc <> nil then
      FreeAndNil(doc);

    if unprotectedstream <> nil then
      FreeAndNil(unprotectedstream);

    mainform.addresslist.Items.EndUpdate;
  end;
end;

procedure load_table(Filename: string; merge: boolean);
var
  i: integer;
  Extension: string;
  doc: TXMLDocument;
  workdir: string;
begin
  if mainform.addresslist = nil then exit;

  if not fileexists(filename) then
    filename := UTF8ToSys(filename);

  SetCurrentDir(ExtractFilePath(filename));
  Extension := uppercase(extractfileext(filename));

  if not merge then
  begin

    advanced_options.Clear;
    mainform.addresslist.Clear;
    Comments.Memo1.Text := '';
  end;

  if Extension = '.CETRAINER' then load_ct(filename, False)
  else
  if Extension = '.CT' then load_ct(filename, merge)
  else
  if Extension = '.XML' then
  begin
    try
      ReadXMLFile(doc, filename);
    except
      raise Exception.Create(rs_this_is_not_a_valid_xml_file);
    end;
    LoadXML(doc, merge);
    doc.Free;
  end else
    raise Exception.Create(rs_unknown_extention);

  mainform.editedsincelastsave := False;

  if (comments.memo1.Lines.Count > 0) then
    mainform.comment_button.font.style := mainform.comment_button.font.style + [fsBold]
  else
    mainform.comment_button.font.style := mainform.comment_button.font.style - [fsBold];

  try
    mainform.autoattachcheck;
  except
  end;
end;

procedure save_xml(doc: TXMLDocument; dont_deactivate_designer_forms: boolean = False;
  skipsign: boolean = False);
var
  cheat_table: TDOMElement;
  Files, Forms, Entries, Symbols, Structures, Comment, luascript, luascriptentry,
  d_comments: TDOMNode;
  code_records, code_record, symbol_record: TDOMNode;
  CodeBytes: TDOMNode;

  i, j: integer;

  sl: TStringList;
  extradata: ^tuds_enum;

  a: TDOMAttr;
begin
  cheat_table := TDOMElement(doc.AppendChild(TDOMNode(doc.CreateElement('CheatTable'))));
  TDOMElement(cheat_table).SetAttribute('DebloatEngineTableVersion', IntToStr(
    current_table_version));

  if mainform.LuaForms.Count > 0 then
  begin
    Forms := cheat_table.AppendChild(doc.CreateElement('Forms'));
    for i := 0 to mainform.LuaForms.Count - 1 do
      if not tce_form(mainform.LuaForms[i]).do_not_save_in_table then
        tce_form(mainform.LuaForms[i]).savetoxml(Forms, dont_deactivate_designer_forms);
  end;

  if mainform.lua_files.Count > 0 then
  begin
    Files := cheat_table.AppendChild(doc.CreateElement('Files'));
    for i := 0 to mainform.lua_files.Count - 1 do
      mainform.lua_files[i].savetoxml(files);
  end;

  entries := cheat_table.AppendChild(doc.CreateElement('CheatEntries'));

  mainform.addresslist.save_table_xml_to_node(entries);

  if advanced_options.Count > 0 then
  begin
    code_records := cheat_table.AppendChild(doc.CreateElement('CheatCodes'));

    for i := 0 to advanced_options.Count - 1 do
    begin
      code_record := code_records.AppendChild(doc.CreateElement('CodeEntry'));

      if (t_code_list_entry(advanced_options.lv_codelist.Items[i].Data).color <> clWindowtext) and
        (t_code_list_entry(advanced_options.lv_codelist.Items[i].Data).color <>
        Graphics.clDefault) then
      begin
        a := doc.CreateAttribute('Color');
        a.TextContent := inttohex(t_code_list_entry(
          advanced_options.lv_codelist.Items[i].Data).color, 8);
        code_record.Attributes.SetNamedItem(a);
      end;

      if advanced_options.code[i] = nil then
      begin
        a := doc.CreateAttribute('GroupHeader');
        a.TextContent := '1';
        code_record.Attributes.SetNamedItem(a);

        code_record.AppendChild(doc.CreateElement('Description')).TextContent :=
          advanced_options.lv_codelist.Items[i].Caption;
      end
      else
      begin
        code_record.AppendChild(doc.CreateElement('Description')).TextContent :=
          advanced_options.lv_codelist.Items[i].SubItems[0];
        code_record.AppendChild(doc.CreateElement('AddressString')).TextContent :=
          advanced_options.code[i].symbolname;

        CodeBytes := code_record.AppendChild(doc.CreateElement('Before'));
        for j := 0 to length(advanced_options.code[i].before) - 1 do
          CodeBytes.AppendChild(doc.CreateElement('Byte')).TextContent :=
            inttohex(advanced_options.code[i].before[j], 2);

        CodeBytes := code_record.AppendChild(doc.CreateElement('Actual'));
        for j := 0 to length(advanced_options.code[i].actualopcode) - 1 do
          CodeBytes.AppendChild(doc.CreateElement('Byte')).TextContent :=
            inttohex(advanced_options.code[i].actualopcode[j], 2);

        CodeBytes := code_record.AppendChild(doc.CreateElement('After'));
        for j := 0 to length(advanced_options.code[i].after) - 1 do
          CodeBytes.AppendChild(doc.CreateElement('Byte')).TextContent :=
            inttohex(advanced_options.code[i].after[j], 2);
      end;
    end;
  end;

  sl := TStringList.Create;
  try
    symbols := cheat_table.AppendChild(doc.CreateElement('UserdefinedSymbols'));
    symhandler.enumerate_userdefined_symbols(sl);
    if sl.Count > 0 then
    begin
      for i := 0 to sl.Count - 1 do
      begin
        extradata := pointer(sl.Objects[i]);
        if not extradata.do_not_save then
        begin
          symbol_record := symbols.AppendChild(doc.CreateElement('SymbolEntry'));
          symbol_record.AppendChild(doc.CreateElement('Name')).TextContent := sl[i];
          symbol_record.AppendChild(doc.CreateElement('Address')).TextContent :=
            extradata.addressstring;
        end;
      end;
    end;
  finally
    sl.Free;
  end;

  if dissected_structs.Count > 0 then
  begin
    Structures := cheat_table.AppendChild(doc.CreateElement('Structures'));
    TDOMElement(Structures).SetAttribute('StructVersion', IntToStr(structureversion));
    for i := 0 to dissected_structs.Count - 1 do
      t_dissected_struct(dissected_structs[i]).write_to_xml_node(Structures);
  end;

  if comments.memo1.Lines.Count > 0 then
  begin
    comment := cheat_table.AppendChild(doc.CreateElement('Comments'));
    comment.TextContent := comments.Memo1.Text;
  end;

  if mainform.frmLuaTableScript.assemblescreen.Lines.Count > 0 then
  begin
    luascript := cheat_table.AppendChild(doc.CreateElement('LuaScript'));

    if mainform.frmLuaTableScript.TabCount = 1 then
      luascript.TextContent := Utf8ToAnsi(mainform.frmLuaTableScript.assemblescreen.Text)
    else
    begin

      for i := 0 to mainform.frmLuaTableScript.TabCount - 1 do
      begin
        luascriptentry := luascript.AppendChild(doc.CreateElement('LuaScriptEntry'));

        TDOMElement(luascriptentry).SetAttribute('Name',
          mainform.frmLuaTableScript.tablist.TabText[i]);
        luascriptentry.TextContent := Utf8ToAnsi(mainform.frmLuaTableScript.tab_script[i]);
      end;
    end;

    mainform.frmLuaTableScript.assemblescreen.MarkTextAsSaved;
  end;

  if dassemblercomments.Count > 0 then
  begin
    d_comments := cheat_table.AppendChild(doc.CreateElement('DisassemblerComments'));
    dassemblercomments.save_to_xml_node(d_comments);
  end;

  {$ifdef windows}
  if (not skipsign) and can_sign_tables and form_settings.cb_always_sign_table.checked then
    sign_table(cheat_table);
  {$endif}

end;

procedure save_xml(Filename: string; dont_deactivate_designer_forms: boolean = False;
  skipsign: boolean = False);
var
  doc: TXMLDocument;
begin
  doc := TXMLDocument.Create;
  save_xml(doc, dont_deactivate_designer_forms, skipsign);
  WriteXMLFile(doc, filename);
  doc.Free;
end;

procedure save_table(Filename: string; protect: boolean = False;
  dont_deactivate_designer_forms: boolean = True);
begin
  try
    if Uppercase(utf8tosys(extractfileext(filename))) <> '.EXE' then
    begin
      if protect and (Uppercase(utf8tosys(extractfileext(filename))) <> '.CETRAINER') then
        raise Exception.Create(rs_you_can_only_protect_a_file_if_it_has_an_cetrainer_extension);

      if protect and (MainForm.LuaForms.Count = 0) and
        (mainform.frmLuaTableScript.assemblescreen.Text = '') then
        if MessageDlg(rs_ask_if_stupid, mtWarning, [mbYes, mbNo], 0) <> mrYes then exit;

      save_xml(utf8tosys(filename), dont_deactivate_designer_forms);
      if protect then
        protecttrainer(utf8tosys(filename));
    end
    else
    begin

      {$ifdef windows}

      if (MainForm.LuaForms.Count=0) and (mainform.frmLuaTableScript.assemblescreen.Text='') then
        if MessageDlg(rs_ask_if_stupid, mtWarning, [mbyes, mbno], 0)<>mryes
 then exit;

      if frm_exe_trainer_generator=nil then
        frm_exe_trainer_generator:=tfrm_exe_trainer_generator.create(application);

      frm_exe_trainer_generator.filename:=filename;
      frm_exe_trainer_generator.showmodal;
      {$else}
      raise Exception.Create('Not yet implemented');
      {$endif}
    end;
    mainform.editedsincelastsave := False;
  finally

  end;

end;

procedure unprotecttrainer(filename: string; stream: TStream);
var
  f: TMemorystream;
  m: pbytearray;
  p: pchar;

  i: integer;
  k: byte;

  d: Tdecompressionstream;

  b: pointer;
  size: integer;

  actually_read: integer;
begin
  f := tmemorystream.Create;
  f.loadfromfile(filename);

  m := f.Memory;

  for i := 2 to f.size - 1 do
    m[i] := m[i] xor m[i - 2];

  for i := f.Size - 2 downto 0 do
    m[i] := m[i] xor m[i + 1];

  k := $ce;
  for i := 0 to f.size - 1 do
  begin
    m[i] := m[i] xor k;
    Inc(k);
  end;

  getmem(p, 6);
  copymemory(p, m, 5);
  p[5] := #0;
  if p = 'CHEAT' then
  begin

    f.Position := 5;

    d := Tdecompressionstream.Create(f, True);

    i := d.Read(size, sizeof(size));
    if i = sizeof(size) then
    begin
      getmem(b, size);
      try
        i := d.Read(b^, size);
        if i > 0 then
        begin
          stream.Write(b^, i);
        end;
      finally
        freemem(b);
        b := nil;
      end;
    end;
  end
  else
  begin

    d := Tdecompressionstream.Create(f, True);

    size := 1024;
    getmem(b, size);
    try
      actually_read := 1024;
      while actually_read > 0 do
      begin
        actually_read := d.Read(b^, size);
        if actually_read > 0 then
          stream.Write(b^, actually_read);
      end;

    finally
      freememandnil(b);

    end;
  end;

  if d <> nil then
    FreeAndNil(d);

  if f <> nil then
    FreeAndNil(f);
end;

procedure protecttrainer(filename: string);
var
  f, f2: tmemorystream;
  m: PByteArray;
  i: integer;
  k: byte;
  c: Tcompressionstream;
  s: string;
begin
  if Uppercase(extractfileext(filename)) <> '.CETRAINER' then
    raise Exception.Create(rs_error_saving);

  f := tmemorystream.Create;
  f.LoadFromFile(filename);
  f2 := tmemorystream.Create;

  s := 'CHEAT';
  f2.Write(s[1], 5);

  c := Tcompressionstream.Create(clmax, f2, True);

  i := f.size;
  c.Write(i, sizeof(i));
  c.Write(f.Memory^, f.size);
  FreeAndNil(c);
  FreeAndNil(f);

  k := $ce;
  m := f2.Memory;

  for i := 0 to f2.Size - 1 do
  begin
    m[i] := (m[i] xor k);
    Inc(k);
  end;

  for i := 0 to f2.Size - 2 do
    m[i] := m[i] xor m[i + 1];

  for i := f2.Size - 1 downto 2 do
    m[i] := m[i] xor m[i - 2];

  f2.SaveToFile(filename);

  FreeAndNil(f2);
end;

end.
