
unit SynHighlighterAA;

{$IFDEF FPC}
  {$MODE OBJFPC}
{$ENDIF}

{$DEFINE SYNEDIT_INCLUDE}

{$IFdef MSWindows}
{$DEFINE SYN_WIN32}
{$ENDIF}

{$IFDEF VER130}
  {$DEFINE SYN_COMPILER_5}
  {$DEFINE SYN_DELPHI}
  {$DEFINE SYN_DELPHI_5}
{$ENDIF}

{$IFDEF VER125}
  {$DEFINE SYN_COMPILER_4}
  {$DEFINE SYN_CPPB}
  {$DEFINE SYN_CPPB_4}
{$ENDIF}

{$IFDEF VER120}
  {$DEFINE SYN_COMPILER_4}
  {$DEFINE SYN_DELPHI}
  {$DEFINE SYN_DELPHI_4}
{$ENDIF}

{$IFDEF VER110}
  {$DEFINE SYN_COMPILER_3}
  {$DEFINE SYN_CPPB}
  {$DEFINE SYN_CPPB_3}
{$ENDIF}

{$IFDEF VER100}
  {$DEFINE SYN_COMPILER_3}
  {$DEFINE SYN_DELPHI}
  {$DEFINE SYN_DELPHI_3}
{$ENDIF}

{$IFDEF VER93}
  {$DEFINE SYN_COMPILER_2}
  {$DEFINE SYN_CPPB}
  {$DEFINE SYN_CPPB_1}
{$ENDIF}

{$IFDEF VER90}
  {$DEFINE SYN_COMPILER_2}
  {$DEFINE SYN_DELPHI}
  {$DEFINE SYN_DELPHI_2}
{$ENDIF}

{$IFDEF SYN_COMPILER_2}
  {$DEFINE SYN_COMPILER_1_UP}
  {$DEFINE SYN_COMPILER_2_UP}
{$ENDIF}

{$IFDEF SYN_COMPILER_3}
  {$DEFINE SYN_COMPILER_1_UP}
  {$DEFINE SYN_COMPILER_2_UP}
  {$DEFINE SYN_COMPILER_3_UP}
{$ENDIF}

{$IFDEF SYN_COMPILER_4}
  {$DEFINE SYN_COMPILER_1_UP}
  {$DEFINE SYN_COMPILER_2_UP}
  {$DEFINE SYN_COMPILER_3_UP}
  {$DEFINE SYN_COMPILER_4_UP}
{$ENDIF}

{$IFDEF SYN_COMPILER_5}
  {$DEFINE SYN_COMPILER_1_UP}
  {$DEFINE SYN_COMPILER_2_UP}
  {$DEFINE SYN_COMPILER_3_UP}
  {$DEFINE SYN_COMPILER_4_UP}
  {$DEFINE SYN_COMPILER_5_UP}
{$ENDIF}

{$IFDEF SYN_DELPHI_2}
  {$DEFINE SYN_DELPHI_2_UP}
{$ENDIF}

{$IFDEF SYN_DELPHI_3}
  {$DEFINE SYN_DELPHI_2_UP}
  {$DEFINE SYN_DELPHI_3_UP}
{$ENDIF}

{$IFDEF SYN_DELPHI_4}
  {$DEFINE SYN_DELPHI_2_UP}
  {$DEFINE SYN_DELPHI_3_UP}
  {$DEFINE SYN_DELPHI_4_UP}
{$ENDIF}

{$IFDEF SYN_DELPHI_5}
  {$DEFINE SYN_DELPHI_2_UP}
  {$DEFINE SYN_DELPHI_3_UP}
  {$DEFINE SYN_DELPHI_4_UP}
  {$DEFINE SYN_DELPHI_5_UP}
{$ENDIF}

{$IFDEF SYN_CPPB_3}
  {$DEFINE SYN_CPPB_3_UP}
{$ENDIF}

{$IFDEF SYN_COMPILER_3_UP}
  {$DEFINE SYN_NO_COM_CLEANUP}
{$ENDIF}

{$IFDEF SYN_CPPB_3_UP}
  {$ObjExportAll On}
{$ENDIF}

{$IFDEF FPC}
  {$DEFINE SYN_COMPILER_1_UP}
  {$DEFINE SYN_COMPILER_2_UP}
  {$DEFINE SYN_COMPILER_3_UP}
  {$DEFINE SYN_COMPILER_4_UP}
  {$DEFINE SYN_DELPHI_2_UP}
  {$DEFINE SYN_DELPHI_3_UP}
  {$DEFINE SYN_DELPHI_4_UP}
  {$DEFINE SYN_DELPHI_5_UP}
  {$DEFINE SYN_LAZARUS}
{$ENDIF}

{$H+}

{$IFDEF SYN_COMPILER_3_UP}
{$IFNDEF SYN_LAZARUS}
{$DEFINE SYN_MBCSSUPPORT}
{$ENDIF}
{$ENDIF}

{$IFDEF SYN_DEVELOPMENT_CHECKS}

{$R+,Q+,S+,T+}

{$ENDIF}

interface

uses
  {$IFDEF SYN_CLX}
  QGraphics,
  QSynEditTypes,
  QSynEditHighlighter,
{$ELSE}
  {$ifdef darwin}
macport,  lcltype,
{$else}
  Windows,
  {$endif}
  Graphics,
  SynEditTypes,
  SynEditHighlighter,
  {$ENDIF}
  SysUtils,
  Classes,
  assemblerunit,
  LuaSyntax,
  SynHighlighterCpp,
  SynHighlighterPas;

type
  TtkTokenKind = (tkAsm, tkComment, tkIdentifier, tk_opcode, tkKey, tkNull, tkNumber,
    tkSpace, tkString, tkSymbol, tkUnknown, tkHex, tk_direc, tkChar,
    tkRegister, tk_try_except);

  TRangeState = (rsANil, rsAnsi, rs_ansi_asm, rsAsm, rsBor, rs_bor_asm, rsProperty,
    rs_exports, rsDirective, rs_directive_asm, rs_secondary_highlighter, rsUnKnown);

  TProcTableProc = procedure of object;

  PIdentFuncTableFunc = ^TIdentFuncTableFunc;
  TIdentFuncTableFunc = function: TtkTokenKind of object;

  t_auto_assembler_version = (dv_auto_assembler1, dv_auto_assembler2,
    dv_auto_assembler3, dv_auto_assembler4, dv_auto_assembler5,
    dv_auto_assembler6, dv_auto_assembler7, dv_auto_assembler8, dv_auto_assembler2005);

const
  last_auto_assembler_version = dv_auto_assembler2005;

type
  t_syn_custom_highlighter_helper = class helper for TSynCustomHighlighter
  public
    function load_from_registry_default(RootKey: HKEY; Key: string): boolean;
    function load_from_registry_default: boolean;
  end;

type
  t_syn_aa_syn = class(TSynCustomHighlighter)
  private
    f_current_secondary_highlighter: TSynCustomHighlighter;
    f_lua_syntax_highlighter: t_syn_lua_syn;
    f_cpp_syntax_highlighter: TSynCppSyn;
    f_fpc_syntax_highlighter: TSynPasSyn;

    f_line_ref: string;
    fAsmStart: boolean;
    fRange: TRangeState;
    fLine: pchar;
    fLineNumber: integer;
    fProcTable: array[#0..#255] of TProcTableProc;
    Run: longint;
    fStringLen: integer;
    fToIdent: pchar;
    fIdentFuncTable: array[0..222] of TIdentFuncTableFunc;
    fTokenPos: integer;
    FTokenID: TtkTokenKind;
    fStringAttri: TSynHighlighterAttributes;
    f_char_attri: TSynHighlighterAttributes;
    fNumberAttri: TSynHighlighterAttributes;
    fHexAttri: TSynHighlighterAttributes;
    fKeyAttri: TSynHighlighterAttributes;
    f_opcode_attri: TSynHighlighterAttributes;
    fSymbolAttri: TSynHighlighterAttributes;
    fAsmAttri: TSynHighlighterAttributes;
    fCommentAttri: TSynHighlighterAttributes;
    fDirecAttri: TSynHighlighterAttributes;
    fIdentifierAttri: TSynHighlighterAttributes;
    fSpaceAttri: TSynHighlighterAttributes;
    f_register_attri: TSynHighlighterAttributes;
    f_try_except_attri: TSynHighlighterAttributes;
    f_auto_assembler_version: t_auto_assembler_version;
    fPackageSource: boolean;
    function KeyHash(ToHash: pchar): integer;
    function KeyComp(const aKey: string): boolean;
    function Func6: TtkTokenKind;
    function Func8: TtkTokenKind;
    function Func9: TtkTokenKind;
    function Func10: TtkTokenKind;
    function Func11: TtkTokenKind;
    function Func12: TtkTokenKind;
    function Func13: TtkTokenKind;
    function Func14: TtkTokenKind;
    function Func15: TtkTokenKind;
    function Func16: TtkTokenKind;
    function Func18: TtkTokenKind;
    function Func21: TtkTokenKind;
    function Func23: TtkTokenKind;
    function Func25: TtkTokenKind;
    function Func26: TtkTokenKind;
    function Func27: TtkTokenKind;
    function Func28: TtkTokenKind;
    function Func30: TtkTokenKind;
    function Func31: TtkTokenKind;
    function Func32: TtkTokenKind;
    function Func33: TtkTokenKind;
    function Func35: TtkTokenKind;
    function Func36: TtkTokenKind;
    function Func39: TtkTokenKind;
    function Func40: TtkTokenKind;
    function Func42: TtkTokenKind;
    function Func43: TtkTokenKind;
    function Func44: TtkTokenKind;
    function Func45: TtkTokenKind;
    function Func46: TtkTokenKind;
    function Func47: TtkTokenKind;
    function Func50: TtkTokenKind;
    function Func52: TtkTokenKind;
    function Func53: TtkTokenKind;
    function Func54: TtkTokenKind;
    function Func55: TtkTokenKind;
    function Func59: TtkTokenKind;
    function Func62: TtkTokenKind;
    function Func65: TtkTokenKind;
    function Func68: TtkTokenKind;
    function Func81: TtkTokenKind;
    function Func82: TtkTokenKind;
    function Func84: TtkTokenKind;
    function Func92: TtkTokenKind;
    function Func99: TtkTokenKind;
    function Func101: TtkTokenKind;
    function Func108: TtkTokenKind;
    function Func117: TtkTokenKind;
    function Func123: TtkTokenKind;
    function Func124: TtkTokenKind;
    function Func125: TtkTokenKind;
    function Func180: TtkTokenKind;
    function Func187: TtkTokenKind;
    function Func222: TtkTokenKind;

    function AltFunc: TtkTokenKind;
    procedure InitIdent;
    function getfirsttoken(s: string): string;
    function IdentKind(MayBe: pchar): TtkTokenKind;
    procedure MakeMethodTables;
    procedure AddressOpProc;
    procedure AsciiCharProc;
    procedure AnsiProc;
    procedure BorProc;
    procedure lua_proc;
    procedure BraceOpenProc;
    procedure colon_or_greater_proc;
    procedure CRProc;
    procedure IdentProc;
    procedure IntegerProc;
    procedure LFProc;
    procedure LowerProc;
    procedure NullProc;
    procedure NumberProc;
    procedure PointProc;
    procedure RoundOpenProc;
    procedure SemicolonProc;
    procedure SlashProc;
    procedure SpaceProc;
    procedure StringProc;
    procedure SymbolProc;
    procedure UnknownProc;
    procedure set_auto_assembler_version(const Value: t_auto_assembler_version);
    procedure set_package_source(const Value: boolean);
  protected
    function GetIdentChars: TSynIdentChars; override;
    function GetSampleSource: string; override;
    function IsFilterStored: boolean; override;
  public
    class function GetCapabilities: TSynHighlighterCapabilities; override;
    class function GetLanguageName: string; override;
  public
    constructor Create(AOwner: TComponent); override;
    function GetDefaultAttribute(Index: integer): TSynHighlighterAttributes; override;
    function GetEol: boolean; override;
    function GetToken: string; override;
    {$IFDEF SYN_LAZARUS}
    procedure GetTokenEx(out TokenStart: PChar; out TokenLength: integer); override;
{$ENDIF}
    function GetTokenAttribute: TSynHighlighterAttributes; override;
    function GetTokenID: TtkTokenKind;
    function GetTokenKind: integer; override;
    function GetTokenPos: integer; override;
    procedure Next; override;
    procedure SetLine(const NewValue: string; LineNumber: integer); override;

    procedure ResetRange; override;
    function GetRange: Pointer; override;
    procedure SetRange(Value: Pointer); override;
    property IdentChars;

    function LoadFromRegistry(RootKey: HKEY; Key: string): boolean; override;
  published
    property AsmAttri: TSynHighlighterAttributes read fAsmAttri write fAsmAttri;
    property CommentAttri: TSynHighlighterAttributes read fCommentAttri write fCommentAttri;
    property DirectiveAttri: TSynHighlighterAttributes read fDirecAttri write fDirecAttri;
    property IdentifierAttri: TSynHighlighterAttributes
      read fIdentifierAttri write fIdentifierAttri;
    property opcode_attri: TSynHighlighterAttributes read f_opcode_attri write f_opcode_attri;
    property KeyAttri: TSynHighlighterAttributes read fKeyAttri write fKeyAttri;
    property register_attri: TSynHighlighterAttributes
      read f_register_attri write f_register_attri;
    property try_except_attri: TSynHighlighterAttributes
      read f_try_except_attri write f_try_except_attri;
    property NumberAttri: TSynHighlighterAttributes read fNumberAttri write fNumberAttri;
    property HexAttri: TSynHighlighterAttributes read fHexAttri write fHexAttri;
    property SpaceAttri: TSynHighlighterAttributes read fSpaceAttri write fSpaceAttri;
    property StringAttri: TSynHighlighterAttributes read fStringAttri write fStringAttri;
    property char_attri: TSynHighlighterAttributes read f_char_attri write f_char_attri;
    property SymbolAttri: TSynHighlighterAttributes read fSymbolAttri write fSymbolAttri;
    property auto_assembler_version: t_auto_assembler_version
      read f_auto_assembler_version write set_auto_assembler_version default
      last_auto_assembler_version;
    property PackageSource: boolean read fPackageSource write set_package_source default True;
  end;

procedure aa_add_extra_command(command: pchar);
procedure aa_remove_extra_command(command: pchar);
function is_extra_command(token: string): boolean;

implementation

uses
  {$IFDEF SYN_CLX}
  QSynEditStrConst;
{$ELSE}
  SynEditStrConst, registry, betterControls, mainunit2;
  {$ENDIF}

var
  Identifiers: array[#0..#255] of bytebool;
  mHashTable: array[#0..#255] of integer;

  extra_commands: TStringList;

function t_syn_custom_highlighter_helper.load_from_registry_default(RootKey: HKEY;
  Key: string): boolean;
var
  reg: TRegistry;
  i: integer;
begin
  reg := tregistry.Create;
  reg.RootKey := Rootkey;
  Result := False;

  if reg.OpenKey(Key, False) then
  begin
    Result := True;
    for i := 0 to AttrCount - 1 do
      Result := Result and Attribute[i].LoadFromRegistry(reg);
  end;

  reg.Free;

  if not Result then
  begin
    if self is TSynCppSyn then
    begin
      with TSynCppSyn(Self) do
      begin
        if should_apps_use_dark_mode then
        begin

          CommentAttri.Foreground := $ff00;
          CommentAttri.Style := [fsItalic];
          CommentAttri.StyleMask := [fsItalic];

          IdentifierAttri.Foreground := $ffff;
          InvalidAttri.Foreground := $ff;
          NumberAttri.Foreground := $ffff00;
          DirecAttri.Foreground := $5024b5;
          KeyAttri.Foreground := $e1af04;
          KeyAttri.Style := [fsBold];
          KeyAttri.StyleMask := [fsBold];
          StringAttri.Foreground := $c0dcc0;
          SymbolAttri.Foreground := $c0c0c0;
        end
        else
        begin
          CommentAttri.Foreground := $808000;
          CommentAttri.Style := [fsItalic];
          CommentAttri.StyleMask := [fsItalic];

          IdentifierAttri.Foreground := $364bc5;
          InvalidAttri.Foreground := $ff;
          NumberAttri.Foreground := $ff0000;
          DirecAttri.Foreground := $5024b5;
          KeyAttri.Foreground := $800000;
          KeyAttri.Style := [fsBold];
          KeyAttri.StyleMask := [fsBold];
          StringAttri.Foreground := $3de12f;
          SymbolAttri.Foreground := $808080;

        end;

      end;
    end;

  end;

  DefHighlightChange(self);
end;

function t_syn_custom_highlighter_helper.load_from_registry_default: boolean;
begin
  Result := load_from_registry_default(HKEY_CURRENT_USER,
    '\Software\' + strDebloatEngine + '\CPP Highlighter' + darkmodestring);
end;

procedure aa_add_extra_command(command: pchar);
begin
  if extra_commands = nil then
  begin
    extra_commands := TStringList.Create;
    extra_commands.Duplicates := dupIgnore;
    extra_commands.CaseSensitive := False;
  end;

  extra_commands.Add(command);
end;

procedure aa_remove_extra_command(command: pchar);
begin
  if extra_commands <> nil then
  begin
    if extra_commands.IndexOf(command) <> -1 then
      extra_commands.Delete(extra_commands.IndexOf(command));
    if extra_commands.Count = 0 then
      FreeAndNil(extra_commands);
  end;
end;

function is_extra_command(token: string): boolean;
begin
  Result := False;
  if extra_commands <> nil then
    Result := extra_commands.IndexOf(token) <> -1;
end;

procedure MakeIdentTable;
var
  I, J: char;
begin
  for I := #0 to #255 do
  begin
    case I of
      '_', '0'..'9', 'a'..'z', 'A'..'Z': Identifiers[I] := True;
      else
        Identifiers[I] := False;
    end;
    J := UpCase(I);
    case I of
      'a'..'z', 'A'..'Z', '_': mHashTable[I] := Ord(J) - 64;
      else
        mHashTable[char(I)] := 0;
    end;
  end;
end;

procedure t_syn_aa_syn.InitIdent;
var
  I: integer;
  pF: PIdentFuncTableFunc;
begin
  pF := PIdentFuncTableFunc(@fIdentFuncTable);
  for I := Low(fIdentFuncTable) to High(fIdentFuncTable) do begin
    pF^ :=
      {$IFDEF FPC}
@
      {$ENDIF}
      AltFunc;
    Inc(pF);
  end;
  fIdentFuncTable[6] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func6;
  fIdentFuncTable[8] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func8;
  fIdentFuncTable[9] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func9;
  fIdentFuncTable[10] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func10;
  fIdentFuncTable[11] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func11;
  fIdentFuncTable[12] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func12;
  fIdentFuncTable[13] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func13;
  fIdentFuncTable[14] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func14;
  fIdentFuncTable[15] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func15;
  fIdentFuncTable[16] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func16;
  fIdentFuncTable[18] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func18;
  fIdentFuncTable[21] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func21;
  fIdentFuncTable[23] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func23;
  fIdentFuncTable[25] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func25;
  fIdentFuncTable[26] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func26;
  fIdentFuncTable[27] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func27;
  fIdentFuncTable[28] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func28;
  fIdentFuncTable[30] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func30;
  fIdentFuncTable[31] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func31;
  fIdentFuncTable[32] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func32;
  fIdentFuncTable[33] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func33;
  fIdentFuncTable[35] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func35;
  fIdentFuncTable[36] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func36;
  fIdentFuncTable[39] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func39;
  fIdentFuncTable[40] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func40;
  fIdentFuncTable[42] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func42;
  fIdentFuncTable[43] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func43;
  fIdentFuncTable[44] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func44;
  fIdentFuncTable[45] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func45;
  fIdentFuncTable[46] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func46;
  fIdentFuncTable[47] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func47;
  fIdentFuncTable[50] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func50;
  fIdentFuncTable[52] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func52;
  fIdentFuncTable[53] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func53;
  fIdentFuncTable[54] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func54;
  fIdentFuncTable[55] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func55;
  fIdentFuncTable[59] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func59;
  fIdentFuncTable[62] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func62;
  fIdentFuncTable[65] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func65;
  fIdentFuncTable[68] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func68;
  fIdentFuncTable[81] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func81;
  fIdentFuncTable[82] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func82;
  fIdentFuncTable[84] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func84;
  fIdentFuncTable[92] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func92;
  fIdentFuncTable[99] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func99;
  fIdentFuncTable[101] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func101;
  fIdentFuncTable[108] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func108;
  fIdentFuncTable[117] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func117;
  fIdentFuncTable[123] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func123;
  fIdentFuncTable[124] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func124;
  fIdentFuncTable[125] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func125;
  fIdentFuncTable[180] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func180;
  fIdentFuncTable[187] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func187;
  fIdentFuncTable[222] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func222;
end;

function t_syn_aa_syn.KeyHash(ToHash: pchar): integer;
begin
  Result := 0;
  while ToHash^ in ['a'..'z', 'A'..'Z'] do
  begin
    Inc(Result, mHashTable[ToHash^]);
    Inc(ToHash);
  end;
  if ToHash^ in ['_', '0'..'9'] then Inc(ToHash);
  fStringLen := ToHash - fToIdent;
end;

function t_syn_aa_syn.KeyComp(const aKey: string): boolean;
var
  I: integer;
  Temp: pchar;
begin
  Temp := fToIdent;
  if Length(aKey) = fStringLen then
  begin
    Result := True;
    for i := 1 to fStringLen do
    begin
      if mHashTable[Temp^] <> mHashTable[aKey[i]] then
      begin
        Result := False;
        break;
      end;
      Inc(Temp);
    end;
  end else
    Result := False;
end;

function t_syn_aa_syn.Func6: TtkTokenKind;
var
  s: string;
begin
  Result := tkIdentifier;
  if KeyComp('db') then
  begin

    s := trim(copy(fline, 1, ftokenpos));
    if s = '' then
    begin
      s := lowercase(copy(trim(fToIdent), 1, 2));
      if (s = 'db') then
        Result := tkKey;

    end;
  end;

end;

function t_syn_aa_syn.Func8: TtkTokenKind;
var
  s: string;
begin
  Result := tkIdentifier;
  if KeyComp('dd') then
  begin

    s := trim(copy(fline, 1, ftokenpos));
    if s = '' then
    begin
      s := lowercase(copy(trim(fToIdent), 1, 2));
      if (s = 'dd') then
        Result := tkKey;

    end;
  end;

end;

function t_syn_aa_syn.Func9: TtkTokenKind;
begin
  if KeyComp('ah') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func10: TtkTokenKind;
begin
  if KeyComp('bh') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func11: TtkTokenKind;
begin
  if KeyComp('ch') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func12: TtkTokenKind;
begin
  if KeyComp('dh') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func13: TtkTokenKind;
begin
  if KeyComp('di') then Result := tkRegister
  else
  if KeyComp('al') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func14: TtkTokenKind;
begin
  if KeyComp('bl') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func15: TtkTokenKind;
begin
  if KeyComp('cl') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func16: TtkTokenKind;
begin
  if KeyComp('dl') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func18: TtkTokenKind;
begin
  if KeyComp('edi') then Result := tkRegister
  else
  if KeyComp('bp') then Result := tkRegister
  else
    {$ifdef cpu64}
    if KeyComp('r8') then Result := tkRegister else
    if KeyComp('r9') then Result := tkRegister else
    if KeyComp('r10') then Result := tkRegister else
    if KeyComp('r11') then Result := tkRegister else
    if KeyComp('r12') then Result := tkRegister else
    if KeyComp('r13') then Result := tkRegister else
    if KeyComp('r14') then Result := tkRegister else
    if KeyComp('r15') then Result := tkRegister else
{$endif}
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func21: TtkTokenKind;
begin
  if KeyComp('dq') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func23: TtkTokenKind;
begin
  if KeyComp('ebp') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func25: TtkTokenKind;
begin
  if KeyComp('ax') then Result := tkRegister
  else
  if KeyComp('ip') then Result := tkRegister
  else
    {$ifdef cpu64}
      if KeyComp('dil') then Result := tkRegister else
{$endif}
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func26: TtkTokenKind;
begin
  if KeyComp('bx') then Result := tkRegister
  else
  if KeyComp('mm0') then Result := tkRegister
  else
  if KeyComp('mm1') then Result := tkRegister
  else
  if KeyComp('mm2') then Result := tkRegister
  else
  if KeyComp('mm3') then Result := tkRegister
  else
  if KeyComp('mm4') then Result := tkRegister
  else
  if KeyComp('mm5') then Result := tkRegister
  else
  if KeyComp('mm6') then Result := tkRegister
  else
  if KeyComp('mm7') then Result := tkRegister
  else
    {$ifdef cpu64}
  if KeyComp('mm8') then Result := tkRegister else
  if KeyComp('mm9') then Result := tkRegister else
  if KeyComp('mm10') then Result := tkRegister else
  if KeyComp('mm11') then Result := tkRegister else
  if KeyComp('mm12') then Result := tkRegister else
  if KeyComp('mm13') then Result := tkRegister else
  if KeyComp('mm14') then Result := tkRegister else
  if KeyComp('mm15') then Result := tkRegister else
{$endif}

    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func27: TtkTokenKind;
begin
  if KeyComp('cx') then Result := tkRegister
  else
  if KeyComp('dw') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func28: TtkTokenKind;
begin
  if KeyComp('dx') then Result := tkRegister
  else
  if KeyComp('si') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func30: TtkTokenKind;
begin
  if KeyComp('eax') then Result := tkRegister
  else
  if KeyComp('eip') then Result := tkRegister
  else
    {$ifdef cpu64}
      if KeyComp('bpl') then Result := tkRegister else
{$endif}
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func31: TtkTokenKind;
begin
  if KeyComp('ebx') then Result := tkRegister
  else
    {$ifdef cpu64}
    if KeyComp('rdi') then Result := tkRegister else
{$endif}
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func32: TtkTokenKind;
begin
  if KeyComp('Label') then Result := tkKey
  else
  if KeyComp('ecx') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func33: TtkTokenKind;
begin
  if KeyComp('edx') then Result := tkRegister
  else
  if KeyComp('esi') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func35: TtkTokenKind;
begin
  if KeyComp('sp') then Result := tkRegister
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func36: TtkTokenKind;
begin
  {$ifdef cpu64}
  if KeyComp('rbp') then Result := tkRegister else
{$endif}
  Result := tkIdentifier;
end;

function t_syn_aa_syn.Func39: TtkTokenKind;
begin
  if KeyComp('enable') then Result := tkspace
  else
  if KeyComp('jmp1') then Result := tk_opcode
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func40: TtkTokenKind;
begin
  if KeyComp('esp') then Result := tkRegister
  else
    {$ifdef cpu64}
    if KeyComp('sil') then Result := tkRegister else
{$endif}
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func42: TtkTokenKind;
begin
  if KeyComp('ends') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func43: TtkTokenKind;
begin
  {$ifdef cpu64}
  if KeyComp('rax') then Result := tkRegister else
    if KeyComp('rip') then Result := tkRegister else
{$endif}
  if KeyComp('alloc') then Result := tkKey
  else
  if KeyComp('define') then Result := tkKey
  else
  if KeyComp('align') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func44: TtkTokenKind;
begin
  {$ifdef cpu64}
  if KeyComp('rbx') then Result := tkRegister else
{$endif}
  if KeyComp('resb') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func45: TtkTokenKind;
begin
  {$ifdef cpu64}
  if KeyComp('rcx') then Result := tkRegister else
{$endif}
  Result := tkIdentifier;
end;

function t_syn_aa_syn.Func46: TtkTokenKind;
begin
  {$ifdef cpu64}
  if KeyComp('rdx') then Result := tkRegister else
  if KeyComp('rsi') then Result := tkRegister else
{$endif}
  if KeyComp('resd') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func47: TtkTokenKind;
begin
  {$ifdef cpu64}
  if KeyComp('spl') then Result := tkRegister else
{$endif}
  Result := tkIdentifier;
end;

function t_syn_aa_syn.Func50: TtkTokenKind;
begin
  if KeyComp('xmm0') then Result := tkRegister
  else
  if KeyComp('xmm1') then Result := tkRegister
  else
  if KeyComp('xmm2') then Result := tkRegister
  else
  if KeyComp('xmm3') then Result := tkRegister
  else
  if KeyComp('xmm4') then Result := tkRegister
  else
  if KeyComp('xmm5') then Result := tkRegister
  else
  if KeyComp('xmm6') then Result := tkRegister
  else
  if KeyComp('xmm7') then Result := tkRegister
  else
    {$ifdef cpu64}
  if KeyComp('xmm8') then Result := tkRegister else
  if KeyComp('xmm9') then Result := tkRegister else
  if KeyComp('xmm10') then Result := tkRegister else
  if KeyComp('xmm11') then Result := tkRegister else
  if KeyComp('xmm12') then Result := tkRegister else
  if KeyComp('xmm13') then Result := tkRegister else
  if KeyComp('xmm14') then Result := tkRegister else
  if KeyComp('xmm15') then Result := tkRegister else
{$endif}
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func52: TtkTokenKind;
begin
  if KeyComp('dealloc') then Result := tkKey
  else
  if KeyComp('disable') then Result := tkspace
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func53: TtkTokenKind;
begin
  {$ifdef cpu64}
  if KeyComp('rsp') then Result := tkRegister else
{$endif}
  Result := tkIdentifier;
end;

function t_syn_aa_syn.Func54: TtkTokenKind;
begin
  if KeyComp('kalloc') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func55: TtkTokenKind;
begin
  if KeyComp('aobscan') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func59: TtkTokenKind;
begin
  if KeyComp('readmem') then Result := tkKey
  else
  if KeyComp('resq') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func62: TtkTokenKind;
begin
  if KeyComp('luacall') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func65: TtkTokenKind;
begin
  if KeyComp('resw') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func68: TtkTokenKind;
begin
  if KeyComp('include') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func81: TtkTokenKind;
begin
  if KeyComp('allocnx') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func82: TtkTokenKind;
begin
  if KeyComp('assert') then Result := tkKey
  else
  if KeyComp('allocxo') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func84: TtkTokenKind;
begin
  if KeyComp('aobscanex') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func92: TtkTokenKind;
begin
  if KeyComp('globalalloc') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func99: TtkTokenKind;
begin
  if KeyComp('reassemble') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func101: TtkTokenKind;
begin
  if KeyComp('loadbinary') then Result := tkKey
  else
  if KeyComp('fullaccess') then Result := tkKey
  else
  if KeyComp('struct') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func108: TtkTokenKind;
begin
  if KeyComp('createthread') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func117: TtkTokenKind;
begin
  if KeyComp('loadlibrary') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func123: TtkTokenKind;
begin
  if KeyComp('aobscanregion') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func124: TtkTokenKind;
begin
  if KeyComp('endstruct') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func125: TtkTokenKind;
begin
  if KeyComp('aobscanmodule') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func180: TtkTokenKind;
begin
  if KeyComp('createthreadandwait') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func187: TtkTokenKind;
begin
  if KeyComp('registersymbol') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.Func222: TtkTokenKind;
begin
  if KeyComp('unregistersymbol') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_aa_syn.AltFunc: TtkTokenKind;
begin
  Result := tkIdentifier;
end;

function t_syn_aa_syn.getfirsttoken(s: string): string;
var
  i: integer;
begin
  Result := s;
  for i := 1 to length(s) do
  begin
    if (s[i] = '(') or (s[i] = ' ') or (s[i] = #9) or (s[i] = ',') or (s[i] = #10) or (s[i] = #13) then
    begin
      Result := copy(s, 1, i - 1);
      exit;
    end;
  end;
end;

function t_syn_aa_syn.IdentKind(MayBe: pchar): TtkTokenKind;
var
  HashKey: integer;
  ft: string;
begin
  fToIdent := MayBe;
  HashKey := KeyHash(MayBe);
  if HashKey < 223 then Result := fIdentFuncTable[HashKey]
  {$IFDEF FPC}
()
  {$ENDIF}
  else
    Result := tkIdentifier;

  if (Result = tkIdentifier) then
  begin
    ft := getfirsttoken(maybe);
    if get_opcodes_index(ft) <> -1 then
      Result := tk_opcode
    else
    if is_extra_command(ft) then
      Result := tkKey;
  end;

end;

procedure t_syn_aa_syn.MakeMethodTables;
var
  I: char;
begin
  for I := #0 to #255 do
    case I of
      #0: fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          NullProc;
      #10: fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          LFProc;
      #13: fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          CRProc;
      #1..#9, #11, #12, #14..#32:
        fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          SpaceProc;
      '#': fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          IntegerProc;
      #39: fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          StringProc;
      '0'..'9', 'A'..'F', 'a'..'f': fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          NumberProc;
      'G'..'Z', 'g'..'z', '_':
        fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          IdentProc;
      '{': fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          BraceOpenProc;
      '}', '!', '"', '%', '&', '('..'/', ':'..'@', '['..'^', '`', '~':
      begin
        case I of
          '(': fProcTable[I] :=
              {$IFDEF FPC}
@
              {$ENDIF}
              RoundOpenProc;
          '.': fProcTable[I] :=
              {$IFDEF FPC}
@
              {$ENDIF}
              PointProc;
          ';': fProcTable[I] :=
              {$IFDEF FPC}
@
              {$ENDIF}
              SemicolonProc;
          '/': fProcTable[I] :=
              {$IFDEF FPC}
@
              {$ENDIF}
              SlashProc;
          ':', '>': fProcTable[I] :=
              {$IFDEF FPC}
@
              {$ENDIF}
              colon_or_greater_proc;
          '<': fProcTable[I] :=
              {$IFDEF FPC}
@
              {$ENDIF}
              LowerProc;
          '@': fProcTable[I] :=
              {$IFDEF FPC}
@
              {$ENDIF}
              AddressOpProc;
          else
            fProcTable[I] :=
              {$IFDEF FPC}
@
              {$ENDIF}
              SymbolProc;
        end;
      end;
      else
        fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          UnknownProc;
    end;
end;

constructor t_syn_aa_syn.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  f_auto_assembler_version := last_auto_assembler_version;
  fPackageSource := True;

  fAsmAttri := TSynHighlighterAttributes.Create('{$ASM}');
  fAsmAttri.Foreground := clred;

  fCommentAttri := TSynHighlighterAttributes.Create(SYNS_AttrComment);
  fCommentAttri.Style := [fsItalic];
  if should_apps_use_dark_mode() then
    fCommentAttri.Foreground := $ff7f00
  else
    fCommentAttri.Foreground := clBlue;

  AddAttribute(fCommentAttri);

  fDirecAttri := TSynHighlighterAttributes.Create(SYNS_AttrDirective);
  fDirecAttri.Style := [fsItalic];
  AddAttribute(fDirecAttri);

  fIdentifierAttri := TSynHighlighterAttributes.Create(SYNS_AttrIdentifier);
  AddAttribute(fIdentifierAttri);

  f_opcode_attri := TSynHighlighterAttributes.Create('Mnemonic');
  f_opcode_attri.Style := [fsBold];
  AddAttribute(f_opcode_attri);

  fKeyAttri := TSynHighlighterAttributes.Create(SYNS_AttrReservedWord);
  fKeyAttri.Foreground := $101080;
  fKeyAttri.Style := [fsBold];
  AddAttribute(fKeyAttri);

  f_register_attri := TSynHighlighterAttributes.Create('Register');
  f_register_attri.Style := [fsBold];
  f_register_attri.Foreground := $0080f0;
  AddAttribute(f_register_attri);

  f_try_except_attri := TSynHighlighterAttributes.Create('Try/Except');
  f_try_except_attri.Style := [fsBold, fsUnderline];
  f_try_except_attri.Foreground := $0080f0;
  AddAttribute(f_try_except_attri);

  fNumberAttri := TSynHighlighterAttributes.Create(SYNS_AttrNumber);
  fNumberAttri.Foreground := clGreen;
  AddAttribute(fNumberAttri);

  fHexAttri := TSynHighlighterAttributes.Create(SYNS_AttrHexadecimal);
  fHexAttri.Foreground := clGreen;
  AddAttribute(fHexAttri);

  fSpaceAttri := TSynHighlighterAttributes.Create(SYNS_AttrSpace);
  if should_apps_use_dark_mode then
    fSpaceAttri.Foreground := $9f7f1f
  else
    fSpaceAttri.Foreground := clNavy;
  AddAttribute(fSpaceAttri);

  fStringAttri := TSynHighlighterAttributes.Create(SYNS_AttrString);
  fStringAttri.Foreground := clRed;

  AddAttribute(fStringAttri);
  f_char_attri := TSynHighlighterAttributes.Create(SYNS_AttrCharacter);
  AddAttribute(f_char_attri);

  fSymbolAttri := TSynHighlighterAttributes.Create(SYNS_AttrSymbol);
  AddAttribute(fSymbolAttri);

  SetAttributesOnChange(
    {$IFDEF FPC}
@
    {$ENDIF}
    DefHighlightChange);

  InitIdent;
  MakeMethodTables;
  fRange := rsUnknown;
  fAsmStart := False;
  fDefaultFilter := SYNS_FilterPascal;
end;

procedure t_syn_aa_syn.SetLine(const NewValue: string; LineNumber: integer);
begin
  if fRange = rs_secondary_highlighter then
    f_current_secondary_highlighter.SetLine(NewValue, LineNumber);

  f_line_ref := NewValue;
  fLine := PChar(f_line_ref);
  Run := 0;
  fLineNumber := LineNumber;

  if fRange <> rs_secondary_highlighter then
    Next;
end;

procedure t_syn_aa_syn.AddressOpProc;
begin
  fTokenID := tkSymbol;
  Inc(Run);
  if fLine[Run] = '@' then Inc(Run);
end;

procedure t_syn_aa_syn.AsciiCharProc;
begin
  fTokenID := tkChar;
  Inc(Run);
  while FLine[Run] in ['0'..'9', '$', 'A'..'F', 'a'..'f'] do
    Inc(Run);
end;

procedure t_syn_aa_syn.BorProc;
begin
  case fLine[Run] of
    #0: NullProc;
    #10: LFProc;
    #13: CRProc;
    else
    begin
      if fRange in [rsDirective, rs_directive_asm] then
        fTokenID := tk_direc
      else
        fTokenID := tkComment;
      repeat
        if fLine[Run] = '}' then
        begin
          Inc(Run);
          if fRange in [rs_bor_asm, rs_directive_asm] then
            fRange := rsAsm
          else
            fRange := rsUnKnown;
          break;
        end;
        Inc(Run);
      until fLine[Run] in [#0, #10, #13];
    end;
  end;
end;

procedure t_syn_aa_syn.lua_proc;
begin
  fTokenID := tkComment;
  if uppercase(fLine) = '{$ASM}' then
  begin
    Inc(run, 6);
    fTokenID := tkAsm;
    fRange := rsUnKnown;
  end
  else
  begin

    f_current_secondary_highlighter.Next;

  end;
end;

procedure t_syn_aa_syn.BraceOpenProc;
var
  i, l: integer;
  change_highlighter: (chl_no, chl_lua, chl_pascal, chlCPP);
  braceend: integer;
begin
  change_highlighter := chl_no;
  braceend := 0;

  l := StrLen(fLine);
  if (Run = 0) and (l >= 6) and (fLine[1] = '$') and (uppercase(fLine[2]) = 'L') and
    (uppercase(fLine[3]) = 'U') and (uppercase(fLine[4]) = 'A') then
  begin
    braceend := length(fline);
    if (fLine[5] = '}') then
    begin
      change_highlighter := chl_lua;
      braceend := 5;
    end
    else
    begin
      if l >= 9 then
      begin
        if (uppercase(fLine[5]) = 'C') and (uppercase(fLine[6]) = 'O') and
          (uppercase(fLine[7]) = 'D') and (uppercase(fLine[8]) = 'E') then
        begin
          if (fLine[9] in ['}', ' ']) then
            for i := 9 to l do
              if fline[i] = '}' then
              begin
                change_highlighter := chl_lua;
                braceend := i;
                break;
              end;
        end;
      end;
    end;
  end;

  if (Run = 0) and (l >= 8) and (fLine[1] = '$') and (uppercase(fLine[2]) = 'C') and
    (uppercase(fLine[3]) = 'C') and (uppercase(fLine[4]) = 'O') and
    (uppercase(fLine[5]) = 'D') and (uppercase(fLine[6]) = 'E') then
  begin
    if (fLine[7] in ['}', ' ']) then
      for i := 7 to l do
        if fline[i] = '}' then
        begin
          change_highlighter := chlCPP;
          braceend := i;
          break;
        end;
  end;

  if (Run = 0) and (l >= 4) and (fLine[1] = '$') and (uppercase(fLine[2]) = 'C') then
  begin
    if (fLine[3] in ['}', ' ']) then
      for i := 3 to l do
        if fline[i] = '}' then
        begin
          change_highlighter := chlCPP;
          braceend := i;
          break;
        end;
  end;

  if change_highlighter <> chl_no then
  begin
    Inc(run, braceend);
    FTokenID := tkAsm;

    case change_highlighter of
      chl_lua:
      begin
        if f_lua_syntax_highlighter = nil then
        begin
          f_lua_syntax_highlighter := t_syn_lua_syn.Create(self);
          f_lua_syntax_highlighter.LoadFromRegistry(HKEY_CURRENT_USER,
            '\Software\' + strDebloatEngine + '\Lua Highlighter' + darkmodestring);
        end;
        f_current_secondary_highlighter := f_lua_syntax_highlighter;
      end;

      chl_pascal:
      begin
        if f_fpc_syntax_highlighter = nil then
        begin
          f_fpc_syntax_highlighter := TSynPasSyn.Create(self);
          f_fpc_syntax_highlighter.LoadFromRegistry(HKEY_CURRENT_USER,
            '\Software\' + strDebloatEngine + '\Pascal Highlighter' + darkmodestring);
        end;
        f_current_secondary_highlighter := f_fpc_syntax_highlighter;
      end;

      chlCPP:
      begin
        if f_cpp_syntax_highlighter = nil then
        begin
          f_cpp_syntax_highlighter := TSynCppSyn.Create(self);

          f_cpp_syntax_highlighter.load_from_registry_default(HKEY_CURRENT_USER,
            '\Software\' + strDebloatEngine + '\CPP Highlighter' + darkmodestring);

        end;
        f_current_secondary_highlighter := f_cpp_syntax_highlighter;
      end;
    end;

    f_current_secondary_highlighter.AttachToLines(CurrentLines);
    f_current_secondary_highlighter.CurrentLines := CurrentLines;
    f_current_secondary_highlighter.StartAtLineIndex(fLineNumber);

    fRange := rs_secondary_highlighter;
    exit;
  end;

  if (Run = 0) and (l >= 6) and (fLine[Run + 1] = '$') and (uppercase(fLine[Run + 2]) = 'A') and
    (uppercase(fLine[Run + 3]) = 'S') and (uppercase(fLine[Run + 4]) = 'M') and
    (fLine[Run + 5] = '}') then
  begin
    FTokenID := tkIdentifier;
    Inc(run, 5);
    exit;
  end
  else
  if (Run = 0) and (l >= 9) and (fLine[Run + 1] = '$') and (uppercase(fLine[Run + 2]) = 'S') and
    (uppercase(fLine[Run + 3]) = 'T') and (uppercase(fLine[Run + 4]) = 'R') and
    (uppercase(fLine[Run + 5]) = 'I') and (uppercase(fLine[Run + 6]) = 'C') and
    (uppercase(fLine[Run + 7]) = 'T') and (fLine[Run + 8] = '}') then
  begin
    FTokenID := tkIdentifier;
    Inc(run, 8);
    exit;
  end
  else
  if (Run = 0) and (l >= 6) and (fLine[Run + 1] = '$') and (uppercase(fLine[Run + 2]) = 'T') and
    (uppercase(fLine[Run + 3]) = 'R') and (uppercase(fLine[Run + 4]) = 'Y') and
    (fLine[Run + 5] = '}') then
  begin
    FTokenID := tk_try_except;
    Inc(run, 6);
    exit;
  end
  else
  if (Run = 0) and (l >= 9) and (fLine[Run + 1] = '$') and (uppercase(fLine[Run + 2]) = 'E') and
    (uppercase(fLine[Run + 3]) = 'X') and (uppercase(fLine[Run + 4]) = 'C') and
    (uppercase(fLine[Run + 5]) = 'E') and (uppercase(fLine[Run + 6]) = 'P') and
    (uppercase(fLine[Run + 7]) = 'T') and (fLine[Run + 8] = '}') then
  begin
    FTokenID := tk_try_except;
    Inc(run, 9);
    exit;
  end
  else
  begin
    if fRange = rsAsm then
      fRange := rs_bor_asm
    else
      fRange := rsBor;

  end;
  BorProc;
end;

procedure t_syn_aa_syn.colon_or_greater_proc;
begin
  fTokenID := tkSymbol;
  Inc(Run);
  if fLine[Run] = '=' then Inc(Run);
end;

procedure t_syn_aa_syn.CRProc;
begin
  fTokenID := tkSpace;
  Inc(Run);
  if fLine[Run] = #10 then
    Inc(Run);
end;

procedure t_syn_aa_syn.IdentProc;
begin
  fTokenID := IdentKind((fLine + Run));
  Inc(Run, fStringLen);
  while Identifiers[fLine[Run]] do
    Inc(Run);
end;

procedure t_syn_aa_syn.IntegerProc;
begin
  Inc(Run);
  fTokenID := tkHex;
  while FLine[Run] in ['0'..'9', 'A'..'F', 'a'..'f'] do
    Inc(Run);
end;

procedure t_syn_aa_syn.LFProc;
begin
  fTokenID := tkSpace;
  Inc(Run);
end;

procedure t_syn_aa_syn.LowerProc;
begin
  fTokenID := tkSymbol;
  Inc(Run);
  if fLine[Run] in ['=', '>'] then
    Inc(Run);
end;

procedure t_syn_aa_syn.NullProc;
begin
  fTokenID := tkNull;
end;

procedure t_syn_aa_syn.NumberProc;
begin
  fTokenID := IdentKind((fLine + Run));

  if fTokenID = tkIdentifier then
  begin
    Inc(Run);
    fTokenID := tkNumber;
    while FLine[Run] in ['0'..'9', '.', 'a'..'f', 'A'..'F'] do
    begin
      Inc(Run);
    end;

    if ((FLine[Run] > 'G') and (FLine[Run] <= 'Z')) or ((FLine[Run] >= 'g') and (FLine[Run] <= 'z')) then
      fTokenID := tkIdentifier;
  end
  else
  begin
    Inc(Run, fStringLen);
    while Identifiers[fLine[Run]] do Inc(Run);
  end;
end;

procedure t_syn_aa_syn.PointProc;
begin
  fTokenID := tkSymbol;
  Inc(Run);
  if fLine[Run] in ['.', ')'] then
    Inc(Run);
end;

procedure t_syn_aa_syn.AnsiProc;
begin
  case fLine[Run] of
    #0: NullProc;
    #10: LFProc;
    #13: CRProc;
    else
      fTokenID := tkComment;
      repeat
        if (fLine[Run] = '*') and (fLine[Run + 1] = '/') then begin
          Inc(Run, 2);
          if fRange = rs_ansi_asm then
            fRange := rsAsm
          else
            fRange := rsUnKnown;
          break;
        end;
        Inc(Run);
      until fLine[Run] in [#0, #10, #13];
  end;
end;

procedure t_syn_aa_syn.RoundOpenProc;
begin
  Inc(Run);
  case fLine[Run] of
    '.':
    begin
      Inc(Run);
      fTokenID := tkSymbol;
    end;
    else
      fTokenID := tkSymbol;
  end;
end;

procedure t_syn_aa_syn.SemicolonProc;
begin
  Inc(Run);
  fTokenID := tkSymbol;
  if fRange in [rsProperty, rs_exports] then
    fRange := rsUnknown;
end;

procedure t_syn_aa_syn.SlashProc;
begin

  Inc(Run);
  if fLine[Run] = '/' then
  begin
    fTokenID := tkComment;
    repeat
      Inc(Run);
    until fLine[Run] in [#0, #10, #13];
  end
  else
  if fline[run] = '*' then
  begin
    begin
      Inc(Run);
      if fRange = rsAsm then
        fRange := rs_ansi_asm
      else
        fRange := rsAnsi;
      fTokenID := tkComment;
      if not (fLine[Run] in [#0, #10, #13]) then
        AnsiProc;
    end;
  end
  else
    fTokenID := tkSymbol;

end;

procedure t_syn_aa_syn.SpaceProc;
begin
  Inc(Run);
  fTokenID := tkSpace;
  while FLine[Run] in [#1..#9, #11, #12, #14..#32] do Inc(Run);
end;

procedure t_syn_aa_syn.StringProc;
begin
  fTokenID := tkString;
  Inc(Run);
  while not (fLine[Run] in [#0, #10, #13]) do begin
    if fLine[Run] = #39 then begin
      Inc(Run);
      if fLine[Run] <> #39 then
        break;
    end;
    Inc(Run);
  end;
end;

procedure t_syn_aa_syn.SymbolProc;
begin
  Inc(Run);
  fTokenID := tkSymbol;
end;

procedure t_syn_aa_syn.UnknownProc;
var
  utf8len: integer;
begin
  {$IFDEF SYN_MBCSSUPPORT}
  if FLine[Run] in LeadBytes then
    Inc(Run, 2)
  else
{$ENDIF}

  fTokenID := tkUnknown;
  if Ord(fline[run]) > $80 then
  begin
    utf8len := Utf8CodePointLen(@fline[run], length(fline) - run, False);
    if utf8len = 0 then
      utf8len := 2;

    Inc(Run, utf8len);
  end
  else
    Inc(run);
end;

procedure t_syn_aa_syn.Next;
begin
  fAsmStart := False;
  fTokenPos := Run;
  case fRange of
    rsAnsi, rs_ansi_asm:
      AnsiProc;
    rsBor, rs_bor_asm, rsDirective, rs_directive_asm:
      BorProc;
    rs_secondary_highlighter:
      lua_proc;
    else
      fProcTable[fLine[Run]];
  end;
end;

function t_syn_aa_syn.GetDefaultAttribute(Index: integer): TSynHighlighterAttributes;
begin
  if fRange = rs_secondary_highlighter then
  begin
    if f_current_secondary_highlighter is t_syn_lua_syn then
      exit(t_syn_lua_syn(f_current_secondary_highlighter).GetDefaultAttribute(index));
    if f_current_secondary_highlighter is TSynCppSyn then
      exit(TSynCppSyn(f_current_secondary_highlighter).GetDefaultAttribute(index));
    if f_current_secondary_highlighter is TSynPasSyn then
      exit(TSynPasSyn(f_current_secondary_highlighter).GetDefaultAttribute(index));
    exit(nil);
  end;

  case Index of
    SYN_ATTR_COMMENT: Result := fCommentAttri;
    SYN_ATTR_IDENTIFIER: Result := fIdentifierAttri;
    SYN_ATTR_KEYWORD: Result := fKeyAttri;
    SYN_ATTR_STRING: Result := fStringAttri;
    SYN_ATTR_WHITESPACE: Result := fSpaceAttri;
    SYN_ATTR_SYMBOL: Result := fSymbolAttri;
    else
      Result := nil;
  end;
end;

function t_syn_aa_syn.GetEol: boolean;
begin
  if fRange = rs_secondary_highlighter then
    Result := f_current_secondary_highlighter.GetEol
  else
    Result := fTokenID = tkNull;
end;

function t_syn_aa_syn.GetToken: string;
var
  Len: longint;
begin
  if frange = rs_secondary_highlighter then
  begin
    Result := f_current_secondary_highlighter.GetToken;
    exit;
  end;

  Result := '';
  Len := Run - fTokenPos;
  SetString(Result, (FLine + fTokenPos), Len);
end;

{$IFDEF SYN_LAZARUS}
procedure t_syn_aa_syn.GetTokenEx(out TokenStart: PChar;
  out TokenLength: integer);
begin
  if fRange=rs_secondary_highlighter then
  begin
    f_current_secondary_highlighter.GetTokenEx(tokenstart, TokenLength);

    if uppercase(tokenstart)='{$ASM}' then
    begin
      tokenlength:=0;
      fRange:=rsANil;
    end;

    exit;
  end;

  TokenLength:=Run-fTokenPos;
  TokenStart:=FLine + fTokenPos;
end;
{$ENDIF}

function t_syn_aa_syn.GetTokenID: TtkTokenKind;
begin
  if frange = rs_secondary_highlighter then
  begin
    if f_current_secondary_highlighter is t_syn_lua_syn then
      exit(TtkTokenKind(t_syn_lua_syn(f_current_secondary_highlighter).GetTokenID));
    if f_current_secondary_highlighter is TSynCppSyn then
      exit(TtkTokenKind(TSynCppSyn(f_current_secondary_highlighter).GetTokenID));
    if f_current_secondary_highlighter is TSynPasSyn then
      exit(TtkTokenKind(TSynPasSyn(f_current_secondary_highlighter).GetTokenID));
    exit(TtkTokenKind(0));
  end;

  if not fAsmStart and (fRange = rsAsm) and not
    (fTokenId in [tkNull, tkComment, tk_direc, tkSpace]) then
    Result := tkAsm
  else
    Result := fTokenId;
end;

function t_syn_aa_syn.GetTokenAttribute: TSynHighlighterAttributes;
begin
  if fRange = rs_secondary_highlighter then
    exit(f_current_secondary_highlighter.GetTokenAttribute);

  case GetTokenID of
    tkAsm: Result := fAsmAttri;
    tkComment: Result := fCommentAttri;
    tk_direc: Result := fDirecAttri;
    tkIdentifier: Result := fIdentifierAttri;
    tk_opcode: Result := f_opcode_attri;
    tkKey: Result := fKeyAttri;
    tkRegister: Result := f_register_attri;
    tkNumber: Result := fNumberAttri;
    tkHex: Result := fHexAttri;
    tkSpace: Result := fSpaceAttri;
    tkString: Result := fStringAttri;
    tkChar: Result := f_char_attri;
    tkSymbol: Result := fSymbolAttri;
    tk_try_except: Result := f_try_except_attri;
    tkUnknown: Result := fSymbolAttri;
    else
      Result := fCommentAttri;
  end;
end;

function t_syn_aa_syn.GetTokenKind: integer;
begin
  if frange = rs_secondary_highlighter then
    Result := f_current_secondary_highlighter.GetTokenKind
  else
    Result := Ord(GetTokenID);
end;

function t_syn_aa_syn.GetTokenPos: integer;
begin
  if frange = rs_secondary_highlighter then
    Result := f_current_secondary_highlighter.GetTokenPos
  else
    Result := fTokenPos;
end;

function t_syn_aa_syn.GetRange: Pointer;
begin
  if frange = rs_secondary_highlighter then
    Result := pointer(PtruInt(f_current_secondary_highlighter.GetRange) + $1000)
  else
    Result := Pointer(PtruInt(fRange));
end;

procedure t_syn_aa_syn.SetRange(Value: Pointer);
begin
  if ptruint(Value) >= $1000 then
  begin
    f_current_secondary_highlighter.SetRange(pointer(ptruint(Value) - $1000));
    frange := rs_secondary_highlighter;
  end
  else
    fRange := TRangeState(PtrUInt(Value));
end;

procedure t_syn_aa_syn.ResetRange;
begin
  fRange := rsUnknown;

end;

function t_syn_aa_syn.GetIdentChars: TSynIdentChars;
begin
  Result := TSynValidStringChars;
end;

function t_syn_aa_syn.GetSampleSource: string;
begin
  Result := 'NYI'#13#10;
end;

class function t_syn_aa_syn.GetLanguageName: string;
begin
  Result := SYNS_LangPascal;
end;

class function t_syn_aa_syn.GetCapabilities: TSynHighlighterCapabilities;
begin
  Result := inherited GetCapabilities + [hcUserSettings];
end;

function t_syn_aa_syn.IsFilterStored: boolean;
begin
  Result := fDefaultFilter <> SYNS_FilterPascal;
end;

procedure t_syn_aa_syn.set_auto_assembler_version(const Value: t_auto_assembler_version);
begin
  if f_auto_assembler_version <> Value then
  begin
    f_auto_assembler_version := Value;
    if (f_auto_assembler_version < dv_auto_assembler3) and fPackageSource then
      fPackageSource := False;
    DefHighlightChange(Self);
  end;
end;

procedure t_syn_aa_syn.set_package_source(const Value: boolean);
begin
  if fPackageSource <> Value then
  begin
    fPackageSource := Value;
    if fPackageSource and (f_auto_assembler_version < dv_auto_assembler3) then
      f_auto_assembler_version := dv_auto_assembler3;
    DefHighlightChange(Self);
  end;
end;

function t_syn_aa_syn.LoadFromRegistry(RootKey: HKEY; Key: string): boolean;
var
  reg: TRegistry;
  i: integer;
begin
  reg := tregistry.Create;
  reg.RootKey := Rootkey;
  Result := False;
  if reg.OpenKey(Key, False) then
  begin
    Result := True;
    for i := 0 to AttrCount - 1 do
      Result := Result and Attribute[i].LoadFromRegistry(reg);
  end;

  reg.Free;

  if f_lua_syntax_highlighter <> nil then
    f_lua_syntax_highlighter.LoadFromRegistry(HKEY_CURRENT_USER,
      '\Software\' + strDebloatEngine + '\Lua Highlighter' + darkmodestring);

  if f_cpp_syntax_highlighter <> nil then
    f_cpp_syntax_highlighter.load_from_registry_default(HKEY_CURRENT_USER,
      '\Software\' + strDebloatEngine + '\CPP Highlighter' + darkmodestring);

  DefHighlightChange(self);
end;

initialization
  MakeIdentTable;
  {$IFNDEF SYN_CPPB_1}
  RegisterPlaceableHighlighter(t_syn_aa_syn);
  {$ENDIF}
end.
