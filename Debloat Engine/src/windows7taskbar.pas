unit windows7taskbar;

{$MODE Delphi}
{$WARN 5044 off : Symbol "$1" is not portable}
interface

{$IFDEF windows}

uses Forms,win32int, win32proc;

type
  t_task_bar_progress_state = (tbps_none, tbps_indeterminate, tbps_normal, tbps_error, tbps_paused);

  procedure SetProgressState(const AState: t_task_bar_progress_state);
  procedure SetProgressValue(const ACurrent, AMax: UInt64);
{$ENDIF}

implementation

{$IFDEF windows}
uses
  ComObj, Types, cefuncproc;

const
  TASKBAR_CID: TGUID = '{56FDF344-FD6D-11d0-958A-006097C9A090}';

const
  TBPF_NOPROGRESS = 0;
  TBPF_INDETERMINATE = 1;
  TBPF_NORMAL = 2;
  TBPF_ERROR = 4;
  TBPF_PAUSED = 8;

type
  ITaskBarList3 = interface(IUnknown)
  ['{EA1AFB91-9E28-4B86-90E9-9E9F8A5EEFAF}']
    procedure HrInit(); stdcall;
    procedure AddTab(hwnd: THandle); stdcall;
    procedure DeleteTab(hwnd: THandle); stdcall;
    procedure ActivateTab(hwnd: THandle); stdcall;
    procedure SetActiveAlt(hwnd: THandle); stdcall;

    procedure MarkFullscreenWindow(hwnd: THandle; fFullscreen: Boolean); stdcall;

    procedure SetProgressValue(hwnd: THandle; ullCompleted: UInt64; ullTotal: UInt64); stdcall;
    procedure SetProgressState(hwnd: THandle; tbpFlags: Cardinal); stdcall;

    procedure RegisterTab(hwnd: THandle; hwndMDI: THandle); stdcall;
    procedure UnregisterTab(hwndTab: THandle); stdcall;
    procedure SetTabOrder(hwndTab: THandle; hwndInsertBefore: THandle); stdcall;
    procedure SetTabActive(hwndTab: THandle; hwndMDI: THandle; tbat_flags: Cardinal); stdcall;
    procedure ThumbBarAddButtons(hwnd: THandle; cButtons: Cardinal; pButtons: Pointer); stdcall;
    procedure ThumbBarUpdateButtons(hwnd: THandle; cButtons: Cardinal; pButtons: Pointer); stdcall;
    procedure ThumbBarSetImageList(hwnd: THandle; himl: THandle); stdcall;
    procedure SetOverlayIcon(hwnd: THandle; hIcon: THandle; pszDescription: PChar); stdcall;
    procedure SetThumbnailTooltip(hwnd: THandle; pszDescription: PChar); stdcall;
    procedure SetThumbnailClip(hwnd: THandle; var prcClip: TRect); stdcall;
  end;

var
  global_task_bar_interface: ITaskBarList3;

procedure SetProgressState(const AState: t_task_bar_progress_state);
const
  Flags: array[t_task_bar_progress_state] of Cardinal = (0, 1, 2, 4, 8);
begin

  if global_task_bar_interface <> nil then
    global_task_bar_interface.SetProgressState(Win32WidgetSet.AppHandle, Flags[AState]);
end;

procedure SetProgressValue(const ACurrent, AMax: UInt64);
begin
  if global_task_bar_interface <> nil then
    global_task_bar_interface.SetProgressValue(Win32WidgetSet.AppHandle, ACurrent, AMax);
end;

procedure initialize_api();
var
  Unk: IInterface;

begin
  if WindowsVersion<wv7 then exit;

  if assigned(InitProc) then
    TProcedure(InitProc)();

  try
    Unk := CreateComObject(TASKBAR_CID);

    if Unk = nil then
      Exit;

    global_task_bar_interface := Unk as ITaskBarList3;

    global_task_bar_interface.HrInit();
  except
    global_task_bar_interface := nil;
  end;
end;

initialization
  initialize_api();

finalization
  global_task_bar_interface := nil;
{$ENDIF}

end.
