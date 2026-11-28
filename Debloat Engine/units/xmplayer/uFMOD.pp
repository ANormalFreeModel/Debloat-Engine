
unit uFMOD;

interface

function uFMOD_PlaySong(lp_xm: Pointer; param, fdw_song: longword): Pointer; stdcall;
  external name '_uFMOD_PlaySong_12';
procedure u_fmod_stop_song;

procedure uFMOD_Jump2Pattern(pat: longword); stdcall; external name '_uFMOD_Jump2Pattern_4';
procedure u_fmod_rewind;

procedure uFMOD_Pause; external name '_uFMOD_Pause_0';

procedure uFMOD_Resume; external name '_uFMOD_Resume_0';

function uFMOD_GetStats: longword; stdcall; external name '_uFMOD_GetStats_0';

function uFMOD_GetRowOrder: longword; stdcall; external name '_uFMOD_GetRowOrder_0';

function uFMOD_GetTime: longword; stdcall; external name '_uFMOD_GetTime_0';

function uFMOD_GetTitle: ansistring; stdcall; external name '_uFMOD_GetTitle_0';

procedure uFMOD_SetVolume(vol: longword); stdcall; external name '_uFMOD_SetVolume_4';

const
  XM_RESOURCE = 0;
  XM_MEMORY = 1;
  XM_FILE = 2;
  XM_NOLOOP = 8;
  XM_SUSPENDED = 16;
  u_fmod_min_vol = 0;
  u_fmod_max_vol = 25;
  u_fmod_default_vol = 25;

implementation

function _WaitForSingleObject(hObject, dwTimeout: longword): longword;
  stdcall; external 'kernel32.dll' name 'WaitForSingleObject';
function _CloseHandle(hObject: longword): longword;
  stdcall; external 'kernel32.dll' name 'CloseHandle';
function _CreateThread(lpThreadAttributes: Pointer; dwStackSize: longword;
  lpStartAddress, lpParameter: Pointer; dwCreationFlags: longword; lpThreadId: Pointer): longword;
  stdcall; external 'kernel32.dll' name 'CreateThread';
function _SetThreadPriority(hThread, nPriority: longword): longword;
  stdcall; external 'kernel32.dll' name 'SetThreadPriority';
function _HeapAlloc(hHeap, dwFlags, dwBytes: longword): longword;
  stdcall; external 'kernel32.dll' name 'HeapAlloc';
function _HeapCreate(flOptions, dwInitialSize, dwMaximumSize: longword): longword;
  stdcall; external 'kernel32.dll' name 'HeapCreate';
function _HeapDestroy(hHeap: longword): longword;
  stdcall; external 'kernel32.dll' name 'HeapDestroy';
procedure _Sleep(c_millis: longword); stdcall; external 'kernel32.dll' name 'Sleep';
function _FindResourceA(hModule: longword; lpName, lpType: ansistring): longword;
  stdcall; external 'kernel32.dll' name 'FindResourceA';
function _LoadResource(hModule, hrsrc: longword): longword;
  stdcall; external 'kernel32.dll' name 'LoadResource';
function _SizeofResource(hModule, hrsrc: longword): longword;
  stdcall; external 'kernel32.dll' name 'SizeofResource';
function _CreateFileA(lpFileName: ansistring; dwDesiredAccess, dwShareMode: longword;
  lpSecurityAttributes: Pointer; dwCreationDistribution, dwFlagsAndAttributes, hTemplateFile: longword):
longword; stdcall; external 'kernel32.dll' name 'CreateFileA';
function _CreateFileW(lpFileName: Pointer; dwDesiredAccess, dwShareMode: longword;
  lpSecurityAttributes: Pointer; dwCreationDistribution, dwFlagsAndAttributes, hTemplateFile: longword):
longword; stdcall; external 'kernel32.dll' name 'CreateFileW';
function _ReadFile(hFile: longword; lpBuffer: Pointer; nNumberOfBytesToRead: longword;
  lpNumberOfBytesRead, lpOverlapped: Pointer): longword;
  stdcall; external 'kernel32.dll' name 'ReadFile';
function _SetFilePointer(hFile, lDistanceToMove: longword; lpDistanceToMoveHigh: Pointer;
  dwMoveMethod: longword): longword; stdcall; external 'kernel32.dll' name 'SetFilePointer';

function _waveOutUnprepareHeader(hwo, pwh: Pointer; cbwh: longword): longword;
  stdcall; external 'winmm.dll' name 'waveOutUnprepareHeader';
function _waveOutWrite(hwo, pwh: Pointer; cbwh: longword): longword;
  stdcall; external 'winmm.dll' name 'waveOutWrite';
function _waveOutClose(hwo: Pointer): longword; stdcall; external 'winmm.dll' name 'waveOutClose';
function _waveOutGetPosition(hwo, pmmt: Pointer; cbmmt: longword): longword;
  stdcall; external 'winmm.dll' name 'waveOutGetPosition';
function _waveOutOpen(phwo: Pointer; uDeviceID: longword; pwfx, dwCallback, dwCallbackInstance: Pointer;
  fdwOpen: longword): longword; stdcall; external 'winmm.dll' name 'waveOutOpen';
function _waveOutPrepareHeader(hwo, pwh: Pointer; cbwh: longword): longword;
  stdcall; external 'winmm.dll' name 'waveOutPrepareHeader';
function _waveOutReset(hwo: Pointer): longword; stdcall; external 'winmm.dll' name 'waveOutReset';

function WaitForSingleObject(hObject, dwTimeout: longword): longword;
  stdcall; public name 'WaitForSingleObject';
begin
  Result := _WaitForSingleObject(hObject, dwTimeout);
end;

function CloseHandle(hObject: longword): longword; stdcall; public name 'CloseHandle';
begin
  Result := _CloseHandle(hObject);
end;

function CreateThread(lpThreadAttributes: Pointer; dwStackSize: longword;
  lpStartAddress, lpParameter: Pointer; dwCreationFlags: longword; lpThreadId: Pointer): longword;
  stdcall; public name 'CreateThread';
begin
  Result := _CreateThread(lpThreadAttributes, dwStackSize, lpStartAddress,
    lpParameter, dwCreationFlags, lpThreadId);
end;

function SetThreadPriority(hThread, nPriority: longword): longword;
  stdcall; public name 'SetThreadPriority';
begin
  Result := _SetThreadPriority(hThread, nPriority);
end;

function HeapAlloc(hHeap, dwFlags, dwBytes: longword): longword; stdcall; public name 'HeapAlloc';
begin
  Result := _HeapAlloc(hHeap, dwFlags, dwBytes);
end;

function HeapCreate(flOptions, dwInitialSize, dwMaximumSize: longword): longword;
  stdcall; public name 'HeapCreate';
begin
  Result := _HeapCreate(flOptions, dwInitialSize, dwMaximumSize);
end;

function HeapDestroy(hHeap: longword): longword; stdcall; public name 'HeapDestroy';
begin
  Result := _HeapDestroy(hHeap);
end;

procedure Sleep(c_millis: longword); stdcall; public name 'Sleep';
begin
  _Sleep(c_millis);
end;

function FindResourceA(hModule: longword; lpName, lpType: ansistring): longword;
  stdcall; public name 'FindResourceA';
begin
  Result := _FindResourceA(hModule, lpName, lpType);
end;

function LoadResource(hModule, hrsrc: longword): longword; stdcall; public name 'LoadResource';
begin
  Result := _LoadResource(hModule, hrsrc);
end;

function SizeofResource(hModule, hrsrc: longword): longword; stdcall; public name 'SizeofResource';
begin
  Result := _SizeofResource(hModule, hrsrc);
end;

function CreateFileA(lpFileName: ansistring; dwDesiredAccess, dwShareMode: longword;
  lpSecurityAttributes: Pointer; dwCreationDistribution, dwFlagsAndAttributes, hTemplateFile: longword):
longword; stdcall; public name 'CreateFileA';
begin
  Result := _CreateFileA(lpFileName, dwDesiredAccess, dwShareMode, lpSecurityAttributes,
    dwCreationDistribution, dwFlagsAndAttributes, hTemplateFile);
end;

function CreateFileW(lpFileName: Pointer; dwDesiredAccess, dwShareMode: longword;
  lpSecurityAttributes: Pointer; dwCreationDistribution, dwFlagsAndAttributes, hTemplateFile: longword):
longword; stdcall; public name 'CreateFileW';
begin
  Result := _CreateFileW(lpFileName, dwDesiredAccess, dwShareMode, lpSecurityAttributes,
    dwCreationDistribution, dwFlagsAndAttributes, hTemplateFile);
end;

function ReadFile(hFile: longword; lpBuffer: Pointer; nNumberOfBytesToRead: longword;
  lpNumberOfBytesRead, lpOverlapped: Pointer): longword; stdcall; public name 'ReadFile';
begin
  Result := _ReadFile(hFile, lpBuffer, nNumberOfBytesToRead, lpNumberOfBytesRead, lpOverlapped);
end;

function SetFilePointer(hFile, lDistanceToMove: longword; lpDistanceToMoveHigh: Pointer;
  dwMoveMethod: longword): longword; stdcall; public name 'SetFilePointer';
begin
  Result := _SetFilePointer(hFile, lDistanceToMove, lpDistanceToMoveHigh, dwMoveMethod);
end;

function waveOutUnprepareHeader(hwo, pwh: Pointer; cbwh: longword): longword;
  stdcall; public name 'waveOutUnprepareHeader';
begin
  Result := _waveOutUnprepareHeader(hwo, pwh, cbwh);
end;

function waveOutWrite(hwo, pwh: Pointer; cbwh: longword): longword; stdcall; public name 'waveOutWrite';
begin
  Result := _waveOutWrite(hwo, pwh, cbwh);
end;

function waveOutClose(hwo: Pointer): longword; stdcall; public name 'waveOutClose';
begin
  Result := _waveOutClose(hwo);
end;

function waveOutGetPosition(hwo, pmmt: Pointer; cbmmt: longword): longword;
  stdcall; public name 'waveOutGetPosition';
begin
  Result := _waveOutGetPosition(hwo, pmmt, cbmmt);
end;

function waveOutOpen(phwo: Pointer; uDeviceID: longword; pwfx, dwCallback, dwCallbackInstance: Pointer;
  fdwOpen: longword): longword; stdcall; public name 'waveOutOpen';
begin
  Result := _waveOutOpen(phwo, uDeviceID, pwfx, dwCallback, dwCallbackInstance, fdwOpen);
end;

function waveOutPrepareHeader(hwo, pwh: Pointer; cbwh: longword): longword;
  stdcall; public name 'waveOutPrepareHeader';
begin
  Result := _waveOutPrepareHeader(hwo, pwh, cbwh);
end;

function waveOutReset(hwo: Pointer): longword; stdcall; public name 'waveOutReset';
begin
  Result := _waveOutReset(hwo);
end;

{$L libufmod}

procedure u_fmod_stop_song;
begin
  uFMOD_PlaySong(nil, 0, 0);
end;

procedure u_fmod_rewind;
begin
  uFMOD_Jump2Pattern(0);
end;

end.
