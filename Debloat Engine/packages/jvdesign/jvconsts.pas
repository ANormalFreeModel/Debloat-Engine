unit JvConsts;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF UNITVERSIONING}
  JclUnitVersioning,
  {$ENDIF UNITVERSIONING}
  SysUtils, Classes, Forms, Controls, Graphics, TypInfo, LMessages;

const
  jv_editor_completion_chars = #8'0123456789QWERTYUIOPASDFGHJKLZXCVBNMqwertyuiopasdfghjklzxcvbnm';

  digit_symbols = ['0'..'9'];
  sign_symbols = ['+', '-'];
  identifier_uppercase_letters = ['A'..'Z'];
  identifier_lowercase_letters = ['a'..'z'];
  hexadecimal_uppercase_letters = ['A'..'F'];
  hexadecimal_lowercase_letters = ['a'..'f'];
  identifier_letters = identifier_uppercase_letters + identifier_lowercase_letters;
  identifier_first_symbols = ['_'] + identifier_letters;
  identifier_symbols = identifier_first_symbols + digit_symbols;
  hexadecimal_symbols = digit_symbols + hexadecimal_uppercase_letters +
    hexadecimal_lowercase_letters;

  {$IFDEF DELPHI6}
  s_delphi_key = 'Software\Borland\Delphi\6.0';
  {$ENDIF DELPHI6}
  {$IFDEF BCB6}
  s_delphi_key = 'Software\Borland\C++Builder\6.0';
  {$ENDIF BCB6}
  {$IFDEF DELPHI7}
  s_delphi_key = 'Software\Borland\Delphi\7.0';
  {$ENDIF DELPHI7}
  {$IFDEF DELPHI8}
  s_delphi_key = 'Software\Borland\BDS\2.0';
  {$ENDIF DELPHI8}
  {$IFDEF DELPHI9}
  s_delphi_key = 'Software\Borland\BDS\3.0';
  {$ENDIF DELPHI9}
  {$IFDEF DELPHI10}
  s_delphi_key = 'Software\Borland\BDS\4.0';
  {$ENDIF DELPHI10}
  {$IFDEF DELPHI11}
  s_delphi_key = 'Software\Borland\BDS\5.0';
  {$ENDIF DELPHI11}
  {$IFDEF DELPHI12}
  s_delphi_key = 'Software\CodeGear\BDS\6.0';
  {$ENDIF DELPHI12}
  {$IFDEF DELPHI14}
  s_delphi_key = 'Software\CodeGear\BDS\7.0';
  {$ENDIF DELPHI14}
  dpa_render_disabled_as_grayed = 1;
  dpa_renders_single_item = 2;
  dpa_consumer_displays_list = 3;

  CM_JVBASE = CM_BASE + $0200;

  {$IFNDEF COMPILER9_UP}
  CM_INVALIDATEDOCKHOST = CM_BASE + 70;
  {$ENDIF !COMPILER9_UP}

  CM_SPEEDBARCHANGED = CM_JVBASE + $000;
  CM_JVBUTTONPRESSED = CM_JVBASE + $001;
  CM_RECREATEWINDOW = CM_JVBASE + $002;
  CM_RELEASECLIENTLINK = CM_JVBASE + $003;
  CM_SHOWEVENT = CM_JVBASE + $004;
  CM_CLOSEEVENT = CM_JVBASE + $005;
  CM_POPUPCLOSEUP = CM_JVBASE + $006;
  CM_FIXCARETPOSITION = CM_JVBASE + $007;
  CM_FORCESIZE = CM_JVBASE + $008;
  CM_RESETCAPTURECONTROL = CM_JVBASE + $009;
  CM_PERFORM = CM_JVBASE + $00A;
  CM_SETAUTOSIZE = CM_JVBASE + $00B;
  CM_IMAGESIZECHANGED = CM_JVBASE + $00C;
  CM_LEAVEBUTTON = CM_JVBASE + $00D;
  CM_PARENTSTYLEMANAGERCHANGE = CM_JVBASE + $00E;
  CM_PARENTSTYLEMANAGERCHANGED = CM_JVBASE + $00F;
  CM_CAPTION_EDITING = CM_JVBASE + $010;
  CM_CAPTION_EDIT_ACCEPT = CM_JVBASE + $011;
  CM_CAPTION_EDIT_CANCEL = CM_JVBASE + $012;
  CM_MOVEDRAGLINE = CM_JVBASE + $013;

  SBR_CHANGED = 0;
  SBR_DESTROYED = 1;
  SBR_BTNSELECT = 2;
  SBR_BTNSIZECHANGED = 3;

  palette_mask = $02000000;

  {$IFDEF COMPILER7_UP}

  DEFAULT_SYSCOLOR_MASK = clSystemColor;
  {$ELSE}
  DEFAULT_SYSCOLOR_MASK = $80000000;
  {$ENDIF COMPILER7_UP}

  s_line_break_str = string(sLineBreak);
  s_line_break_len = Length(sLineBreak);

  CrLf = #13#10;
  Cr = #13;
  Lf = #10;
  Backspace = #8;
  Tab = #9;
  Esc = #27;
  Del = #127;
  CtrlC = ^C;
  ctrl_h = ^H;
  ctrl_i = ^I;
  ctrl_j = ^J;
  ctrl_m = ^M;
  ctrl_v = ^V;
  ctrl_x = ^X;
  {$IFDEF MSWINDOWS}
  reg_path_delim = '\';
  PathDelim = '\';
  DriveDelim = ':';
  PathSep = ';';
  all_file_pattern = '*.*';
  {$ENDIF MSWINDOWS}
  {$IFDEF UNIX}
  reg_path_delim = '_';
  PathDelim = '/';
  all_file_pattern = '*';
  {$ENDIF UNIX}

  Separators: TSysCharSet = [#00, ' ', '-', #13, #10, '.', ',', '/', '\', '#', '"', '''',
    ':', '+', '%', '*', '(', ')', ';', '=', '{', '}', '[', ']', '<', '>'];

  DigitChars = ['0'..'9'];

var
  cr_jvcl_first: TCursor = 368;
  cr_multi_drag_link: TCursor = 368;
  cr_drag_alt: TCursor = 369;
  cr_multi_drag_alt: TCursor = 370;
  cr_multi_drag_link_alt: TCursor = 371;
  cr_hand: TCursor = 372;
  cr_drag_hand: TCursor = 373;

  cr_jvcl_last: TCursor = 373;

const
  ROP_DSPDxax = $00E20746;

const
  FOURCC_ACON = 'ACON';
  FOURCC_IART = 'IART';
  FOURCC_INAM = 'INAM';
  FOURCC_INFO = 'INFO';
  FOURCC_LIST = 'LIST';
  FOURCC_RIFF = 'RIFF';
  FOURCC_anih = 'anih';
  FOURCC_fram = 'fram';
  FOURCC_icon = 'icon';
  FOURCC_rate = 'rate';
  FOURCC_seq = 'seq ';

  AF_ICON = $00000001;
  AF_SEQUENCE = $00000002;

const
  keyboard_shift_states = [ssShift, ssAlt, ssCtrl];
  mouse_shift_states = [ssLeft, ssRight, ssMiddle, ssDouble];
  tk_strings: set of TTypeKind =
    [tkString, tkLString, {$IFDEF UNICODE} tkUString, {$ENDIF} tkWString];

  {$IFDEF UNITVERSIONING}
const
  unit_versioning: TUnitVersionInfo = (
    RCSfile: '$URL: https://jvcl.svn.sourceforge.net/svnroot/jvcl/tags/JVCL3_39/run/JvConsts.pas $';
    Revision: '$Revision: 12481 $';
    Date: '$Date: 2009-08-26 10:39:55 +0200 (mer., 26 août 2009) $';
    LogPath: 'JVCL\run'
  );
  {$ENDIF UNITVERSIONING}

implementation

{$IFDEF UNITVERSIONING}
initialization
  RegisterUnitVersion(HInstance, unit_versioning);

finalization
  UnregisterUnitVersion(HInstance);
{$ENDIF UNITVERSIONING}

end.
