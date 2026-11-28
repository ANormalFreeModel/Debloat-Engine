unit disassemblerviewlinesunit;

{$MODE Delphi}

interface

uses Math, LCLIntf, SysUtils, Classes, ComCtrls, Graphics, CEFuncProc, disassembler,
  CEDebugger, debughelper, symbolhandler, plugin,
  disassemblerComments, SymbolListHandler, ProcessHandlerUnit, tcclib, SynHighlighterCpp
  {$ifdef USELAZFREETYPE}
     ,LazFreeTypeIntfDrawer, EasyLazFreeType
  {$endif}, betterControls;

type
  t_disassembler_view_colors_state = (cs_undefined = -1, cs_normal = 0, cs_highlighted = 1,
    cs_secondary_highlighted = 2, cs_breakpoint = 3, cs_highlightedbreakpoint = 4,
    cs_secondary_highlightedbreakpoint = 5, cs_ultimap = 6, cs_highlighted_ultimap = 7,
    cs_secondary_highlighted_ultimap = 8);
  t_disassembler_view_colors = array [cs_normal..cs_secondary_highlighted_ultimap] of record
    backgroundcolor: TColor;
    normalcolor: TColor;
    registercolor: TColor;
    symbolcolor: TColor;
    hexcolor: TColor;
    end;

  p_disassembler_view_colors = ^t_disassembler_view_colors;

  t_disassembler_line = class
  private
    fowner: TObject;
    fbitmap: tbitmap;
    fCanvas: TCanvas;
    fHeaders: THeaderSections;
    ftop: integer;
    fheight: integer;
    fDefaultHeight: integer;
    f_instruction_center: integer;

    isselected: boolean;

    faddress: ptrUint;
    fdescription: string;
    fdisassembled: string;

    fis_jump: boolean;
    fjumpcolor: TColor;
    f_jumps_to: ptrUint;
    fcolors: p_disassembler_view_colors;

    addressstring: string;
    bytestring: string;
    opcode_string: string;
    special_string: string;
    specialstrings: TStringList;
    customheaderstrings: TStringList;
    parameterstring: string;
    referencedbylineheight: integer;
    boldheight: integer;
    textheight: integer;

    refferenced_by_start: integer;

    sourcecodestart: integer;
    sourcecodestop: integer;

    isbp, isultimap: boolean;
    focused: boolean;

    {$ifdef USELAZFREETYPE}
    drawer: TIntfFreeTypeDrawer;
    ftfont,ft_fontb: TFreeTypeFont;
    {$endif}

    function truncatestring(s: string; maxwidth: integer;
      has_special_chars: boolean = False): string;
    procedure build_referenced_by_string(sl: TStringList);
    function draw_text_rect_with_color(const ARect: TRect; X, Y: integer;
      const Text: string): integer;
    procedure render_c_code_line(x, y: integer; Text: string);
  public

    property instruction_center: integer read f_instruction_center;
    function is_jump_or_call(var addressitjumpsto: ptrUint): boolean;
    function get_referenced_by_address(y: integer): ptruint;
    function get_source_code(y: integer): p_line_number_info;
    function getHeight: integer;
    function getTop: integer;
    property description: string read fdescription;
    property disassembled: string read fdisassembled;
    procedure renderLine(var address: ptrUint; linestart: integer; selected: boolean = False;
      focused: boolean = False; space_above_lines: integer = 0; space_below_lines: integer = 0);
    procedure draw_jumpline_to(yposition: integer; offset: integer; showendtriangle: boolean = True);
    procedure handledisassemblerplugins(address_string_pointer: pointer;
      bytestringpointer: pointer; opcodestringpointer: pointer; specialstringpointer: pointer;
      textcolor: PColor);
    constructor Create(owner: TObject; bitmap: TBitmap; headersections: THeaderSections;
      colors: p_disassembler_view_colors);
    destructor Destroy; override;

  published

    property Height: integer read fheight;
    property top: integer read fTop;
    property defaultHeight: integer read fDefaultHeight;
    property Address: ptrUint read faddress;
    property Owner: TObject read fowner;

  end;

implementation

uses
  MemoryBrowserFormUnit, DissectCodeThread, debuggertypedefinitions,
  dissectcodeunit, disassemblerviewunit, frmUltimap2Unit, frmcodefilterunit,
  BreakpointTypeDef, vmxfunctions, globals, sourcecodehandler, SynHighlighterAA;

resourcestring
  rs_un = '(Unconditional)';
  rs_con = '(Conditional)';
  rs_call = '(Call)';
  rs_memory = '(Code/Data)';

  rs_invalid_disassembly = 'Invalid disassembly';

var
  chighlighter: TSynCppSyn;

procedure t_disassembler_line.draw_jumpline_to(yposition: integer; offset: integer;
  showendtriangle: boolean = True);
var
  oldpenstyle: Tpenstyle;
  oldpenwidth: integer;
  oldpencolor, oldbrushcolor: TColor;
  jl_thickness: integer;

  triangleheight: integer;
begin
  jl_thickness := t_disassemblerview(owner).jl_thickness;

  oldpenstyle := fCanvas.Pen.Style;
  oldpenwidth := fcanvas.pen.Width;
  oldpencolor := fCanvas.Pen.color;
  oldbrushcolor := fCanvas.Brush.color;

  fCanvas.Pen.Color := fjumpcolor;
  fCanvas.Pen.Style := psDot;
  fcanvas.Pen.Width := jl_thickness;

  fCanvas.PenPos := point(fHeaders.items[2].Left, instruction_center);
  fCanvas.LineTo(fHeaders.items[2].Left - offset, instruction_center);
  fCanvas.LineTo(fHeaders.items[2].Left - offset, yposition);
  fCanvas.LineTo(fHeaders.items[2].Left, yposition);

  fCanvas.Pen.Style := oldpenstyle;
  if showendtriangle then
  begin
    triangleheight := defaultHeight div 4;

    fCanvas.Brush.Style := bsSolid;
    fCanvas.Brush.Color := fjumpcolor;
    fCanvas.Polygon([point(fheaders.items[2].Left - triangleheight, yposition - triangleheight),
      point(fheaders.items[2].Left, yposition), point(fheaders.items[2].Left -
      triangleheight, yposition + triangleheight)]);
  end;
  fCanvas.Brush.Color := oldbrushcolor;
  fCanvas.Pen.Color := oldpencolor;

end;

function t_disassembler_line.is_jump_or_call(var addressitjumpsto: ptrUint): boolean;
begin
  Result := fis_jump;
  if Result then
    addressitjumpsto := f_jumps_to;
end;

function t_disassembler_line.get_referenced_by_address(y: integer): ptruint;
var
  sl: TStringList;
  p: integer;
  a: string;
  i: integer;
begin
  Result := 0;
  sl := TStringList.Create;
  build_referenced_by_string(sl);
  if sl.Count > 0 then
  begin

    p := refferenced_by_start - top;
    for i := 0 to sl.Count - 1 do
    begin
      p := p + fcanvas.GetTextHeight(sl[i]);
      if p >= y then
      begin
        a := copy(sl[i], 1, pos('(', sl[i]) - 1);
        Result := StrToQWord('$' + a);
        exit;
      end;
    end;
  end;
  FreeAndNil(sl);
end;

function t_disassembler_line.get_source_code(y: integer): p_line_number_info;
var
  sci: t_source_code_info;
begin
  Result := nil;

  if (sourcecodestart <> sourcecodestop) and InRange(top + y, sourcecodestart, sourcecodestop) then
  begin
    sci := source_code_info_collection.get_source_code_info(fAddress);
    if sci <> nil then
    begin
      if sci.processID <> processid then
      begin
        sci.Free;
        exit(nil);
      end;

      Result := sci.getLineInfo(fAddress);
    end;
  end;

end;

function t_disassembler_line.truncatestring(s: string; maxwidth: integer;
  has_special_chars: boolean = False): string;
var
  dotsize: integer;
  charindexes: array of integer;
  original: string;
  i, j: integer;
  insidecommand: boolean;
begin
  setlength(charindexes, 0);
  if s = '' then exit(s);
  original := s;
  insidecommand := False;

  if has_special_chars then
  begin

    setlength(charindexes, length(s) + 1);
    j := 1;
    for i := 1 to length(original) do
    begin
      case original[i] of
        '{':
        begin
          insidecommand := True;
          continue;
        end;

        '}':
        begin
          if insidecommand then
          begin
            insidecommand := False;
            continue;
          end;
        end;
      end;

      if insidecommand then continue;

      s[j] := original[i];
      charindexes[j] := i;
      Inc(j);
    end;

    setlength(s, j - 1);
  end;

  if fCanvas.TextWidth(s) > maxwidth then
  begin
    dotsize := fCanvas.TextWidth('...');
    maxwidth := maxwidth - dotsize;
    if maxwidth <= 0 then
    begin
      Result := '';
      exit;
    end;

    while fCanvas.TextWidth(s) > maxwidth do
      s := copy(s, 1, length(s) - 1);

    if has_special_chars then
    begin
      i := charindexes[length(s)];
      Result := copy(original, 1, i) + '{U}...';
    end
    else
      Result := s + '...';
  end
  else
  begin
    if has_special_chars then
      Result := original
    else
      Result := s;
  end;
end;

procedure t_disassembler_line.build_referenced_by_string(sl: TStringList);
var
  addresses: tdissectarray;
  i: integer;
begin
  setlength(addresses, 0);

  if (dissectcode <> nil) and (dissectcode.done) then
  begin
    if dissectcode.check_address(address, addresses) then
    begin
      for i := 0 to length(addresses) - 1 do
      begin
        case addresses[i].jumptype of
          jt_unconditional:
            sl.Add(inttohex(addresses[i].address, 8) + utf8toansi(rs_un));

          jt_conditional:
            sl.Add(inttohex(addresses[i].address, 8) + utf8toansi(rs_con));

          jt_call:
            sl.Add(inttohex(addresses[i].address, 8) + utf8toansi(rs_call));

          jt_memory:
            sl.Add(inttohex(addresses[i].address, 8) + utf8toansi(rs_memory));
        end;
      end;
    end;
  end;
end;

procedure t_disassembler_line.renderLine(var address: ptrUint; linestart: integer;
  selected: boolean = False; focused: boolean = False; space_above_lines: integer = 0;
  space_below_lines: integer = 0);
var
  baseofsymbol: qword;
  symbolname: string;
  parameters, locations, Result: string;
  comment, header: string;
  refferencedby: string;
  refferencedbylinecount: integer;
  refferencedbyheight: integer;
  refferencedbystrings: TStringList;
  i, j: integer;

  paddressstring: pchar;
  pbytestring: pchar;
  popcodestring: pchar;
  pspecialstring: pchar;

  textcolor: TColor;

  bp: PBreakpoint;

  extra_line_render_above: TRasterImage;
  above_x, above_y: integer;

  extra_line_render_below: TRasterImage;
  below_x, below_y: integer;

  found: boolean;
  extra_symbol_data: t_extra_symbol_data;

  source_code_info: t_source_code_info;
  lni: p_line_number_info;
  sourcecode: TStringList = nil;
  sourcecodelineheight: integer;
  sourcecodeheight: integer;
  sourcecodeindentationstart: integer;

  iscurrentinstruction: boolean;

  PA: qword;
  BO: integer;
  b: byte;

  inactive: boolean;

  {$ifdef USELAZFREETYPE}
    w,h: single;
  {$endif}

  d: t_disassembler;

  header0left: integer;
begin

  d := t_disassemblerview(owner).current_disassembler;

  fcanvas.font.style := [];

  iscurrentinstruction := (memory_browser.context <> nil) and (memory_browser.contexthandler <> nil) and
    (memory_browser.contexthandler.instruction_pointer_register^.getValue(
    memory_browser.context) = address);

  self.focused := focused;

  ftop := linestart;
  faddress := address;

  if assigned(t_disassemblerview(fowner).on_extra_line_render) then
  begin
    above_x := -1000;
    above_y := -1000;
    extra_line_render_above := t_disassemblerview(fOwner).on_extra_line_render(self,
      faddress, True, selected, above_x, above_y);

    below_x := -1000;
    below_y := -1000;
    extra_line_render_below := t_disassemblerview(fOwner).on_extra_line_render(self,
      faddress, False, selected, below_x, below_y);
  end
  else
  begin
    extra_line_render_above := nil;
    extra_line_render_below := nil;
  end;

  isselected := selected;

  refferencedbystrings := nil;
  fheight := 0;
  baseofsymbol := 0;

  symbolname := symhandler.get_name_from_address(address, symhandler.showsymbols,
    symhandler.showmodules, symhandler.showsections, @baseofsymbol, @found, 8, False);
  if (faddress = baseofsymbol) and found then
  begin
    extra_symbol_data := symhandler.get_extra_data_from_symbol_at_address(address);
  end
  else
    extra_symbol_data := nil;

  if iscurrentinstruction then
    d.context := memory_browser.context
  else
    d.context := nil;

  fdisassembled := d.disassemble(address, fdescription);

  if t_disassemblerview(owner).use_relative_base then
    addressString := '+' + inttohex(d.LastDisassembleData.address - t_disassemblerview(
      owner).relative_base, 8)
  else
    addressstring := inttohex(d.LastDisassembleData.address, 8);

  bytestring := d.get_last_bytestring;
  opcode_string := d.LastDisassembleData.prefix + d.LastDisassembleData.opcode;

  parameterstring := d.LastDisassembleData.parameters + ' ';
  special_string := d.decode_last_parameters_to_string;

  if iscurrentinstruction and d.LastDisassembleData.isconditionaljump and
    d.LastDisassembleData.will_jump_according_to_context then
    parameterstring := parameterstring + '  ---> ';

  if dassemblercomments <> nil then
    comment := dassemblercomments.comments[d.LastDisassembleData.address]
  else
    comment := '';

  if comment <> '' then
  begin
    try
      special_string := format(comment, [special_string]);
    except
      special_string := comment;
    end;
  end;

  if symhandler.showsymbols or symhandler.showmodules then
  begin
    if t_disassemblerview(owner).use_relative_base then
      addressString := addressstring + ' (' + symbolname + ')'
    else
      addressString := symbolname;
  end
  else
    addressString := truncatestring(addressString, fHeaders.Items[0].Width - 2);

  if (processhandler.is_network) and (processhandler.system_architecture = arch_arm) then
  begin
    addressstring += ' ';
    bytestring += ' ';
    opcode_string += ' ';
  end;

  t_disassemblerview(owner).do_disassembler_view_line_override(address,
    addressstring, bytestring, opcode_string, parameterstring, special_string);

  specialstrings.Text := special_string;
  customheaderstrings.Text := dassemblercomments.comment_header[d.LastDisassembleData.address];

  bytestring := truncatestring(bytestring, fHeaders.Items[1].Width - 2, True);

  if boldheight = -1 then
  begin
    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (ft_fontb<>nil) then
    begin
      boldheight:=ceil(ft_fontb.TextHeight(fdisassembled));
    end
    else
    {$endif}
    begin
      fcanvas.Font.Style := [fsbold];
      boldheight := fcanvas.TextHeight(fdisassembled) + 1;
      fcanvas.Font.Style := [];
    end;
  end;

  fheight := fheight + boldheight + 1;
  fDefaultHeight := fHeight;

  for i := 1 to specialstrings.Count - 1 do
  begin
    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (ftfont<>nil) then
      inc(fHeight, ceil(ftfont.TextHeight(specialstrings[i])))
    else
    {$endif}
    Inc(fHeight, fcanvas.textHeight(specialstrings[i]));
  end;

  for i := 0 to customheaderstrings.Count - 1 do
  begin
    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (ftfont<>nil) then
      inc(fHeight, ceil(ftfont.TextHeight(customheaderstrings[i])))
    else
    {$endif}
    Inc(fheight, fCanvas.TextHeight(customheaderstrings[i]));
  end;

  Inc(fHeight, space_above_lines + space_below_lines);

  if extra_line_render_above <> nil then
  begin
    if above_y = -1000 then
      above_y := 0;

    if above_x = -1000 then
      above_x := (fHeaders.Items[fHeaders.Count - 1].Width div 2) -
        (extra_line_render_above.Width div 2);

    Inc(fheight, above_y);
    Inc(fHeight, extra_line_render_above.Height);
  end;

  if extra_line_render_below <> nil then
  begin
    if below_y = -1000 then
      below_y := 0;

    if below_x = -1000 then
      below_x := (fHeaders.Items[fHeaders.Count - 1].Width div 2) -
        (extra_line_render_below.Width div 2);

    Inc(fheight, below_y);
    Inc(fHeight, extra_line_render_above.Height);
  end;

  if (baseofsymbol > 0) and (faddress = baseofsymbol) then
  begin
    parameters := '';
    if textheight = -1 then
    begin
      {$ifdef USELAZFREETYPE}
      if (not use_original_rendering_system) and (ftfont<>nil) then
        textheight:=ceil(ftfont.TextHeight(symbolname))
      else
      {$endif}
      textheight := fcanvas.TextHeight(symbolname);
    end;

    fheight := Height + textheight + 1 + 10;

    if extra_symbol_data <> nil then
      fHeight := fHeight + textheight * extra_symbol_data.locals.Count;

  end;

  refferencedbylinecount := 0;

  if (dissectcode <> nil) and (dissectcode.done) then
  begin
    refferencedbystrings := TStringList.Create;
    build_referenced_by_string(refferencedbystrings);

    if refferencedbystrings.Count > 0 then
    begin
      if referencedbylineheight = -1 then
      begin
        {$ifdef USELAZFREETYPE}
        if (not use_original_rendering_system) and (ft_fontb<>nil) then
        begin
          referencedbylineheight:=ceil(ft_fontb.TextHeight('xxx'));
        end
        else
        {$endif}
        begin
          fcanvas.Font.Style := [fsBold];
          referencedbylineheight := fcanvas.textheight('xxx');
          fcanvas.Font.Style := [];
        end;
      end;

      refferencedbylinecount := refferencedbystrings.Count;
      refferencedbyheight := refferencedbylinecount * referencedbylineheight;
      fheight := Height + refferencedbyheight;
    end;
  end;

  lni := nil;
  if source_code_info_collection <> nil then
  begin
    source_code_info := source_code_info_collection.get_source_code_info(faddress);
    if source_code_info <> nil then
    begin
      lni := source_code_info.getLineInfo(faddress);
      if lni <> nil then
      begin
        sourcecode := TStringList.Create;
        sourcecode.Text := lni.sourcecode;

        {$ifdef USELAZFREETYPE}
        if (not use_original_rendering_system) and (ftfont<>nil) then
        begin
          sourcecodelineheight:=ceil(ftfont.TextHeight('xxx'));
          sourcecodeindentationstart:=ceil(ftfont.TextWidth(sourcecode[0]+' '));
        end
        else
        {$endif}
        begin
          fcanvas.Font.Style := [fsItalic];
          sourcecodelineheight := fcanvas.TextHeight('QjgPli');
          fcanvas.Font.Style := [];
          sourcecodeindentationstart := fcanvas.TextWidth(sourcecode[0] + ' ');
        end;

        sourcecodeheight := sourcecodelineheight * (sourcecode.Count - 1);

        fheight := Height + sourcecodeheight;
      end;
    end;
  end;

  fis_jump := d.LastDisassembleData.isjump;

  if fis_jump then
  begin
    fis_jump := cefuncproc.is_jump_or_call(faddress, f_jumps_to);

    if d.LastDisassembleData.iscall then
      fjumpcolor := t_disassemblerview(owner).jl_call_color
    else
    begin
      if d.LastDisassembleData.isconditionaljump then
        fjumpcolor := t_disassemblerview(owner).jl_conditional_jump_color
      else
        fjumpcolor := t_disassemblerview(owner).jl_un_conditional_jump_color;
    end;
  end;

  if debuggerthread <> nil then
    bp := debuggerthread.is_breakpoint(faddress, 0, True)
  else
    bp := nil;

  isbp := (bp <> nil) and (bp.breakpoint_trigger = bpt_execute) and
    (bp.active or (bp.breakpoint_method = bpm_exception)) and (not bp.markedfordeletion);
  isultimap := ((frm_ultimap2 <> nil) and frm_ultimap2.is_matching_address(faddress)) or
    ((frm_code_filter <> nil) and (frm_code_filter.is_breakpoint(faddress, b)));
  isultimap := isultimap or deengvm_isBreakpoint(faddress, PA, BO, b);

  if selected then
  begin
    if not isbp then
    begin

      if not focused then
      begin
        if isultimap then
        begin
          fcanvas.Brush.Color := fcolors^[cs_secondary_highlighted_ultimap].backgroundcolor;
          fcanvas.Font.Color := fcolors^[cs_secondary_highlighted_ultimap].normalcolor;
        end
        else
        begin
          fcanvas.Brush.Color := fcolors^[cs_secondary_highlighted].backgroundcolor;
          fcanvas.Font.Color := fcolors^[cs_secondary_highlighted].normalcolor;
        end;
      end
      else
      begin
        if isultimap then
        begin
          fcanvas.Brush.Color := fcolors^[cs_highlighted_ultimap].backgroundcolor;
          fcanvas.Font.Color := fcolors^[cs_highlighted_ultimap].normalcolor;
        end
        else
        begin
          fcanvas.Brush.Color := fcolors^[cs_highlighted].backgroundcolor;
          fcanvas.Font.Color := fcolors^[cs_highlighted].normalcolor;
        end;
      end;
    end
    else
    begin

      fcanvas.Brush.Color := fcolors^[cs_highlightedbreakpoint].backgroundcolor;
      fcanvas.Font.Color := fcolors^[cs_highlightedbreakpoint].normalcolor;
    end;
    fcanvas.Refresh;

  end
  else
  begin

    if isbp then
    begin
      fCanvas.Brush.Color := fcolors^[cs_breakpoint].backgroundcolor;
      fCanvas.font.Color := fcolors^[cs_breakpoint].normalcolor;
    end else
    begin
      if isultimap then
      begin
        fCanvas.Brush.Color := fcolors^[cs_ultimap].backgroundcolor;
        fCanvas.font.Color := fcolors^[cs_ultimap].normalcolor;
      end
      else
      begin
        fCanvas.Brush.Color := fcolors^[cs_normal].backgroundcolor;
        fCanvas.font.Color := fcolors^[cs_normal].normalcolor;
      end;

    end;

    fcanvas.Refresh;
  end;

  {$ifdef USELAZFREETYPE}
  if (not use_original_rendering_system) and (drawer<>nil) then
    drawer.FillRect(0,top,fbitmap.width,top+height,TColorToFPColor(colortorgb(fcanvas.Brush.Color)))
  else
  {$endif}
  fcanvas.FillRect(rect(0, top, fbitmap.Width, top + Height));

  Inc(linestart, space_above_lines);

  if extra_line_render_above <> nil then
  begin

    linestart := linestart + above_y;
    fcanvas.Draw(above_x, linestart, extra_line_render_above);
    linestart := linestart + extra_line_render_above.Height;
  end;

  if (baseofsymbol > 0) and (faddress = baseofsymbol) then
  begin

    parameters := '';
    Result := '';
    if extra_symbol_data <> nil then
    begin
      Result := extra_symbol_data.return;
      if Result <> '' then
        Result := Result + ' ';

      locations := '';
      parameters := '(';
      if extra_symbol_data.parameters.Count > 0 then
      begin
        for i := 0 to extra_symbol_data.parameters.Count - 1 do
        begin
          if i = 0 then
            parameters := parameters + extra_symbol_data.parameters[i].vtype + ' ' +
              extra_symbol_data.parameters[i].Name
          else
            parameters := parameters + ', ' + extra_symbol_data.parameters[i].vtype +
              ' ' + extra_symbol_data.parameters[i].Name;

          if i = 0 then
            locations := ' : ' + extra_symbol_data.parameters[i].Name + '=' +
              extra_symbol_data.parameters[i].position
          else
            locations := locations + ' - ' + extra_symbol_data.parameters[i].Name +
              '=' + extra_symbol_data.parameters[i].position;
        end;
      end
      else
        parameters := parameters + extra_symbol_data.simpleparameters;

      parameters := parameters + ')' + locations;

    end;

    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (drawer<>nil) then
    begin
      drawer.DrawText(AnsiToUtf8(result+symbolname+parameters), ft_fontb,fHeaders.Items[0].Left+5,linestart+5, tcolortofpcolor(colortorgb(fcanvas.Font.color)), [ftaLeft, ftaTop]);
      linestart:=linestart+ceil(ft_fontb.TextHeight(symbolname))+1+10;
    end
    else
    {$endif}
    begin
      fcanvas.Font.Style := [fsbold];
      fcanvas.TextOut(fHeaders.Items[0].Left + 5, linestart + 5, AnsiToUtf8(
        Result + symbolname + parameters));
      linestart := linestart + fcanvas.TextHeight(symbolname) + 1 + 10;
      fcanvas.Font.Style := [];
    end;

    if extra_symbol_data <> nil then
    begin
      linestart := linestart - 5;
      for i := 0 to extra_symbol_data.locals.Count - 1 do
      begin
        parameters := extra_symbol_data.locals[i].vtype + ' ' + extra_symbol_data.locals[i].Name;
        if extra_symbol_data.locals[i].position <> '' then
          parameters := parameters + '(' + extra_symbol_data.locals[i].position + ')';

        {$ifdef USELAZFREETYPE}
        if (not use_original_rendering_system) and (drawer<>nil) then
          drawer.DrawText(AnsiToUtf8(parameters), ftfont, fHeaders.Items[0].Left+5,linestart,tcolortofpcolor(colortorgb(fcanvas.Font.color)),  [ftaLeft, ftaTop])
        else
        {$endif}
        fcanvas.TextOut(fHeaders.Items[0].Left + 5, linestart, AnsiToUtf8(parameters));
        linestart := linestart + textheight;
      end;
      linestart := linestart + 5;
    end;

  end;

  if (refferencedbylinecount > 0) then
  begin
    refferenced_by_start := linestart;

    fcanvas.Font.Style := [fsBold];
    for i := 0 to refferencedbylinecount - 1 do
    begin
      {$ifdef USELAZFREETYPE}
      if (not use_original_rendering_system) and (drawer<>nil) then
        drawer.DrawText(AnsiToUtf8(refferencedbystrings[i]), ft_fontb, fHeaders.Items[0].Left+5,linestart, tcolortofpcolor(colortorgb(fcanvas.Font.color)), [ftaLeft, ftaTop])
      else
      {$endif}
      fcanvas.TextOut(fHeaders.Items[0].Left + 5, linestart, AnsiToUtf8(refferencedbystrings[i]));

      linestart := linestart + fcanvas.TextHeight(refferencedbystrings[i]);
    end;
    fcanvas.Font.Style := [];

  end;

  if lni <> nil then
  begin
    sourcecodestart := linestart;
    fcanvas.Font.Style := [fsItalic];
    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (drawer<>nil) then
      drawer.DrawText(AnsiToUtf8(sourcecode[0]), ftfont, fHeaders.Items[0].Left+5, linestart, tcolortofpcolor(colortorgb(fcanvas.Font.color)), [ftaLeft, ftaTop])
    else
    {$endif}
    fcanvas.TextOut(fHeaders.Items[0].Left + 5, linestart, AnsiToUtf8(sourcecode[0]));
    for i := 1 to sourcecode.Count - 1 do
    begin
      {$ifdef USELAZFREETYPE}
      if (not use_original_rendering_system) and (drawer<>nil) then
        drawer.DrawText(AnsiToUtf8(sourcecode[i]), ftfont, fHeaders.Items[0].Left+5+sourcecodeindentationstart, linestart, tcolortofpcolor(colortorgb(fcanvas.Font.color)), [ftaLeft, ftaTop])
      else
      {$endif}
      begin
        render_c_code_line(fHeaders.Items[2].Left + 1, linestart, AnsiToUtf8(sourcecode[i]));
      end;
      Inc(linestart, sourcecodelineheight);
    end;

    fcanvas.Font.Style := [];
    sourcecodestop := linestart;
  end
  else
  begin
    sourcecodestart := 0;
    sourcecodestop := 0;
  end;

  if customheaderstrings.Count > 0 then
  begin

    for i := 0 to customheaderstrings.Count - 1 do
    begin
      {$ifdef USELAZFREETYPE}
      if (not use_original_rendering_system) and (drawer<>nil) then
        drawer.DrawText(AnsiToUtf8(customheaderstrings[i]),ftfont, fHeaders.Items[0].Left,linestart, tcolortofpcolor(colortorgb(fcanvas.Font.color)),  [ftaLeft, ftaTop]);
      {$endif}
      fcanvas.TextOut(fHeaders.Items[0].Left, linestart, AnsiToUtf8(customheaderstrings[i]));
      linestart := linestart + fcanvas.TextHeight(customheaderstrings[i]);
    end;
  end;

  if iscurrentinstruction then
    addressString := '>>' + addressString;

  paddressstring := nil;
  pbytestring := nil;
  popcodestring := nil;
  pspecialstring := nil;

  if length(addressstring) > 0 then
    paddressstring := @addressstring[1];

  if length(bytestring) > 0 then
    pbytestring := @bytestring[1];

  if length(opcode_string) > 0 then
    popcodestring := @opcode_string[1];

  if length(special_string) > 0 then
    pspecialstring := @special_string[1];

  textcolor := fcanvas.Font.Color;
  handledisassemblerplugins(@paddressString, @pbytestring, @popcodestring,
    @pspecialstring, @textcolor);
  fcanvas.font.color := textcolor;

  draw_text_rect_with_color(rect(fHeaders.Items[0].Left, linestart,
    fHeaders.Items[0].Right, linestart + Height), fHeaders.Items[0].Left + 1, linestart, paddressString);

  draw_text_rect_with_color(rect(fHeaders.Items[1].Left, linestart,
    fHeaders.Items[1].Right, linestart + Height), fHeaders.Items[1].Left + 1, linestart, pbytestring);

  fcanvas.font.Style := fcanvas.font.Style + [fsBold];
  i := draw_text_rect_with_color(rect(fHeaders.Items[2].Left, linestart,
    fHeaders.Items[2].Right, linestart + Height), fHeaders.Items[2].Left + 1, linestart, popcodestring);
  fcanvas.font.Style := fcanvas.font.Style - [fsBold];

  {$ifdef USELAZFREETYPE}
  if (not use_original_rendering_system) and (ftfont<>nil) then
  begin
    inc(i, ceil(ftfont.TextWidth('  ')));
    j:=ceil(ftfont.TextWidth('XXXXXXX'));
  end
  else
  {$endif}
  begin
    Inc(i, fcanvas.TextWidth('  '));
    j := fcanvas.textwidth('XXXXXXX');
  end;

  if i > j then
  begin
    {$ifdef USELAZFREETYPE}
    if (not use_original_rendering_system) and (ftfont<>nil) then
      i:=fHeaders.Items[2].Left+1+i+ceil(ftfont.textwidth(' '))
    else
    {$endif}
    i := fHeaders.Items[2].Left + 1 + i + fcanvas.textwidth(' ');
  end
  else
    i := fHeaders.Items[2].Left + 1 + j;

  draw_text_rect_with_color(rect(fHeaders.Items[2].Left, linestart,
    fHeaders.Items[2].Right, linestart + Height), i, linestart, parameterstring);
  f_instruction_center := linestart + (fcanvas.TextHeight(opcode_string) div 2);

  if specialstrings.Count > 0 then
  begin
    for i := 0 to specialstrings.Count - 1 do
    begin
      fcanvas.TextRect(rect(fHeaders.Items[3].Left, linestart, fHeaders.Items[3].Right,
        linestart + Height), fHeaders.Items[3].Left + 1, linestart, specialstrings[i]);
      Inc(linestart, fcanvas.GetTextHeight(specialstrings[i]));
    end;
  end
  else
    Inc(linestart, fcanvas.GetTextHeight(parameterstring));

  if extra_line_render_below <> nil then
  begin

    linestart := linestart + below_y;
    fcanvas.Draw(below_x, linestart, extra_line_render_below);
    linestart := linestart + extra_line_render_below.Height;
  end;

  if focused and (not t_disassemblerview(fowner).hide_focus_rect) then
    fcanvas.DrawFocusRect(rect(0, top, fbitmap.Width, top + Height));

  if selected then
  begin
    fCanvas.Brush.Color := fcolors^[cs_normal].backgroundcolor;
    fCanvas.font.Color := fcolors^[cs_normal].normalcolor;
    fcanvas.Refresh;
  end;

  if refferencedbystrings <> nil then
    FreeAndNil(refferencedbystrings);

  if sourcecode <> nil then
    FreeAndNil(sourcecode);

end;

procedure t_disassembler_line.render_c_code_line(x, y: integer; Text: string);
var
  s: string;

  oldfg: tcolor;
  oldstyle: TFontStyles;
  w: integer;
begin
  if chighlighter = nil then
  begin
    chighlighter := TSynCppSyn.Create(nil);
    chighlighter.load_from_registry_default;
  end;

  oldstyle := fcanvas.font.style;
  oldfg := fcanvas.font.color;

  chighlighter.ResetRange;
  chighlighter.SetLine(Text, 0);

  while not chighlighter.GetEol do
  begin
    s := chighlighter.GetToken;

    fcanvas.Font.color := chighlighter.GetTokenAttribute.Foreground;
    fcanvas.Font.style := chighlighter.GetTokenAttribute.Style;

    w := fcanvas.GetTextWidth(s);
    fcanvas.TextOut(x, y, s);
    Inc(x, w);

    chighlighter.Next;
  end;

  fcanvas.font.style := oldstyle;
  fcanvas.font.color := oldfg;
end;

function t_disassembler_line.draw_text_rect_with_color(const ARect: TRect;
  X, Y: integer; const Text: string): integer;
var
  defaultfontcolor, defaultbrushcolor: TColor;
  i: integer;
  start, startx: integer;

  s, s2: string;

  colorcode: integer;
  bcolorcode: integer;
  rgbcolor: integer;
  brgbcolor: integer;
  colorstate: t_disassembler_view_colors_state;

  ts: TTextStyle;

  procedure setcolor;
  begin
    if isselected then
    begin
      if isbp then
        colorstate := cs_secondary_highlightedbreakpoint
      else
      if isultimap then
        colorstate := cs_secondary_highlighted_ultimap
      else
        colorstate := cs_secondary_highlighted;

      if focused then
      begin
        if isbp then
          colorstate := cs_highlightedbreakpoint
        else
        if isultimap then
          colorstate := cs_highlighted_ultimap
        else
          colorstate := cs_highlighted;
      end;
    end
    else
    begin
      if isbp then
        colorstate := cs_breakpoint
      else
      if isultimap then
        colorstate := cs_ultimap
      else
        colorstate := cs_normal;
    end;

    case colorcode of
      0: fcanvas.font.color := fcolors^[colorstate].normalcolor;
      1: fcanvas.font.color := fcolors^[colorstate].hexcolor;
      2: fcanvas.font.color := fcolors^[colorstate].registercolor;
      3: fcanvas.font.color := fcolors^[colorstate].symbolcolor;
      4: fcanvas.font.color := rgbcolor;
    end;

    case bcolorcode of
      0:
      begin
        ts := fcanvas.TextStyle;
        ts.Opaque := True;
        fcanvas.TextStyle := ts;
        fcanvas.Brush.color := defaultbrushcolor;
      end;
      1:
      begin
        ts := fcanvas.TextStyle;
        ts.Opaque := True;
        fcanvas.TextStyle := ts;

        fcanvas.Brush.color := brgbcolor;
      end;
    end;
  end;

  {$ifdef USELAZFREETYPE}
 var fnt: TFreeTypeFont;
  {$endif}
begin
  {$ifdef USELAZFREETYPE}
  if fsbold in fcanvas.Font.style then
    fnt:=ft_fontb
  else
    fnt:=ftfont;
  {$endif}

  defaultbrushcolor := fcanvas.Brush.color;
  defaultfontcolor := fcanvas.Font.color;
  start := 1;
  startx := x;
  s := '';
  i := 1;
  colorcode := 0;
  bcolorcode := 0;

  if processhandler.system_architecture = arch_x86 then
  begin
    while i <= length(Text) do
    begin
      case Text[i] of
        '{':
        begin
          setcolor;

          s := copy(Text, start, i - start);
          {$ifdef USELAZFREETYPE}
          if (not use_original_rendering_system) and (drawer<>nil) then
          begin
            drawer.DrawTextWordBreak(AnsiToUtf8(s),fnt,x,y,arect.Width-(x-startx),tcolortofpcolor(colortorgb(fcanvas.Font.Color)),[ftaLeft, ftaTop]);
            x:=x+ceil(fnt.TextWidth(s))+1;
          end
          else
          {$endif}
          begin
            fcanvas.TextRect(ARect, x, y, AnsiToUtf8(s));
            x := x + fcanvas.TextWidth(s) + 1;
          end;

          Inc(i);
          while i <= length(Text) do
          begin
            case Text[i] of
              'N':
              begin
                colorcode := 0;
                bcolorcode := 0;
              end;
              'H': colorcode := 1;
              'R': colorcode := 2;
              'S': colorcode := 3;
              'B':
              begin
                s2 := copy(Text, i + 1, 6);
                if trystrtoint('$' + s2, brgbcolor) then bcolorcode := 1;
                Inc(i, 6);
              end;
              'C':
              begin
                s2 := copy(Text, i + 1, 6);
                if trystrtoint('$' + s2, rgbcolor) then colorcode := 4;
                Inc(i, 6);
              end;
              '}':
              begin
                Inc(i);
                break;
              end;

            end;
            Inc(i);
          end;

          start := i;
        end;

        else
          Inc(i);
      end;

    end;
  end
  else
    i := length(Text) + 1;

  setcolor;

  s := copy(Text, start, i - start);
  {$ifdef USELAZFREETYPE}
  if (not use_original_rendering_system) and (drawer<>nil) then
    drawer.DrawTextWordBreak(AnsiToUtf8(s),fnt,x,y,arect.Width-(x-startx),tcolortofpcolor(colortorgb(fcanvas.Font.Color)),[ftaLeft, ftaTop])
  else
  {$endif}
  fcanvas.TextRect(ARect, x, y, AnsiToUtf8(s));

  fcanvas.Font.color := defaultfontcolor;
  fcanvas.brush.color := defaultbrushcolor;

  {$ifdef USELAZFREETYPE}
  if (not use_original_rendering_system) and (fnt<>nil) then
    x:=x+ceil(fnt.TextWidth(s))
  else
  {$endif}
  x := x + fcanvas.TextWidth(s);

  Result := x - startx;
end;

procedure t_disassembler_line.handledisassemblerplugins(address_string_pointer: pointer;
  bytestringpointer: pointer; opcodestringpointer: pointer; specialstringpointer: pointer;
  textcolor: PColor);
begin

  if pluginhandler <> nil then
    pluginhandler.handledisassemblerplugins(faddress, address_string_pointer,
      bytestringpointer, opcodestringpointer, specialstringpointer, textcolor);
end;

function t_disassembler_line.getHeight: integer;
begin
  Result := Height;
end;

function t_disassembler_line.getTop: integer;
begin
  Result := ftop;
end;

destructor t_disassembler_line.Destroy;
begin
  FreeAndNil(specialstrings);

  inherited Destroy;
end;

constructor t_disassembler_line.Create(owner: TObject; bitmap: TBitmap;
  headersections: THeaderSections; colors: p_disassembler_view_colors);
begin
  fowner := owner;
  fCanvas := bitmap.canvas;
  fBitmap := bitmap;
  fheaders := headersections;
  boldheight := -1;
  textheight := -1;
  referencedbylineheight := -1;

  fcolors := colors;

  fheight := fCanvas.TextHeight('X');
  fDefaultHeight := -1;

  specialstrings := TStringList.Create;
  customheaderstrings := TStringList.Create;
  {$ifdef USELAZFREETYPE}
  drawer:=t_disassemblerview(owner).drawer;
  ftfont:=t_disassemblerview(owner).ftfont;
  ft_fontb:=t_disassemblerview(owner).ft_fontb;
  {$endif}
end;

end.
