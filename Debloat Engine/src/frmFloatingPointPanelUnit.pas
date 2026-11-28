unit frmFloatingPointPanelUnit;

{$MODE Delphi}

interface

uses
  {$ifdef darwin}
  macport, math,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, ExtCtrls, cefuncproc, ComCtrls, LResources, NewKernelHandler,
  commonTypeDefs, betterControls, contexthandler;

resourcestring
  rs_fpp_extended = 'Extended (default)';

type

  tfrm_floating_point_panel = class(TForm)
    cb_classic_view: TCheckBox;
    PageControl1: TPageControl;
    sbData: TScrollBox;
    TabSheet2: TTabSheet;
    Panel1: TPanel;
    cb_context_section: TComboBox;
    cb_display_type: TComboBox;
    mData: TMemo;
    procedure cb_classic_view_change(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure combo_box1_select(Sender: TObject);
    procedure label4_click(Sender: TObject);
    procedure label6_dbl_click(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  private
    context: PContext;
    contexthandler: t_context_info;

    loaded_form_position: boolean;
    procedure value_double_click(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: integer);
  public
    procedure updated_context;
    procedure set_context_pointer(context: pointer);
  end;

  {$ifdef cpux86_64}
procedure doubletoextended(float64:pointer; outextended:pointer); assembler;
procedure extendedtodouble(float80:pointer;var outdouble:double); assembler;
  {$endif}

var
  frm_floating_point_panel: tfrm_floating_point_panel;

implementation

uses MemoryBrowserFormUnit, processhandlerunit, debughelper, DPIHelper, networkInterfaceApi;

{$ifdef cpux86_64}

procedure extendedtodouble(float80:pointer;var outdouble:double); assembler;
  var
    oldcw,newcw: word;
    _rcx: PtrUInt;
  asm
    mov _rcx,rcx
    fnstcw oldcw
    fwait
    mov cx,oldcw
    or  cx,$0c3f
    mov newcw,cx
    mov rcx,_rcx
    fldcw newcw
    fld tbyte [float80]
    fstp qword [outdouble]
    fwait
    fldcw oldcw
  end;

procedure doubletoextended(float64:pointer; outextended:pointer); assembler;
  var
    oldcw,newcw: word;
    _rcx: PtrUInt;
  asm
    mov _rcx,rcx
    fnstcw oldcw
    fwait
    mov cx,oldcw
    or  cx,$0c3f
    mov newcw,cx
    mov rcx,_rcx
    fldcw newcw
    fld qword [float64]
    fstp tbyte [outextended]
    fwait
    fldcw oldcw
  end;
{$endif}

procedure tfrm_floating_point_panel.set_context_pointer(context: pointer);
var
  oldscrollpos: integer;
  old_context_handler: t_context_info;
begin
  old_context_handler := contexthandler;
  contexthandler := get_best_context_handler;
  self.context := context;

  oldscrollpos := mData.VertScrollBar.Position;
  updated_context;
  if mData.VertScrollBar.Range > mData.VertScrollBar.Position then
    mData.VertScrollBar.Position := oldscrollpos;
end;

procedure tfrm_floating_point_panel.value_double_click(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: integer);
var
  offset: integer;
  p: pointer;
  pba: pbytearray absolute p;
  pb: pbyte absolute p;
  pw: pword absolute p;
  pd: pdword absolute p;
  pq: Puint64 absolute p;
  ps: PSingle absolute p;
  pss: Pdouble absolute p;
  pe: PExtended absolute p;
  v: string;

  vd: double;

  e: p_context_element_register;
begin

  p := nil;
  if self <> frm_floating_point_panel then exit;
  if button <> mbLeft then exit;

  if (debuggerthread = nil) or (debuggerthread.CurrentThread = nil) then exit;

  p := pointer(tlabel(Sender).tag);

  if p = nil then exit;

  v := tlabel(Sender).Caption;
  if inputquery('FPU Edit', 'Enter the new value', v) then
  begin
    case cb_display_type.ItemIndex of
      0: pb^ := StrToInt('$' + v);
      1: pw^ := StrToInt('$' + v);
      2: pd^ := StrToInt('$' + v);
      3: pq^ := StrToInt64('$' + v);
      4: ps^ := StrToFloat(v);
      5: pss^ := StrToFloat(v);
      6:
      begin
        {$ifdef cpux86_64}
        vd:=StrToFloat(v);
        doubleToExtended(@vd, p);
        {$else}
        pe^ := StrToFloat(v);
        {$endif}
      end;

    end;

    updated_context;
  end;
end;

procedure tfrm_floating_point_panel.updated_context;
var
  i, j: integer;
  lastentry: integer;
  line, row: integer;
  lbl: tlabel;
  s: single;
  d: double;
  center: integer;
  temp: integer;
  e: extended;
  str: string;
  tempstr: string;
  regname: string;

  p: pointer;
  pba: pbytearray absolute p;
  pwa: pwordarray absolute p;
  pda: pdwordarray absolute p;
  pqa: puint64_array absolute p;
  psa: p_single_array absolute p;
  pssa: PdoubleArray absolute p;
  pea: p_extended_array absolute p;

  lw: longword;
  max: integer;
  bytelength: integer;

  oldscrollpos: integer;

  classic: boolean;

  blocksize: integer;

  old_context_handler: t_context_info;

  fpu_list: p_context_element_register_list;
  alt_fpu_list: p_context_element_register_list;

  procedure newLabel(Text: string; contextpointer: pointer);
  begin
    lbl := tlabel.Create(sbData);
    lbl.Caption := Text;
    lbl.tag := ptruint(contextpointer);
    lbl.parent := sbData;
    if contextpointer <> nil then
    begin

      lbl.OnMouseDown := value_double_click;
    end;
  end;

begin
  if context = nil then exit;

  fpu_list := contexthandler.get_floating_point_registers;
  alt_fpu_list := contexthandler.get_alternate_floating_point_registers;
  if alt_fpu_list = nil then
  begin

    cb_context_section.Enabled := False;
    cb_context_section.Visible := False;
    cb_context_section.ItemIndex := 1;
  end
  else
  begin
    if not cb_context_section.Enabled then
      cb_context_section.Enabled := True;

    if not cb_context_section.Visible then
      cb_context_section.Visible := True;
  end;

  mData.Lines.BeginUpdate;
  sbdata.BeginUpdateBounds;
  try
    mData.Clear;
    while sbdata.ComponentCount > 0 do
      sbdata.Components[0].Free;

    case cb_context_section.ItemIndex of
      0:
      begin
        if alt_fpu_list = nil then exit;

        if alt_fpu_list^[0].size = 10 then
        begin
          if cb_display_type.Items.Count = 6 then
          begin
            cb_display_type.Items.Add(rs_fpp_extended);
            cb_display_type.OnSelect := nil;
            cb_display_type.ItemIndex := 6;
            cb_display_type.OnSelect := combo_box1_select;
          end;
        end;

        case cb_display_type.ItemIndex of
          0: sbData.ChildSizing.ControlsPerLine := 1 + alt_fpu_list^[0].size;
          1: sbData.ChildSizing.ControlsPerLine := 1 + alt_fpu_list^[0].size div 2;
          2: sbData.ChildSizing.ControlsPerLine := 1 + alt_fpu_list^[0].size div 4;
          3: sbData.ChildSizing.ControlsPerLine := 1 + alt_fpu_list^[0].size div 8;
          4: sbData.ChildSizing.ControlsPerLine := 1 + alt_fpu_list^[0].size div 4;
          5: sbData.ChildSizing.ControlsPerLine := 1 + alt_fpu_list^[0].size div 8;
          6: sbData.ChildSizing.ControlsPerLine := 1 + 1;
        end;

        for i := 0 to length(alt_fpu_list^) - 1 do
        begin
          newlabel(alt_fpu_list^[i].Name + ':', nil);
          p := alt_fpu_list^[i].getPointer(context);

          str := alt_fpu_list^[i].Name + ':';
          case cb_display_type.ItemIndex of
            0:
            begin
              for j := 0 to alt_fpu_list^[i].size - 1 do
              begin
                str := str + inttohex(pba[j], 2);
                if j < alt_fpu_list^[i].size - 1 then
                  str := str + '  _  ';

                newLabel(inttohex(pba[j], 2), pointer(ptruint(p) + j));
              end;

              mData.Lines.Add(str);
            end;

            1:
            begin
              lastentry := (alt_fpu_list^[i].size div 2) - 1;

              for j := 0 to lastentry do
              begin
                str := str + inttohex(pwa[j], 2);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(inttohex(pwa[j], 4), pointer(ptruint(p) + j * 2));
              end;

              mData.Lines.Add(str);
            end;

            2:
            begin
              lastentry := (alt_fpu_list^[i].size div 4) - 1;

              for j := 0 to lastentry do
              begin
                str := str + inttohex(pda[j], 2);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(inttohex(pda[j], 8), pointer(ptruint(p) + j * 4));
              end;

              mData.Lines.Add(str);
            end;

            3:
            begin
              lastentry := (alt_fpu_list^[i].size div 8) - 1;

              for j := 0 to lastentry do
              begin
                str := str + inttohex(pqa[j], 2);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(inttohex(pqa[j], 16), pointer(ptruint(p) + j * 8));
              end;

              mData.Lines.Add(str);
            end;

            4:
            begin
              lastentry := (alt_fpu_list^[i].size div 4) - 1;

              for j := 0 to lastentry do
              begin
                str := str + format('%f', [psa[j]]);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(format('%f', [psa[j]]), pointer(ptruint(p) + j * 4));
              end;

              mData.Lines.Add(str);
            end;

            5:
            begin
              lastentry := (alt_fpu_list^[i].size div 8) - 1;

              for j := 0 to lastentry do
              begin
                str := str + format('%f', [pssa[j]]);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(format('%f', [pssa[j]]), pointer(ptruint(p) + j * 8));
              end;

              mData.Lines.Add(str);
            end;

            6:
            begin
              {$ifdef cpux86_64}
              extendedtodouble(p, d);
              {$else}
              d := pea[0];
              {$endif}
              mData.Lines.Add(str + format('%f', [d]));

              newLabel(format('%f', [d]), p);
            end;
          end;
        end;
      end;

      1:
      begin
        if fpu_list = nil then exit;

        if cb_display_type.Items.Count > 6 then
        begin
          if cb_display_type.ItemIndex = 6 then
          begin
            cb_display_type.OnSelect := nil;
            cb_display_type.ItemIndex := 5;
            cb_display_type.OnSelect := combo_box1_select;
          end;

          cb_display_type.Items.Delete(6);
        end;

        bytelength := fpu_list^[0].size;
        max := length(fpu_list^);

        case cb_display_type.ItemIndex of
          0: sbData.ChildSizing.ControlsPerLine := 1 + bytelength;
          1: sbData.ChildSizing.ControlsPerLine := 1 + bytelength div 2;
          2: sbData.ChildSizing.ControlsPerLine := 1 + bytelength div 4;
          3: sbData.ChildSizing.ControlsPerLine := 1 + bytelength div 8;
          4: sbData.ChildSizing.ControlsPerLine := 1 + bytelength div 4;
          5: sbData.ChildSizing.ControlsPerLine := 1 + bytelength div 8;
          else
            sbData.ChildSizing.ControlsPerLine := 1 + bytelength div 8;
        end;

        for i := 0 to max - 1 do
        begin
          regname := fpu_list^[i].Name;
          p := fpu_list^[i].getPointer(context);
          newLabel(regname + ':', nil);

          str := regname + ':';

          case cb_display_type.ItemIndex of
            0:
            begin
              lastentry := bytelength - 1;
              for j := 0 to lastentry do
              begin
                str := str + inttohex(pba[j], 2);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(inttohex(pba[j], 2), pointer(ptruint(p) + j));
              end;

              mData.Lines.Add(str);
            end;

            1:
            begin
              lastentry := (bytelength div 2) - 1;
              for j := 0 to lastentry do
              begin
                str := str + inttohex(pwa[j], 4);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(inttohex(pwa[j], 4), pointer(ptruint(p) + j * 2));
              end;

              mData.Lines.Add(str);
            end;

            2:
            begin
              lastentry := (bytelength div 4) - 1;
              for j := 0 to lastentry do
              begin
                str := str + inttohex(pda[j], 8);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(inttohex(pda[j], 8), pointer(ptruint(p) + j * 4));
              end;

              mData.Lines.Add(str);
            end;

            3:
            begin
              lastentry := (bytelength div 8) - 1;
              for j := 0 to lastentry do
              begin
                str := str + inttohex(pqa[j], 16);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(inttohex(pqa[j], 16), pointer(ptruint(p) + j * 8));
              end;

              mData.Lines.Add(str);
            end;

            4:
            begin
              lastentry := (bytelength div 4) - 1;
              for j := 0 to lastentry do
              begin
                str := str + format('%f', [psa[j]]);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(format('%f', [psa[j]]), pointer(ptruint(p) + j * 4));
              end;

              mData.Lines.Add(str);
            end;

            5:
            begin
              lastentry := (bytelength div 8) - 1;
              for j := 0 to lastentry do
              begin
                str := str + format('%f', [pssa[j]]);
                if j < lastentry then
                  str := str + '  _  ';

                newLabel(format('%f', [pssa[j]]), pointer(ptruint(p) + j * 8));
              end;

              mData.Lines.Add(str);
            end;
          end;
        end;
      end;
    end;
  finally
    mData.Lines.endupdate;
    sbdata.EndUpdateBounds;
  end;
end;

procedure tfrm_floating_point_panel.FormShow(Sender: TObject);
var
  w: integer;
begin
  if self <> frm_floating_point_panel then
  begin
    cb_classic_view.Checked := True;

  end;

  mData.Font.Height := GetFontData(font.Handle).Height;
  updated_context;

  adjust_combobox_size(cb_context_section, canvas);
  adjust_combobox_size(cb_display_type, canvas);

  w := max(cb_context_section.Width, cb_display_type.Width) + 16;
  cb_context_section.Width := w;
  cb_display_type.Width := w;

  if not loaded_form_position then
    Width := max(Width, canvas.TextWidth(
      'XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX'));
end;

procedure tfrm_floating_point_panel.FormDestroy(Sender: TObject);
begin
  SaveFormPosition(self);
end;

procedure tfrm_floating_point_panel.cb_classic_view_change(Sender: TObject);
begin
  sbData.Visible := not cb_classic_view.Checked;
end;

procedure tfrm_floating_point_panel.combo_box1_select(Sender: TObject);
begin
  updated_context;
end;

procedure tfrm_floating_point_panel.label4_click(Sender: TObject);
begin

end;

procedure tfrm_floating_point_panel.label6_dbl_click(Sender: TObject);
begin

end;

procedure tfrm_floating_point_panel.FormCreate(Sender: TObject);
begin
  cb_display_type.ItemIndex := 4;
  loaded_form_position := load_form_position(self);
  sbdata.font.color := clWindowtext;

  mdata.font.Name := 'Courier New';

end;

initialization
  {$i frmFloatingPointPanelUnit.lrs}

end.
