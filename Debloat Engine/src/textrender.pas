unit textrender;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics, Math, LazUTF8;

function render_formatted_text(canvas: TCanvas; rect: Trect; x, y: integer;
  const formattedtext: string): trect;

implementation

{$ifdef windows}
uses windows;
{$endif}

{$ifdef DARWIN}
uses macport,CocoaAll;
{$endif}

const
  altfonts: array [0..8] of string = ('Consolas', 'Courier', 'Courier New', 'Fixedsys',
    'Terminal', 'Arial', 'MS Sans Serif', 'Comic Sans MS', 'Wingdings');

var
  _8bitcolors: array[0..255] of dword;

type
  t_text_state = record
    bgcolor: tcolor;
    font: tfont;
  end;

type
  t_parsed_value_information = record
    defined: boolean;
    Value: integer;
  end;

  p_parsed_value_information = ^t_parsed_value_information;

procedure restore_original_state(canvas: TCanvas; originalState: t_text_state);
begin
  canvas.font.Assign(originalState.font);
  canvas.brush.color := originalState.bgcolor;
end;

function read_integer_string(const formattedtext: string; var index: integer): string;
begin
  Result := '';
  while index < length(formattedtext) do
  begin
    if formattedtext[index] in ['0'..'9'] then
    begin
      Result := Result + formattedtext[index];
      Inc(index);
    end
    else
      exit;
  end;
end;

function get_ansi_color(c: integer): tcolor;
begin
  Result := 0;

  case c of
    0: Result := RGBToColor(0, 0, 0);
    1: Result := RGBToColor(128, 0, 0);
    2: Result := RGBToColor(0, 128, 0);
    3: Result := RGBToColor(128, 128, 0);
    4: Result := RGBToColor(0, 0, 128);
    5: Result := RGBToColor(128, 0, 128);
    6: Result := RGBToColor(0, 128, 128);
    7: Result := RGBToColor(192, 192, 192);

    8: Result := RGBToColor(128, 128, 128);
    9: Result := RGBToColor(255, 0, 0);
    10: Result := RGBToColor(0, 255, 0);
    11: Result := RGBToColor(255, 255, 0);
    12: Result := RGBToColor(0, 0, 255);
    13: Result := RGBToColor(255, 0, 255);
    14: Result := RGBToColor(0, 255, 255);
    15: Result := RGBToColor(255, 255, 255);
  end;
end;

var
  colorlist_initialize: boolean = False;

procedure init_color_list;
var
  i: integer;
  r, g, b: byte;
begin
  if colorlist_initialize then exit;
  for i := 0 to 15 do
    _8bitcolors[i] := get_ansi_color(i);

  r := 0;
  g := 0;
  b := 0;

  for i := 16 to 231 do
  begin
    _8bitcolors[i] := RGBToColor(r, g, b);

    case b of
      0: b := $5f;
      $5f..$d7: b := b + 40;
      $ff:
      begin
        b := 0;

        case g of
          0: g := $5f;
          $5f..$d7: g := g + 40;
          $ff:
          begin
            case r of
              0: r := $5f;
              $5f..$d7: r := r + 40;
              $ff: r := 0;
            end;
          end;
        end;
      end;
    end;

  end;

  for i := 232 to 255 do
  begin
    r := 8 + 10 * (i - 232);
    _8bitcolors[i] := RGBToColor(r, r, r);
  end;

end;

procedure handle_sgr(canvas: TCanvas; const originalState: t_text_state;
  parsed_value_list: p_parsed_value_information; parsed_value_count: integer);
var
  operation: integer;
  t: Tcolor;

  r, g, b: byte;
  i: integer;
begin
  i := 0;
  while i < parsed_value_count do
  begin
    if parsed_value_list[i].defined then
      operation := parsed_value_list[i].Value
    else
      operation := 0;

    case operation of
      0:
      begin
        canvas.Brush.color := originalstate.bgcolor;
        canvas.font.Assign(originalstate.font);
      end;

      1: canvas.font.Style := canvas.font.style + [fsBold];
      2: canvas.font.Style := canvas.font.style - [fsBold];
      3: canvas.font.style := canvas.font.style + [fsItalic];
      4: canvas.font.style := canvas.font.style + [fsUnderline];
      5, 6: ;
      7, 27:
      begin
        t := canvas.brush.color;
        canvas.brush.color := canvas.font.color;
        canvas.font.color := t;
      end;

      8: canvas.font.color := canvas.brush.color;
      9: canvas.font.style := canvas.font.style + [fsStrikeOut];
      10: canvas.font.Name := originalstate.Font.Name;
      11..19: canvas.font.Name := altfonts[operation - 11];
      20: ;
      21, 22: canvas.font.style := canvas.font.style - [fsBold];
      23: canvas.font.style := canvas.font.style - [fsItalic];
      24: canvas.font.style := canvas.font.style - [fsUnderline];
      25: ;
      28: canvas.font.color := originalstate.font.color;
      29: canvas.font.style := canvas.font.style - [fsStrikeOut];
      30..37:
      begin

        canvas.font.color := get_ansi_color(operation - 30);
      end;

      38:
      begin

        Inc(i);

        if (parsed_value_count > i) and parsed_value_list[i].defined then
        begin
          case parsed_value_list[i].Value of
            5:
            begin
              Inc(i);
              if (parsed_value_count > i) and parsed_value_list[i].defined then
              begin
                if inrange(parsed_value_list[i].Value, 0, 255) then
                begin
                  init_color_list;
                  canvas.font.color := _8bitcolors[parsed_value_list[i].Value];
                end;
              end;
            end;

            2:
            begin
              Inc(i);
              if (parsed_value_count > i) and parsed_value_list[i].defined then
                r := parsed_value_list[i].Value
              else
                r := 0;

              Inc(i);
              if (parsed_value_count > i) and parsed_value_list[i].defined then
                g := parsed_value_list[i].Value
              else
                g := 0;

              Inc(i);
              if (parsed_value_count > i) and parsed_value_list[i].defined then
                b := parsed_value_list[i].Value
              else
                b := 0;

              canvas.font.color := RGBToColor(r, g, b);
            end;
          end;
        end;

      end;

      39: canvas.font.color := originalstate.Font.color;

      40..47:
      begin

        canvas.brush.color := get_ansi_color(operation - 40);
      end;

      48:
      begin

        Inc(i);
        if (parsed_value_count >= 2) and parsed_value_list[1].defined then
        begin
          case parsed_value_list[1].Value of
            5:
            begin
              Inc(i);
              if (parsed_value_count > i) and parsed_value_list[i].defined then
              begin
                if inrange(parsed_value_list[i].Value, 0, 255) then
                begin
                  init_color_list;
                  canvas.brush.color := _8bitcolors[parsed_value_list[i].Value];
                end;
              end;
            end;

            2:
            begin
              Inc(i);
              if (parsed_value_count > i) and parsed_value_list[i].defined then
                r := parsed_value_list[i].Value
              else
                r := 0;

              Inc(i);
              if (parsed_value_count > i) and parsed_value_list[i].defined then
                g := parsed_value_list[i].Value
              else
                g := 0;

              Inc(i);
              if (parsed_value_count > i) and parsed_value_list[i].defined then
                b := parsed_value_list[i].Value
              else
                b := 0;

              canvas.brush.color := RGBToColor(r, g, b);
            end;
          end;
        end;

      end;

      49: canvas.brush.color := originalstate.bgcolor;

      90..97:
      begin
        canvas.font.color := get_ansi_color(operation - 90 + 8);
      end;

      100..107:
      begin
        canvas.brush.color := get_ansi_color(operation - 100 + 8);
      end;

    end;

    Inc(i);
  end;
end;

procedure handle_csi_sequence(canvas: TCanvas; rect: Trect; const formattedtext: string;
  const originalState: t_text_state; var index: integer; var _x: integer; var _y: integer);

  function LineHeight: integer;
  begin
    Result := canvas.TextHeight('AFgGjJ');
  end;

  function SpaceWidth: integer;
  begin
    Result := canvas.TextHeight(' ');
  end;

var
  lastvalue: integer = 0;
  valuelist: array of t_parsed_value_information;

  s: string;
begin
  setlength(valuelist, 0);
  while index < length(formattedtext) do
  begin
    case formattedtext[index] of
      '0'..'9':
      begin
        setlength(valuelist, length(valuelist) + 1);

        s := read_integer_string(formattedText, index);
        valuelist[length(valuelist) - 1].defined := True;
        valuelist[length(valuelist) - 1].Value := StrToInt(s);

        lastvalue := index;
      end;

      'A':
      begin
        Inc(index);
        if _y < rect.Top then exit;
        if length(valuelist) = 0 then exit;

        _y := _y - LineHeight * valuelist[0].Value;
        if _y < rect.top then _y := rect.top;

        exit;
      end;

      'B':
      begin
        Inc(index);
        if _y >= rect.Bottom - LineHeight then exit;
        if length(valuelist) = 0 then exit;

        _y := _y + LineHeight * valuelist[0].Value;
        if _y >= rect.Bottom - LineHeight then _y := rect.Bottom - LineHeight;

        exit;
      end;

      'C':
      begin
        Inc(index);
        if _x >= rect.right - spacewidth then exit;
        if length(valuelist) = 0 then exit;

        _x := _x + SpaceWidth * valuelist[0].Value;
        if _x >= rect.right - SpaceWidth then _x := rect.right - SpaceWidth;

        exit;
      end;

      'D':
      begin
        Inc(index);
        if _x < rect.left then exit;
        if length(valuelist) = 0 then exit;

        _x := _x - SpaceWidth * valuelist[0].Value;
        if _x < rect.left then _x := rect.left;

        exit;
      end;

      'H', 'f':
      begin
        Inc(index);
        _x := rect.Left;
        _y := rect.Top;

        if length(valuelist) = 0 then
          exit;

        if length(valuelist) < 2 then exit;

        if (length(valuelist) >= 1) and valuelist[0].defined then
          _x := rect.left + SpaceWidth * valuelist[0].Value;

        if (length(valuelist) >= 2) and valuelist[1].defined then
          _y := rect.top + LineHeight * valuelist[1].Value;
      end;

      'm':
      begin
        Inc(index);
        handle_sgr(canvas, originalState, @valuelist[0], length(valuelist));
        exit;
      end;

      ';':
      begin
        Inc(index);

        if index <> lastvalue + 1 then
        begin
          setlength(valuelist, length(valuelist) + 1);
          valuelist[length(valuelist) - 1].defined := False;
        end;

      end;
      else
      begin
        Inc(index);
        exit;
      end;
    end;
  end;

end;

procedure handle_escape_sequence(canvas: TCanvas; rect: Trect; const formattedtext: string;
  const originalState: t_text_state; var index: integer; var _x: integer; var _y: integer);
begin
  if index >= length(formattedtext) then exit;

  case formattedtext[index] of
    '[':
    begin
      Inc(index);
      handle_csi_sequence(canvas, rect, formattedtext, originalstate, index, _x, _y);
    end;

    'c':
    begin
      Inc(index);
      restore_original_state(canvas, originalState);
    end;
  end;
end;

function is_char(const s: string; index: integer; c: char): boolean;
begin
  Result := False;
  if index >= length(s) then exit;

  Result := s[index] = c;
end;

function handle_style_sequence(canvas: TCanvas; const formattedtext: string;
  var index: integer): boolean;
var
  i: integer;
begin
  Result := False;
  if index >= length(formattedtext) then exit;

  i := index;
  Inc(i);

  case formattedtext[i] of
    'b', 'B':
    begin
      if is_char(formattedtext, i + 1, ']') then
      begin
        canvas.Font.Style := canvas.Font.Style + [fsBold];
        index := i + 2;
        Result := True;
      end;
    end;

    'u', 'U':
    begin
      if is_char(formattedtext, i + 1, ']') then
      begin
        canvas.Font.Style := canvas.Font.Style + [fsUnderline];
        index := i + 2;
        Result := True;
      end;
    end;

    'i', 'I':
    begin
      if is_char(formattedtext, i + 1, ']') then
      begin
        canvas.Font.Style := canvas.Font.Style + [fsItalic];
        index := i + 2;
        Result := True;
      end;
    end;

    's', 'S':
    begin
      if is_char(formattedtext, i + 1, ']') then
      begin
        canvas.Font.Style := canvas.Font.Style + [fsStrikeOut];
        index := i + 2;
        Result := True;
      end;
    end;

    '/':
    begin
      if (length(formattedtext) >= i + 2) and (formattedtext[i + 2] = ']') then
      begin
        Inc(i);
        case formattedtext[i] of
          'b', 'B':
          begin
            canvas.Font.Style := canvas.Font.Style - [fsBold];
            index := i + 2;
            Result := True;
          end;

          'u', 'U':
          begin
            canvas.Font.Style := canvas.Font.Style - [fsUnderline];
            index := i + 2;
            Result := True;
          end;

          'i', 'I':
          begin
            canvas.Font.Style := canvas.Font.Style - [fsItalic];
            index := i + 2;
            Result := True;
          end;

          's', 'S':
          begin
            canvas.Font.Style := canvas.Font.Style - [fsStrikeOut];
            index := i + 2;
            Result := True;
          end;

        end;
      end;
    end;

  end;
end;

function render_formatted_text(canvas: TCanvas; rect: Trect; x, y: integer;
  const formattedtext: string): trect;
var
  i: integer;
  _x: integer;
  _y: integer;
  original: t_text_state;

  lineheight: integer;
  w: integer;

  temprect: trect;

  maxx, maxy: integer;

  charlength: integer;
  c: string;

  procedure render_char;
  begin

    charlength := UTF8CharacterLength(PChar(@formattedtext[i]));
    if charlength > 1 then
    begin
      setlength(c, charlength);
      copymemory(@c[1], @formattedtext[i], charlength);
      w := canvas.TextWidth(c);
    end
    else
    begin
      canvas.TextRect(rect, _x, _y, formattedtext[i]);
      w := canvas.TextWidth(formattedtext[i]);
    end;

    if canvas.brush.Color <> original.bgcolor then
    begin
      temprect := Classes.rect(_x, _y, _x + w, _y + lineheight);
      if temprect.left > rect.right then
      begin
        Inc(_x, w);

        maxx := max(maxx, _x);
        Inc(i);
        exit;
      end;
      if temprect.Right > rect.Right then temprect.right := rect.right;
      if temprect.Bottom > rect.bottom then temprect.bottom := rect.bottom;
      canvas.FillRect(temprect);
    end;

    if charlength > 1 then
      canvas.TextRect(rect, _x, _y, c)
    else
      canvas.TextRect(rect, _x, _y, formattedtext[i]);

    Inc(_x, w);
    maxx := max(maxx, _x);
    Inc(i, charlength);
  end;

begin
  i := 1;
  original.font := tfont.Create;
  original.font.Assign(canvas.font);
  original.bgcolor := canvas.brush.color;

  _x := x;
  _y := y;

  maxx := _x;
  maxy := _y;

  lineheight := canvas.GetTextHeight('AFgGjJ');

  while i <= length(formattedtext) do
  begin
    case formattedtext[i] of
      '[':
      begin

        if not handle_style_sequence(canvas, formattedtext, i) then
          render_char;
      end;

      #27:
      begin
        Inc(i);
        handle_escape_sequence(canvas, rect, formattedtext, original, i, _x, _y);

        maxx := max(maxx, _x);
        maxy := max(maxy, _y);
      end;

      #13:
      begin
        _x := x;
        Inc(_y, lineheight);
        maxy := max(maxy, _y);
        Inc(i);
      end;

      #10: Inc(i);
      else
        render_char;

    end;
  end;

  restore_original_state(canvas, original);
  original.font.Free;

  Result.left := x;
  Result.top := y;
  Result.right := maxx;
  Result.bottom := maxy + lineheight;
end;

end.
