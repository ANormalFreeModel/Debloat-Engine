unit proc;

{$mode objfpc}{$H+}

interface

uses
  Windows, Classes, SysUtils;

var
  async: boolean;

function wp(hWND: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;

implementation

uses com;

function wp(hWND: HWND; Msg: UINT; wParam: WPARAM; lParam: LPARAM): LRESULT; stdcall;
var
  r: QWORD;
  prev_wnd_func: WNDPROC absolute r;
  results: array of QWord;
begin
  setlength(results, 5);
  ce_connection.do_command_mr(async, 'return CEWindowProcEvent_Internal(' +
    IntToStr(hWnd) + ',' + IntToStr(Msg) + ',' + IntToStr(wParam) + ',' + IntToStr(lParam) + ')', 5, @results[0]);
  r := results[0];
  if r = 0 then exit(0);
  if r = 1 then exit(DefWindowProc(hwnd, Msg, wParam, lParam));

  if assigned(prev_wnd_func) then
    Result := CallWindowProc(prev_wnd_func, hWnd, Msg, wParam, lParam);
end;

end.
