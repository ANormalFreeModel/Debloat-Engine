
unit LuaSyntax;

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
  Graphics,
  SynEditTypes,
  SynEditHighlighter,
  {$ENDIF}
  SysUtils,
  Classes,
  StringHashList,
  SynEditHighlighterFoldBase,
  LCLType,
  Registry;

type
  TtkTokenKind = (
    tkComment,
    tkIdentifier,
    tkKey,
    tk_key_secondary,
    tk_key_tertiary,
    tk_key_quaternary,
    tk_lua_m_string,
    tkNull,
    tkNumber,
    tk_octal,
    tkHex,
    tkFloat,
    tkSpace,
    tkString,
    tk_internal_function,
    tkUnknown);

  TRangeState = (rsUnKnown, rs_lua_comment, rs_lua_m_comment, rs_lua_m_string,
    rs_string1, rs_string2);

  TProcTableProc = procedure of object;

  PIdentFuncTableFunc = ^TIdentFuncTableFunc;
  TIdentFuncTableFunc = function: TtkTokenKind of object;

const
  max_key = 236;

type

  t_syn_lua_syn = class(TSynCustomFoldHighlighter)
  private
    FTokenPos, FTokenEnd: integer;
    FLineText: string;

    start_code_fold: boolean;
    end_code_fold: boolean;

    fProcTable: array[#0..#255] of TProcTableProc;
    f_range_extended: ptrUInt;
    fStringLen: integer;
    fToIdent: pchar;
    fTokenID: TtkTokenKind;
    fIdentFuncTable: array[0 .. max_key] of TIdentFuncTableFunc;
    fCommentAttri: TSynHighlighterAttributes;
    fIdentifierAttri: TSynHighlighterAttributes;
    fKeyAttri: TSynHighlighterAttributes;
    f_key_secondary_attri: TSynHighlighterAttributes;
    f_key_tertiary_attri: TSynHighlighterAttributes;
    f_key_quaternary_attri: TSynHighlighterAttributes;
    f_lua_m_string_attri: TSynHighlighterAttributes;
    fNumberAttri: TSynHighlighterAttributes;
    fHexAttri: TSynHighlighterAttributes;
    fSpaceAttri: TSynHighlighterAttributes;
    fStringAttri: TSynHighlighterAttributes;
    f_internal_function_attri: TSynHighlighterAttributes;
    function KeyHash(ToHash: pchar): integer;
    function KeyComp(const aKey: string): boolean;
    function Func7: TtkTokenKind;
    function Func12: TtkTokenKind;
    function Func17: TtkTokenKind;
    function Func19: TtkTokenKind;
    function Func21: TtkTokenKind;
    function Func22: TtkTokenKind;
    function Func24: TtkTokenKind;
    function Func25: TtkTokenKind;
    function Func26: TtkTokenKind;
    function Func32: TtkTokenKind;
    function Func34: TtkTokenKind;
    function Func35: TtkTokenKind;
    function Func36: TtkTokenKind;
    function Func38: TtkTokenKind;
    function Func41: TtkTokenKind;
    function Func42: TtkTokenKind;
    function Func44: TtkTokenKind;
    function Func45: TtkTokenKind;
    function Func46: TtkTokenKind;
    function Func48: TtkTokenKind;
    function Func49: TtkTokenKind;
    function Func51: TtkTokenKind;
    function Func52: TtkTokenKind;
    function Func57: TtkTokenKind;
    function Func59: TtkTokenKind;
    function Func61: TtkTokenKind;
    function Func62: TtkTokenKind;
    function Func66: TtkTokenKind;
    function Func67: TtkTokenKind;
    function Func68: TtkTokenKind;
    function Func70: TtkTokenKind;
    function Func71: TtkTokenKind;
    function Func72: TtkTokenKind;
    function Func73: TtkTokenKind;
    function Func74: TtkTokenKind;
    function Func76: TtkTokenKind;
    function Func78: TtkTokenKind;
    function Func79: TtkTokenKind;
    function Func80: TtkTokenKind;
    function Func81: TtkTokenKind;
    function Func84: TtkTokenKind;
    function Func85: TtkTokenKind;
    function Func86: TtkTokenKind;
    function Func87: TtkTokenKind;
    function Func88: TtkTokenKind;
    function Func89: TtkTokenKind;
    function Func91: TtkTokenKind;
    function Func92: TtkTokenKind;
    function Func93: TtkTokenKind;
    function Func94: TtkTokenKind;
    function Func95: TtkTokenKind;
    function Func96: TtkTokenKind;
    function Func97: TtkTokenKind;
    function Func98: TtkTokenKind;
    function Func99: TtkTokenKind;
    function Func100: TtkTokenKind;
    function Func101: TtkTokenKind;
    function Func102: TtkTokenKind;
    function Func104: TtkTokenKind;
    function Func105: TtkTokenKind;
    function Func106: TtkTokenKind;
    function Func107: TtkTokenKind;
    function Func108: TtkTokenKind;
    function Func110: TtkTokenKind;
    function Func112: TtkTokenKind;
    function Func113: TtkTokenKind;
    function Func114: TtkTokenKind;
    function Func115: TtkTokenKind;
    function Func116: TtkTokenKind;
    function Func117: TtkTokenKind;
    function Func118: TtkTokenKind;
    function Func121: TtkTokenKind;
    function Func122: TtkTokenKind;
    function Func123: TtkTokenKind;
    function Func125: TtkTokenKind;
    function Func126: TtkTokenKind;
    function Func127: TtkTokenKind;
    function Func128: TtkTokenKind;
    function Func129: TtkTokenKind;
    function Func130: TtkTokenKind;
    function Func131: TtkTokenKind;
    function Func132: TtkTokenKind;
    function Func133: TtkTokenKind;
    function Func135: TtkTokenKind;
    function Func136: TtkTokenKind;
    function Func137: TtkTokenKind;
    function Func138: TtkTokenKind;
    function Func139: TtkTokenKind;
    function Func140: TtkTokenKind;
    function Func143: TtkTokenKind;
    function Func144: TtkTokenKind;
    function Func145: TtkTokenKind;
    function Func146: TtkTokenKind;
    function Func147: TtkTokenKind;
    function Func150: TtkTokenKind;
    function Func152: TtkTokenKind;
    function Func155: TtkTokenKind;
    function Func165: TtkTokenKind;
    function Func168: TtkTokenKind;
    function Func172: TtkTokenKind;
    function Func173: TtkTokenKind;
    function Func175: TtkTokenKind;
    function Func180: TtkTokenKind;
    function Func185: TtkTokenKind;
    function Func188: TtkTokenKind;
    function Func190: TtkTokenKind;
    function Func192: TtkTokenKind;
    function Func193: TtkTokenKind;
    function Func197: TtkTokenKind;
    function Func202: TtkTokenKind;
    function Func209: TtkTokenKind;
    function Func213: TtkTokenKind;
    function Func217: TtkTokenKind;
    function Func225: TtkTokenKind;
    function Func234: TtkTokenKind;
    function Func236: TtkTokenKind;
    procedure IdentProc;
    procedure UnknownProc;
    function AltFunc: TtkTokenKind;
    procedure InitIdent;
    function IdentKind(MayBe: pchar): TtkTokenKind;
    procedure MakeMethodTables;
    procedure NullProc;
    procedure SpaceProc;
    procedure CRProc;
    procedure LFProc;
    procedure lua_comment_open_proc;
    procedure lua_comment_proc;
    procedure lua_m_comment_open_proc;
    procedure lua_m_comment_proc;
    procedure lua_m_string_open_proc;
    procedure lua_m_string_proc;
    procedure string1_open_proc;
    procedure string1_proc;
    procedure string2_open_proc;
    procedure String2Proc;
    procedure NumberProc;
    function long_delim_check(a_run: integer): integer;
  protected
    function GetIdentChars: TSynIdentChars; override;
    function GetSampleSource: string; override;
    function IsFilterStored: boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    {$IFNDEF SYN_CPPB_1} class {$ENDIF}
    function GetLanguageName: string; override;
    function GetRange: Pointer; override;
    procedure ResetRange; override;
    procedure SetRange(Value: Pointer); override;
    function GetDefaultAttribute(Index: integer): TSynHighlighterAttributes; override;
    function GetEol: boolean; override;
    function GetKeyWords: string;
    function GetTokenID: TtkTokenKind;
    procedure SetLine(const NewValue: string; LineNumber: integer); override;
    function GetToken: string; override;
    {$IFDEF SYN_LAZARUS}
    procedure GetTokenEx(out TokenStart: PChar; out TokenLength: integer); override;
    {$ENDIF}

    function GetTokenAttribute: TSynHighlighterAttributes; override;
    function GetTokenKind: integer; override;
    function GetTokenPos: integer; override;

    function LoadFromRegistry(RootKey: HKEY; Key: string): boolean; override;

    procedure Next; override;
  published
    property CommentAttri: TSynHighlighterAttributes read fCommentAttri write fCommentAttri;
    property IdentifierAttri: TSynHighlighterAttributes
      read fIdentifierAttri write fIdentifierAttri;
    property KeyAttri: TSynHighlighterAttributes read fKeyAttri write fKeyAttri;
    property key_secondary_attri: TSynHighlighterAttributes
      read f_key_secondary_attri write f_key_secondary_attri;
    property key_tertiary_attri: TSynHighlighterAttributes
      read f_key_tertiary_attri write f_key_tertiary_attri;
    property key_quaternary_attri: TSynHighlighterAttributes
      read f_key_quaternary_attri write f_key_quaternary_attri;
    property internal_function_attri: TSynHighlighterAttributes
      read f_internal_function_attri write f_internal_function_attri;
    property lua_m_string_attri: TSynHighlighterAttributes
      read f_lua_m_string_attri write f_lua_m_string_attri;
    property NumberAttri: TSynHighlighterAttributes read fNumberAttri write fNumberAttri;
    property HexAttri: TSynHighlighterAttributes read fHexAttri write fHexAttri;
    property SpaceAttri: TSynHighlighterAttributes read fSpaceAttri write fSpaceAttri;
    property StringAttri: TSynHighlighterAttributes read fStringAttri write fStringAttri;
  end;

var
  luasyntax_string_hash_list: TStringHashList;

implementation

uses
  betterControls,
  {$IFDEF SYN_CLX}
  QSynEditStrConst, math;
  {$ELSE}
  SynEditStrConst, Math;
  {$ENDIF}

  {$IFDEF SYN_COMPILER_3_UP}
resourcestring
  {$ELSE}

const
  {$ENDIF}
  syns_filter_lua = 'Lua Files (*.lua, *.lpr)|*.lua;*.lpr';
  syns_lang_lua = 'Lua';
  syns_attr_lua_m_string = 'Multiline String';
  syns_attr_reserved_word2 = 'Reserved word 2';
  syns_attr_reserved_word3 = 'Reserved word 3';
  syns_attr_reserved_word4 = 'Reserved word 4';
  SYNS_AttrNumber = 'Numbers';

var
  Identifiers: array[#0..#255] of bytebool;
  mHashTable: array[#0..#255] of integer;

procedure MakeIdentTable;
var
  I: char;
begin
  for I := #0 to #255 do
  begin
    case I of
      '_', '0'..'9', 'a'..'z', 'A'..'Z': Identifiers[I] := True;
      else
        Identifiers[I] := False;
    end;
    case I in ['.', '_', 'A'..'Z', 'a'..'z'] of
      True:
      begin
        if (I > #64) and (I < #91) then
          mHashTable[I] := Ord(I) - 64
        else if (I > #96) then
          mHashTable[I] := Ord(I) - 95
        else if (I = #46) then
          mHashTable[I] := 1;
      end;
      else
        mHashTable[I] := 0;
    end;
  end;
end;

procedure t_syn_lua_syn.InitIdent;
var
  I: integer;
  pF: PIdentFuncTableFunc;
begin
  pF := PIdentFuncTableFunc(@fIdentFuncTable);
  for I := Low(fIdentFuncTable) to High(fIdentFuncTable) do
  begin
    pF^ :=
      {$IFDEF FPC}
@
      {$ENDIF}
      AltFunc;
    Inc(pF);
  end;
  fIdentFuncTable[7] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func7;
  fIdentFuncTable[12] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func12;
  fIdentFuncTable[17] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func17;
  fIdentFuncTable[19] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func19;
  fIdentFuncTable[21] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func21;
  fIdentFuncTable[22] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func22;
  fIdentFuncTable[24] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func24;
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
  fIdentFuncTable[32] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func32;
  fIdentFuncTable[34] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func34;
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
  fIdentFuncTable[38] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func38;
  fIdentFuncTable[41] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func41;
  fIdentFuncTable[42] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func42;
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
  fIdentFuncTable[48] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func48;
  fIdentFuncTable[49] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func49;
  fIdentFuncTable[51] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func51;
  fIdentFuncTable[52] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func52;
  fIdentFuncTable[57] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func57;
  fIdentFuncTable[59] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func59;
  fIdentFuncTable[61] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func61;
  fIdentFuncTable[62] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func62;
  fIdentFuncTable[66] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func66;
  fIdentFuncTable[67] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func67;
  fIdentFuncTable[68] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func68;
  fIdentFuncTable[70] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func70;
  fIdentFuncTable[71] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func71;
  fIdentFuncTable[72] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func72;
  fIdentFuncTable[73] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func73;
  fIdentFuncTable[74] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func74;
  fIdentFuncTable[76] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func76;
  fIdentFuncTable[78] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func78;
  fIdentFuncTable[79] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func79;
  fIdentFuncTable[80] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func80;
  fIdentFuncTable[81] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func81;
  fIdentFuncTable[84] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func84;
  fIdentFuncTable[85] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func85;
  fIdentFuncTable[86] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func86;
  fIdentFuncTable[87] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func87;
  fIdentFuncTable[88] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func88;
  fIdentFuncTable[89] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func89;
  fIdentFuncTable[91] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func91;
  fIdentFuncTable[92] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func92;
  fIdentFuncTable[93] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func93;
  fIdentFuncTable[94] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func94;
  fIdentFuncTable[95] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func95;
  fIdentFuncTable[96] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func96;
  fIdentFuncTable[97] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func97;
  fIdentFuncTable[98] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func98;
  fIdentFuncTable[99] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func99;
  fIdentFuncTable[100] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func100;
  fIdentFuncTable[101] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func101;
  fIdentFuncTable[102] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func102;
  fIdentFuncTable[104] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func104;
  fIdentFuncTable[105] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func105;
  fIdentFuncTable[106] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func106;
  fIdentFuncTable[107] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func107;
  fIdentFuncTable[108] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func108;
  fIdentFuncTable[110] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func110;
  fIdentFuncTable[112] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func112;
  fIdentFuncTable[113] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func113;
  fIdentFuncTable[114] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func114;
  fIdentFuncTable[115] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func115;
  fIdentFuncTable[116] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func116;
  fIdentFuncTable[117] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func117;
  fIdentFuncTable[118] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func118;
  fIdentFuncTable[121] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func121;
  fIdentFuncTable[122] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func122;
  fIdentFuncTable[123] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func123;
  fIdentFuncTable[125] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func125;
  fIdentFuncTable[126] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func126;
  fIdentFuncTable[127] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func127;
  fIdentFuncTable[128] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func128;
  fIdentFuncTable[129] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func129;
  fIdentFuncTable[130] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func130;
  fIdentFuncTable[131] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func131;
  fIdentFuncTable[132] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func132;
  fIdentFuncTable[133] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func133;
  fIdentFuncTable[135] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func135;
  fIdentFuncTable[136] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func136;
  fIdentFuncTable[137] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func137;
  fIdentFuncTable[138] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func138;
  fIdentFuncTable[139] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func139;
  fIdentFuncTable[140] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func140;
  fIdentFuncTable[143] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func143;
  fIdentFuncTable[144] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func144;
  fIdentFuncTable[145] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func145;
  fIdentFuncTable[146] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func146;
  fIdentFuncTable[147] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func147;
  fIdentFuncTable[150] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func150;
  fIdentFuncTable[152] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func152;
  fIdentFuncTable[155] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func155;
  fIdentFuncTable[165] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func165;
  fIdentFuncTable[168] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func168;
  fIdentFuncTable[172] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func172;
  fIdentFuncTable[173] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func173;
  fIdentFuncTable[175] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func175;
  fIdentFuncTable[180] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func180;
  fIdentFuncTable[185] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func185;
  fIdentFuncTable[188] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func188;
  fIdentFuncTable[190] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func190;
  fIdentFuncTable[192] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func192;
  fIdentFuncTable[193] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func193;
  fIdentFuncTable[197] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func197;
  fIdentFuncTable[202] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func202;
  fIdentFuncTable[209] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func209;
  fIdentFuncTable[213] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func213;
  fIdentFuncTable[217] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func217;
  fIdentFuncTable[225] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func225;
  fIdentFuncTable[234] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func234;
  fIdentFuncTable[236] :=
    {$IFDEF FPC}
@
    {$ENDIF}
    Func236;
end;

function t_syn_lua_syn.KeyHash(ToHash: pchar): integer;
begin
  Result := 0;
  while ToHash^ in ['.', '_', 'a'..'z', 'A'..'Z', '0'..'9'] do
  begin
    if (ToHash^ = '.') and ((ToHash + 1)^ = '.') then break;
    Inc(Result, mHashTable[ToHash^]);
    Inc(ToHash);
  end;
  fStringLen := ToHash - fToIdent;
end;

function t_syn_lua_syn.KeyComp(const aKey: string): boolean;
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
      if Temp^ <> aKey[i] then
      begin
        Result := False;
        break;
      end;
      Inc(Temp);
    end;
  end else
    Result := False;
end;

function t_syn_lua_syn.Func17: TtkTokenKind;
begin
  if KeyComp('if') then
  begin
    start_code_fold := True;
    Result := tkKey;
  end
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func21: TtkTokenKind;
begin
  if KeyComp('do') then
  begin
    start_code_fold := True;
    Result := tkKey;
  end
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func22: TtkTokenKind;
begin
  if KeyComp('and') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func25: TtkTokenKind;
begin
  if KeyComp('in') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func26: TtkTokenKind;
begin
  if KeyComp('end') then
  begin
    end_code_fold := True;
    Result := tkKey;
  end
  else
  if KeyComp('io') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func35: TtkTokenKind;
begin
  if KeyComp('or') then Result := tkKey
  else
  if KeyComp('__mod') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func38: TtkTokenKind;
begin
  if KeyComp('nil') then Result := tkKey
  else
  if KeyComp('__div') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func42: TtkTokenKind;
begin
  if KeyComp('for') then Result := tkKey
  else
  if KeyComp('break') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func45: TtkTokenKind;
begin
  if KeyComp('else') then Result := tkKey
  else
  if KeyComp('table') then Result := tk_key_secondary
  else
  if KeyComp('__sub') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func48: TtkTokenKind;
begin
  if KeyComp('local') then Result := tkKey
  else
  if KeyComp('false') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func51: TtkTokenKind;
begin
  if KeyComp('then') then Result := tkKey
  else
  if KeyComp('__unm') then Result := tk_key_secondary
  else
  if KeyComp('package') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func52: TtkTokenKind;
begin
  if KeyComp('not') then Result := tkKey
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func61: TtkTokenKind;
begin
  if KeyComp('goto') then Result := tkKey
  else
  if KeyComp('__index') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func62: TtkTokenKind;
begin
  if KeyComp('elseif') then Result := tkKey
  else
  if KeyComp('while') then Result := tkKey
  else
  if KeyComp('__concat') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func68: TtkTokenKind;
begin
  if KeyComp('true') then Result := tkKey
  else
  if KeyComp('pairs') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func71: TtkTokenKind;
begin
  if KeyComp('repeat') then
  begin
    Result := tkKey;
    start_code_fold := True;
  end
  else
  if KeyComp('os.date') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func81: TtkTokenKind;
begin
  if KeyComp('until') then
  begin
    Result := tkKey;
    end_code_fold := True;
  end
  else
  if KeyComp('table.pack') then Result := tk_key_tertiary
  else
  if KeyComp('io.open') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func102: TtkTokenKind;
begin
  if KeyComp('return') then Result := tkKey
  else
  if KeyComp('_VERSION') then Result := tk_key_secondary
  else
  if KeyComp('table.maxn') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func110: TtkTokenKind;
begin
  if KeyComp('function') then
  begin
    Result := tkKey;
    start_code_fold := True;

  end
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func7: TtkTokenKind;
begin
  if KeyComp('_G') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func12: TtkTokenKind;
begin
  if KeyComp('__gc') then Result := tk_key_secondary
  else
  if KeyComp('__add') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func19: TtkTokenKind;
begin
  if KeyComp('__le') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func24: TtkTokenKind;
begin
  if KeyComp('__eq') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func32: TtkTokenKind;
begin
  if KeyComp('__call') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func34: TtkTokenKind;
begin
  if KeyComp('bit32') then Result := tk_key_secondary
  else
  if KeyComp('__lt') then Result := tk_key_secondary
  else
  if KeyComp('__len') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func36: TtkTokenKind;
begin
  if KeyComp('load') then Result := tk_key_secondary
  else
  if KeyComp('os') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func41: TtkTokenKind;
begin
  if KeyComp('_ENV') then Result := tk_key_secondary
  else
  if KeyComp('__mode') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func44: TtkTokenKind;
begin
  if KeyComp('debug') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func46: TtkTokenKind;
begin
  if KeyComp('math') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func49: TtkTokenKind;
begin
  if KeyComp('pcall') then Result := tk_key_secondary
  else
  if KeyComp('__mul') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func57: TtkTokenKind;
begin
  if KeyComp('dofile') then Result := tk_key_secondary
  else
  if KeyComp('__pow') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func59: TtkTokenKind;
begin
  if KeyComp('io.read') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func66: TtkTokenKind;
begin
  if KeyComp('math.deg') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func67: TtkTokenKind;
begin
  if KeyComp('next') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func70: TtkTokenKind;
begin
  if KeyComp('type') then Result := tk_key_secondary
  else
  if KeyComp('select') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func72: TtkTokenKind;
begin
  if KeyComp('loadfile') then Result := tk_key_secondary
  else
  if KeyComp('unpack') then Result := tk_key_secondary
  else
  if KeyComp('math.abs') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func73: TtkTokenKind;
begin
  if KeyComp('math.rad') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func74: TtkTokenKind;
begin
  if KeyComp('xpcall') then Result := tk_key_secondary
  else
  if KeyComp('math.pi') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func76: TtkTokenKind;
begin
  if KeyComp('module') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func78: TtkTokenKind;
begin
  if KeyComp('ipairs') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func79: TtkTokenKind;
begin
  if KeyComp('error') then Result := tk_key_secondary
  else
  if KeyComp('rawlen') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func80: TtkTokenKind;
begin
  if KeyComp('rawget') then Result := tk_key_secondary
  else
  if KeyComp('math.ceil') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func84: TtkTokenKind;
begin
  if KeyComp('math.log10') then Result := tk_key_tertiary
  else
  if KeyComp('math.log') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func85: TtkTokenKind;
begin
  if KeyComp('math.tan') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func86: TtkTokenKind;
begin
  if KeyComp('getfenv') then Result := tk_key_secondary
  else
  if KeyComp('math.min') then Result := tk_key_tertiary
  else
  if KeyComp('os.clock') then Result := tk_key_quaternary
  else
  if KeyComp('io.close') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func87: TtkTokenKind;
begin
  if KeyComp('math.atan') then Result := tk_key_tertiary
  else
  if KeyComp('math.atan2') then Result := tk_key_tertiary
  else
  if KeyComp('math.cos') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func88: TtkTokenKind;
begin
  if KeyComp('assert') then Result := tk_key_secondary
  else
  if KeyComp('math.max') then Result := tk_key_tertiary
  else
  if KeyComp('os.time') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func89: TtkTokenKind;
begin
  if KeyComp('math.modf') then Result := tk_key_tertiary
  else
  if KeyComp('math.acos') then Result := tk_key_tertiary
  else
  if KeyComp('math.fmod') then Result := tk_key_tertiary
  else
  if KeyComp('debug.debug') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func91: TtkTokenKind;
begin
  if KeyComp('io.lines') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func92: TtkTokenKind;
begin
  if KeyComp('rawset') then Result := tk_key_secondary
  else
  if KeyComp('math.huge') then Result := tk_key_tertiary
  else
  if KeyComp('math.sin') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func93: TtkTokenKind;
begin
  if KeyComp('string') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func94: TtkTokenKind;
begin
  if KeyComp('math.tanh') then Result := tk_key_tertiary
  else
  if KeyComp('math.asin') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func95: TtkTokenKind;
begin
  if KeyComp('math.exp') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func96: TtkTokenKind;
begin
  if KeyComp('math.cosh') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func97: TtkTokenKind;
begin
  if KeyComp('io.type') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func98: TtkTokenKind;
begin
  if KeyComp('setfenv') then Result := tk_key_secondary
  else
  if KeyComp('io.popen') then Result := tk_key_quaternary
  else
  if KeyComp('io.flush') then Result := tk_key_quaternary
  else
  if KeyComp('io.stdin') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func99: TtkTokenKind;
begin
  if KeyComp('os.exit') then Result := tk_key_quaternary
  else
  if KeyComp('package.loaded') then Result := tk_key_quaternary
  else
  if KeyComp('os.rename') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func100: TtkTokenKind;
begin
  if KeyComp('require') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func101: TtkTokenKind;
begin
  if KeyComp('math.sinh') then Result := tk_key_tertiary
  else
  if KeyComp('package.path') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func104: TtkTokenKind;
begin
  if KeyComp('math.pow') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func105: TtkTokenKind;
begin
  if KeyComp('package.cpath') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func106: TtkTokenKind;
begin
  if KeyComp('rawequal') then Result := tk_key_secondary
  else
  if KeyComp('__newindex') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func107: TtkTokenKind;
begin
  if KeyComp('io.write') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func108: TtkTokenKind;
begin
  if KeyComp('table.concat') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func112: TtkTokenKind;
begin
  if KeyComp('package.seeall') then Result := tk_key_quaternary
  else
  if KeyComp('io.input') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func113: TtkTokenKind;
begin
  if KeyComp('math.ldexp') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func114: TtkTokenKind;
begin
  if KeyComp('package.loadlib') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func115: TtkTokenKind;
begin
  if KeyComp('io.tmpfile') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func116: TtkTokenKind;
begin
  if KeyComp('tonumber') then Result := tk_key_secondary
  else
  if KeyComp('os.getenv') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func117: TtkTokenKind;
begin
  if KeyComp('os.difftime') then Result := tk_key_quaternary
  else
  if KeyComp('io.stderr') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func118: TtkTokenKind;
begin
  if KeyComp('table.unpack') then Result := tk_key_tertiary
  else
  if KeyComp('math.floor') then Result := tk_key_tertiary
  else
  if KeyComp('math.random') then Result := tk_key_tertiary
  else
  if KeyComp('debug.traceback') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func121: TtkTokenKind;
begin
  if KeyComp('math.frexp') then Result := tk_key_tertiary
  else
  if KeyComp('os.remove') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func122: TtkTokenKind;
begin
  if KeyComp('table.sort') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func123: TtkTokenKind;
begin
  if KeyComp('getmetatable') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func125: TtkTokenKind;
begin
  if KeyComp('collectgarbage') then Result := tk_key_secondary
  else
  if KeyComp('math.sqrt') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func126: TtkTokenKind;
begin
  if KeyComp('os.tmpname') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func127: TtkTokenKind;
begin
  if KeyComp('os.execute') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func128: TtkTokenKind;
begin
  if KeyComp('string.len') then Result := tk_key_tertiary
  else
  if KeyComp('string.char') then Result := tk_key_tertiary
  else
  if KeyComp('debug.getlocal') then Result := tk_key_quaternary
  else
  if KeyComp('debug.getinfo') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func129: TtkTokenKind;
begin
  if KeyComp('loadstring') then Result := tk_key_secondary
  else
  if KeyComp('coroutine') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func130: TtkTokenKind;
begin
  if KeyComp('tostring') then Result := tk_key_secondary
  else
  if KeyComp('table.remove') then Result := tk_key_tertiary
  else
  if KeyComp('package.preload') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func131: TtkTokenKind;
begin
  if KeyComp('string.find') then Result := tk_key_tertiary
  else
  if KeyComp('debug.getfenv') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func132: TtkTokenKind;
begin
  if KeyComp('io.stdout') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func133: TtkTokenKind;
begin
  if KeyComp('debug.gethook') then Result := tk_key_quaternary
  else
  if KeyComp('package.loaders') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func135: TtkTokenKind;
begin
  if KeyComp('setmetatable') then Result := tk_key_secondary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func136: TtkTokenKind;
begin
  if KeyComp('string.rep') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func137: TtkTokenKind;
begin
  if KeyComp('table.insert') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func138: TtkTokenKind;
begin
  if KeyComp('os.setlocale') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func139: TtkTokenKind;
begin
  if KeyComp('string.sub') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func140: TtkTokenKind;
begin
  if KeyComp('debug.setlocal') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func143: TtkTokenKind;
begin
  if KeyComp('debug.setfenv') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func144: TtkTokenKind;
begin
  if KeyComp('string.match') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func145: TtkTokenKind;
begin
  if KeyComp('debug.sethook') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func146: TtkTokenKind;
begin
  if KeyComp('io.output') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func147: TtkTokenKind;
begin
  if KeyComp('string.gsub') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func150: TtkTokenKind;
begin
  if KeyComp('string.byte') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func152: TtkTokenKind;
begin
  if KeyComp('string.dump') then Result := tk_key_tertiary
  else
  if KeyComp('string.gmatch') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func155: TtkTokenKind;
begin
  if KeyComp('math.randomseed') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func165: TtkTokenKind;
begin
  if KeyComp('debug.upvalueid') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func168: TtkTokenKind;
begin
  if KeyComp('debug.getmetatable') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func172: TtkTokenKind;
begin
  if KeyComp('string.lower') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func173: TtkTokenKind;
begin
  if KeyComp('string.format') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func175: TtkTokenKind;
begin
  if KeyComp('string.upper') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func180: TtkTokenKind;
begin
  if KeyComp('debug.setmetatable') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func185: TtkTokenKind;
begin
  if KeyComp('debug.getupvalue') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func188: TtkTokenKind;
begin
  if KeyComp('coroutine.create') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func190: TtkTokenKind;
begin
  if KeyComp('coroutine.yield') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func192: TtkTokenKind;
begin
  if KeyComp('coroutine.wrap') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func193: TtkTokenKind;
begin
  if KeyComp('string.reverse') then Result := tk_key_tertiary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func197: TtkTokenKind;
begin
  if KeyComp('debug.setupvalue') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func202: TtkTokenKind;
begin
  if KeyComp('debug.upvaluejoin') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func209: TtkTokenKind;
begin
  if KeyComp('debug.getregistry') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func213: TtkTokenKind;
begin
  if KeyComp('debug.getuservalue') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func217: TtkTokenKind;
begin
  if KeyComp('coroutine.resume') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func225: TtkTokenKind;
begin
  if KeyComp('debug.setuservalue') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func234: TtkTokenKind;
begin
  if KeyComp('coroutine.running') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.Func236: TtkTokenKind;
begin
  if KeyComp('coroutine.status') then Result := tk_key_quaternary
  else
    Result := tkIdentifier;
end;

function t_syn_lua_syn.AltFunc: TtkTokenKind;
begin
  Result := tkIdentifier;
end;

function t_syn_lua_syn.IdentKind(MayBe: pchar): TtkTokenKind;
var
  HashKey: integer;
begin
  fToIdent := MayBe;
  HashKey := KeyHash(MayBe);
  if HashKey <= max_key then
    Result := fIdentFuncTable[HashKey]
  {$IFDEF FPC}
()
  {$ENDIF}
  else
    Result := tkIdentifier;

  if Result = tkIdentifier then
  begin
    if luasyntax_string_hash_list.Find(copy(maybe, 1, fstringLen)) <> -1 then
      Result := tk_internal_function;
  end;
end;

procedure t_syn_lua_syn.MakeMethodTables;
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
      '-': fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          lua_comment_open_proc;
      '[': fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          lua_m_string_open_proc;
      '"': fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          string1_open_proc;
      '''': fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          string2_open_proc;
      #1..#9, #11, #12, #14..#32: fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          SpaceProc;
      '0'..'9': fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          NumberProc;
      'A'..'Z', 'a'..'z', '_': fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          IdentProc;
      else
        fProcTable[I] :=
          {$IFDEF FPC}
@
          {$ENDIF}
          UnknownProc;
    end;
end;

procedure t_syn_lua_syn.SpaceProc;
begin
  fTokenID := tkSpace;
  repeat
    Inc(FTokenEnd);
    if fTokenEnd > length(FLineText) then break;

  until (not (FLineText[FTokenEnd] in [#1..#32]));
end;

procedure t_syn_lua_syn.NullProc;
begin
  fTokenID := tkNull;
end;

procedure t_syn_lua_syn.CRProc;
begin
  fTokenID := tkSpace;
  Inc(FTokenEnd);
  if FLineText[FTokenEnd] = #10 then
    Inc(FTokenEnd);
end;

procedure t_syn_lua_syn.LFProc;
begin
  fTokenID := tkSpace;
  Inc(FTokenEnd);
end;

function t_syn_lua_syn.long_delim_check(a_run: integer): integer;
var
  sep: integer;
begin
  sep := 1;
  while ((a_run + sep) < length(FLineText)) and (FLineText[a_run + sep] = '=') and (sep < 255) do Inc(sep);
  if ((a_run + sep) <= length(FLineText)) and (FLineText[a_run] = FLineText[a_run + Sep]) then exit(sep);
  Result := 0;
end;

procedure t_syn_lua_syn.lua_comment_open_proc;
var
  sep: integer;
begin
  Inc(FTokenEnd);

  if FTokenEnd > length(FLineText) then
  begin
    fTokenID := tkIdentifier;
    exit;
  end;

  if (length(FLineText) > FtokenEnd + 1) and (FLineText[FTokenEnd] = '-') and
    (FLineText[FTokenEnd + 1] = '[') then
  begin
    sep := long_delim_check(FTokenEnd + 1);
    if sep > 0 then
    begin
      Inc(FTokenEnd, sep + 2);
      f_range_extended := PtrUInt(rs_lua_m_comment) + 10 * sep;
      StartCodeFoldBlock;

      lua_m_comment_open_proc;
      exit;
    end;
  end;

  if (FTokenEnd < length(flinetext)) and (FLineText[FTokenEnd] = '-') then
  begin
    f_range_extended := PtrUInt(0);
    lua_comment_proc;
    fTokenID := tkComment;
  end
  else
    fTokenID := tkIdentifier;
end;

procedure t_syn_lua_syn.lua_comment_proc;
begin
  fTokenID := tkComment;

  FTokenEnd := length(FLineText) + 1;

  f_range_extended := 0;
end;

procedure t_syn_lua_syn.lua_m_comment_open_proc;
begin
  lua_m_comment_proc;
  fTokenID := tkComment;
end;

procedure t_syn_lua_syn.lua_m_comment_proc;
var
  sep, tmp: integer;
begin
  if FTokenEnd > length(flinetext) then exit;

  case FLineText[FTokenEnd] of
    #0: NullProc;
    #10: LFProc;
    #13: CRProc;
    else
    begin
      fTokenID := tkComment;
      repeat
        if (FLineText[FTokenEnd] = ']') then
        begin
          sep := long_delim_check(FTokenEnd);
          if (sep > 0) and (sep = (f_range_extended div 10)) then
          begin
            tmp := FTokenPos;
            FTokenPos := FTokenEnd;
            Inc(FTokenEnd, sep + 1);
            f_range_extended := PtrUInt(rsUnKnown);

            EndCodeFoldBlock;
            FTokenPos := tmp;

            Break;
          end;
        end;
        Inc(FTokenEnd);
      until FTokenEnd > length(FLineText);
    end;
  end;
end;

procedure t_syn_lua_syn.lua_m_string_open_proc;
var
  sep: integer;
begin
  Inc(FTokenEnd);
  sep := long_delim_check(FTokenEnd - 1);
  if sep > 0 then
  begin
    Inc(FTokenEnd, sep);
    f_range_extended := ptrUInt(rs_lua_m_string) + 10 * sep;
    StartCodeFoldBlock;

    lua_m_string_proc;
    fTokenID := tk_lua_m_string;
  end
  else
    fTokenID := tkIdentifier;
end;

procedure t_syn_lua_syn.lua_m_string_proc;
var
  sep, tmp: integer;
begin
  if FTokenEnd > length(FLineText) then exit;

  case FLineText[FTokenEnd] of
    #0: NullProc;
    #10: LFProc;
    #13: CRProc;
    else
    begin
      fTokenID := tk_lua_m_string;
      repeat
        if (FLineText[FTokenEnd] = ']') then
        begin
          sep := long_delim_check(FTokenEnd);
          if (sep > 0) and (sep = (f_range_extended div 10)) then
          begin
            tmp := FTokenPos;
            FTokenPos := FTokenEnd;
            Inc(FTokenEnd, sep + 1);
            f_range_extended := PtrUInt(rsUnKnown);

            EndCodeFoldBlock;
            FTokenPos := tmp;

            Break;
          end;
        end;
        Inc(FTokenEnd);
      until FTokenEnd >= length(FLineText);
    end;
  end;
end;

procedure t_syn_lua_syn.NumberProc;
var
  idx1: integer;
  i: integer;
begin
  idx1 := FTokenEnd;
  Inc(FTokenEnd);
  fTokenID := tkNumber;
  while (FTokenEnd <= length(FLineText)) and (FLineText[FTokenEnd] in
      ['0'..'9', 'A'..'F', 'a'..'f', '.', 'u', 'U', 'l', 'L', 'x', 'X', '-', '+']) do
  begin
    case FLineText[FTokenEnd] of
      '.':
        if (FTokenEnd < Length(FLineText)) and (FLineText[Succ(FTokenEnd)] = '.') then
          Break
        else
        if (fTokenID <> tkHex) then
          fTokenID := tkFloat
        else
        begin
          fTokenID := tkUnknown;
          Exit;
        end;
      '-', '+':
      begin
        if fTokenID <> tkFloat then
          Exit;
        if not (FLineText[Pred(FTokenEnd)] in ['e', 'E']) then
          Exit;
        if (FTokenEnd < Length(FLineText)) and
          (not (FLineText[Succ(FTokenEnd)] in ['0'..'9', '+', '-'])) then
        begin
          Inc(FTokenEnd);
          fTokenID := tkUnknown;
          Exit;
        end;
      end;
      '0'..'7':
        if (FTokenEnd = Succ(idx1)) and (FLineText[idx1] = '0') then
          fTokenID := tkNumber;
      '8', '9':
        if (FLineText[idx1] = '0') and ((fTokenID <> tkHex) and
          (fTokenID <> tkFloat)) then
          fTokenID := tkUnknown;
      'a'..'d', 'A'..'D':
        if fTokenID <> tkHex then
          Break;
      'e', 'E':
        if (fTokenID <> tkHex) then
          if FLineText[Pred(FTokenEnd)] in ['0'..'9'] then
          begin
            for i := idx1 to Pred(FTokenEnd) do
              if FLineText[i] in ['e', 'E'] then
              begin
                fTokenID := tkUnknown;
                Exit;
              end;
            if (FTokenEnd < Length(FLineText)) and
              (not (FLineText[Succ(FTokenEnd)] in ['0'..'9', '+', '-'])) then
              Break
            else
              fTokenID := tkFloat;
          end
          else
            Break;
      'f', 'F':
        if fTokenID <> tkHex then
        begin
          for i := idx1 to Pred(FTokenEnd) do
            if FLineText[i] in ['f', 'F'] then
            begin
              fTokenID := tkUnknown;
              Exit;
            end;
          if fTokenID = tkFloat then
          begin
            if FLineText[Pred(FTokenEnd)] in ['l', 'L'] then
              Break;
          end
          else
            fTokenID := tkFloat;
        end;
      'l', 'L':
      begin
        for i := idx1 to Pred(FTokenEnd) do
          if FLineText[i] in ['l', 'L'] then
          begin
            fTokenID := tkUnknown;
            Exit;
          end;
        if fTokenID = tkFloat then
          if FLineText[Pred(FTokenEnd)] in ['f', 'F'] then
            Break;
      end;
      'u', 'U':
        if fTokenID = tkFloat then
          Break
        else
          for i := idx1 to Pred(FTokenEnd) do
            if FLineText[i] in ['u', 'U'] then
            begin
              fTokenID := tkUnknown;
              Exit;
            end;
      'x', 'X':
        if (FTokenEnd < length(FLineText)) and (FTokenEnd = Succ(idx1)) and
          (FLineText[idx1] = '0') and (FLineText[Succ(FTokenEnd)] in
          ['0'..'9', 'a'..'f', 'A'..'F']) then
          fTokenID := tkHex
        else
        begin
          if (FTokenEnd < length(FLineText)) and (not Identifiers[FLineText[Succ(FTokenEnd)]]) and
            (FLineText[Succ(idx1)] in ['x', 'X']) then
          begin
            Inc(FTokenEnd);
            fTokenID := tkUnknown;
          end;
          Break;
        end;
    end;
    Inc(FTokenEnd);
  end;
  if (FTokenEnd <= length(FlineText)) and (FLineText[FTokenEnd] in ['A'..'Z', 'a'..'z', '_']) then
    fTokenID := tkUnknown;
end;

procedure t_syn_lua_syn.string1_open_proc;
begin
  Inc(FTokenEnd);
  f_range_extended := PtrUInt(rs_string1);
  string1_proc;
  fTokenID := tkString;
end;

procedure t_syn_lua_syn.string1_proc;
begin
  fTokenID := tkString;
  repeat

    if (FTokenEnd <= length(FLineText)) and (((FLineText[FTokenEnd] = '"') and
      (FLineText[FTokenEnd - 1] <> '\')) or ((FLineText[FTokenEnd - 1] = '\') and
      (FLineText[FTokenEnd - 2] = '\') and (FLineText[FTokenEnd] = '"'))) then
    begin
      Inc(FTokenEnd, 1);
      f_range_extended := PtrUInt(rsUnKnown);
      Break;
    end;
    Inc(FTokenEnd);
  until ftokenend > length(flinetext);
end;

procedure t_syn_lua_syn.string2_open_proc;
begin
  Inc(FTokenEnd);
  f_range_extended := PtrUInt(rs_string2);
  String2Proc;
  fTokenID := tkString;
end;

procedure t_syn_lua_syn.String2Proc;
begin
  fTokenID := tkString;
  repeat

    if (ftokenEnd < length(FLineText)) and (FLineText[FTokenEnd] = '''') then
    begin
      Inc(FTokenEnd, 1);
      f_range_extended := PtrUInt(rsUnKnown);
      Break;
    end;
    Inc(FTokenEnd);
  until FTokenEnd > length(FLineText);
end;

constructor t_syn_lua_syn.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  fCommentAttri := TSynHighLighterAttributes.Create(SYNS_AttrComment);
  fCommentAttri.Style := [fsItalic];
  fCommentAttri.Foreground := clGray;
  AddAttribute(fCommentAttri);

  fIdentifierAttri := TSynHighLighterAttributes.Create(SYNS_AttrIdentifier);
  AddAttribute(fIdentifierAttri);

  fKeyAttri := TSynHighLighterAttributes.Create(SYNS_AttrReservedWord);
  fKeyAttri.Style := [fsBold];
  if should_apps_use_dark_mode() then
    fKeyAttri.Foreground := $ff7f00
  else
    fKeyAttri.Foreground := clBlue;
  AddAttribute(fKeyAttri);

  f_key_secondary_attri := TSynHighLighterAttributes.Create(syns_attr_reserved_word2);
  f_key_secondary_attri.Style := [fsBold];
  f_key_secondary_attri.Foreground := $c08000;
  AddAttribute(f_key_secondary_attri);

  f_key_tertiary_attri := TSynHighLighterAttributes.Create(syns_attr_reserved_word3);
  f_key_tertiary_attri.Style := [fsBold];
  f_key_tertiary_attri.Foreground := $ff0080;
  AddAttribute(f_key_tertiary_attri);

  f_key_quaternary_attri := TSynHighLighterAttributes.Create(syns_attr_reserved_word4);
  f_key_quaternary_attri.Style := [fsBold, fsItalic];
  f_key_quaternary_attri.Foreground := $a00000;
  AddAttribute(f_key_quaternary_attri);

  f_internal_function_attri := TSynHighLighterAttributes.Create(SYNS_AttrInternalFunction);
  f_internal_function_attri.Style := [fsBold];
  f_internal_function_attri.Foreground := $c08000;
  if not should_apps_use_dark_mode then
    f_internal_function_attri.Background := $eeeeee
  else
    f_internal_function_attri.Background := $333333;

  AddAttribute(f_internal_function_attri);

  f_lua_m_string_attri := TSynHighLighterAttributes.Create(syns_attr_lua_m_string);
  f_lua_m_string_attri.Foreground := $0000ff;
  AddAttribute(f_lua_m_string_attri);

  fNumberAttri := TSynHighLighterAttributes.Create(SYNS_AttrNumber);
  if not should_apps_use_dark_mode then
    fNumberAttri.Foreground := $f00000
  else
    fNumberAttri.Foreground := $f05028;

  AddAttribute(fNumberAttri);

  fHexAttri := TSynHighLighterAttributes.Create(SYNS_AttrHexadecimal);
  fHexAttri.Foreground := $708f00;
  AddAttribute(fHexAttri);

  fSpaceAttri := TSynHighLighterAttributes.Create(SYNS_AttrSpace);
  AddAttribute(fSpaceAttri);

  fStringAttri := TSynHighLighterAttributes.Create(SYNS_AttrString);
  fStringAttri.Foreground := $0505e0;
  AddAttribute(fStringAttri);

  SetAttributesOnChange(
    {$IFDEF FPC}
@
    {$ENDIF}
    DefHighlightChange);
  InitIdent;
  MakeMethodTables;
  fDefaultFilter := syns_filter_lua;
  f_range_extended := ptrUInt(rsUnknown);
end;

procedure t_syn_lua_syn.SetLine(const NewValue: string; LineNumber: integer);
begin
  inherited;
  FLineText := NewValue;

  FTokenEnd := 1;
  Next;
end;

procedure t_syn_lua_syn.IdentProc;
begin
  fTokenID := IdentKind(@FLineText[FTokenEnd]);
  Inc(FTokenEnd, fStringLen);
  while (FTokenEnd < length(FLineText)) and Identifiers[FLineText[FTokenEnd]] do
    Inc(FTokenEnd);
end;

procedure t_syn_lua_syn.UnknownProc;
begin
  {$IFDEF SYN_MBCSSUPPORT}
  if FLine[Run] in LeadBytes then
    Inc(Run,2)
  else
  {$ENDIF}
  if Ord(FLineText[FTokenEnd]) > $80 then
    Inc(FTokenEnd, 2)
  else
    Inc(FTokenEnd);

  fTokenID := tkUnknown;
end;

procedure t_syn_lua_syn.Next;
var
  l: integer;

  s: string;
begin
  ftokenid := tkNull;
  start_code_fold := False;
  end_code_fold := False;

  FTokenPos := FTokenEnd;

  FTokenEnd := FTokenPos;

  l := length(FLineText);
  if FTokenPos > l then

    exit
  else

    case TRangeState(f_range_extended mod 10) of
      rs_lua_m_comment: lua_m_comment_proc;
      rs_lua_m_string: lua_m_string_proc;
      else
      begin
        f_range_extended := PtrUInt(rsUnknown);
        fProcTable[FLineText[FTokenEnd]];
      end;
    end;

  if start_code_fold then
    StartCodeFoldBlock;

  if end_code_fold then
    EndCodeFoldBlock;

end;

function t_syn_lua_syn.GetDefaultAttribute(Index: integer): TSynHighLighterAttributes;
begin
  case Index of
    SYN_ATTR_COMMENT: Result := fCommentAttri;
    SYN_ATTR_IDENTIFIER: Result := fIdentifierAttri;
    SYN_ATTR_KEYWORD: Result := fKeyAttri;
    SYN_ATTR_STRING: Result := fStringAttri;
    SYN_ATTR_WHITESPACE: Result := fSpaceAttri;
    else
      Result := nil;
  end;
end;

function t_syn_lua_syn.GetEol: boolean;
begin
  Result := FTokenPos > length(FLineText);
end;

function t_syn_lua_syn.GetKeyWords: string;
begin
  Result :=
    'and,break,do,dofile,else,elseif,end,exit,false,for,function,if,in,loa' +
    'ddll,local,nil,not,or,print,repeat,return,Sleep,then,true,type,until,w' + 'hile';
end;

function t_syn_lua_syn.GetToken: string;
begin
  Result := copy(FLineText, FTokenPos, FTokenEnd - FTokenPos);
end;

{$IFDEF SYN_LAZARUS}
procedure t_syn_lua_syn.GetTokenEx(out TokenStart: PChar;
  out TokenLength: integer);
begin
  TokenStart := @FLineText[FTokenPos];
  TokenLength := FTokenEnd - FTokenPos;
end;
{$ENDIF}

function t_syn_lua_syn.GetTokenID: TtkTokenKind;
begin
  Result := fTokenId;
end;

function t_syn_lua_syn.GetTokenAttribute: TSynHighLighterAttributes;
begin
  case GetTokenID of
    tkComment: Result := fCommentAttri;
    tkIdentifier: Result := fIdentifierAttri;
    tkKey: Result := fKeyAttri;
    tk_key_secondary: Result := f_key_secondary_attri;
    tk_key_tertiary: Result := f_key_tertiary_attri;
    tk_key_quaternary: Result := f_key_quaternary_attri;
    tk_lua_m_string: Result := f_lua_m_string_attri;
    tkNumber, tkFloat: Result := fNumberAttri;
    tkHex: Result := fHexAttri;
    tkSpace: Result := fSpaceAttri;
    tkString: Result := fStringAttri;
    tk_internal_function: Result := f_internal_function_attri;
    tkUnknown: Result := fIdentifierAttri;
    else
      Result := nil;
  end;
end;

function t_syn_lua_syn.GetTokenKind: integer;
begin
  Result := Ord(fTokenId);
end;

function t_syn_lua_syn.GetTokenPos: integer;
begin
  Result := FTokenPos - 1;
end;

function t_syn_lua_syn.GetIdentChars: TSynIdentChars;
begin
  Result := ['_', 'a'..'z', 'A'..'Z'];
end;

function t_syn_lua_syn.GetSampleSource: string;
begin
  Result := 'Sample source for: '#13#10 + 'Lua Syntax Parser/Highlighter';
end;

function t_syn_lua_syn.IsFilterStored: boolean;
begin
  Result := fDefaultFilter <> syns_filter_lua;
end;

{$IFNDEF SYN_CPPB_1} class {$ENDIF}
function t_syn_lua_syn.GetLanguageName: string;
begin
  Result := syns_lang_lua;
end;

procedure t_syn_lua_syn.ResetRange;
begin

  inherited ResetRange;

  f_range_extended := PtrUInt(rsUnknown);
end;

procedure t_syn_lua_syn.SetRange(Value: Pointer);
begin
  inherited SetRange(Value);
  f_range_extended := PtrInt(CodeFoldRange.RangeType);

end;

function t_syn_lua_syn.GetRange: Pointer;
begin

  CodeFoldRange.RangeType := Pointer(PtrInt(f_range_extended));

  Result := inherited GetRange;

  if f_range_extended <> 0 then
    asm
      NOP
    end;

end;

function t_syn_lua_syn.LoadFromRegistry(RootKey: HKEY; Key: string): boolean;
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

  DefHighlightChange(self);
end;

initialization
  MakeIdentTable;
  luasyntax_string_hash_list := TStringHashList.Create(True);

  {$IFNDEF SYN_CPPB_1}
  RegisterPlaceableHighlighter(t_syn_lua_syn);
  {$ENDIF}

finalization
  FreeAndNil(luasyntax_string_hash_list);

end.
