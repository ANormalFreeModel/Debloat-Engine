unit exceptionhandler;

{$mode delphi}

interface

uses
  jwawindows,
  Windows, Classes, SysUtils;

var
  exceptrsp, exceptrbp, try_begin, try_except: ptrUint;

implementation

type
  t_add_vectored_exception_handler = function(FirstHandler: ULONG;
    VectoredHandler: PVECTORED_EXCEPTION_HANDLER): PVOID; stdcall;

type
  t_remove_vectored_exception_handler = function(VectoredHandlerHandle: PVOID): ULONG; stdcall;

type
  t_stack_walk64 = function(MachineType: DWORD; hProcess: HANDLE; hThread: HANDLE;
    var StackFrame: STACKFRAME64; ContextRecord: PVOID;
    ReadMemoryRoutine: PREAD_PROCESS_MEMORY_ROUTINE64;
    FunctionTableAccessRoutine: PFUNCTION_TABLE_ACCESS_ROUTINE64;
    GetModuleBaseRoutine: PGET_MODULE_BASE_ROUTINE64;
    TranslateAddress: PTRANSLATE_ADDRESS_ROUTINE64): BOOL; stdcall;

type
  t_sym_function_table_access64 = function(hProcess: HANDLE; AddrBase: int64): PVOID; stdcall;

type
  t_sym_get_module_base64 = function(hProcess: HANDLE; qwAddr: int64): int64; stdcall;

type
  t_sym_initialize = function(hProcess: HANDLE; UserSearchPath: PSTR;
    fInvadeProcess: BOOL): BOOL; stdcall;

var
  k, d: THandle;
  veh: PVOID;
  AddVectoredExceptionHandler: t_add_vectored_exception_handler;
  RemoveVectoredExceptionHandler: t_remove_vectored_exception_handler;
  StackWalk64: t_stack_walk64;
  SymFunctionTableAccess64: t_sym_function_table_access64;
  SymGetModuleBase64: t_sym_get_module_base64;
  SymInitialize: t_sym_initialize;

function my_vectored_handler(ExceptionInfo: PEXCEPTION_POINTERS): DWORD; stdcall;
var
  sf: STACKFRAME64;
  tempcontext: CONTEXT;
begin

end;

initialization

finalization

end.
