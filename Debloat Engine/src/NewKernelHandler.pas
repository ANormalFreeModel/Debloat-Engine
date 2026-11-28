unit NewKernelHandler;

{$MODE Delphi}

interface

{$ifdef darwin}
uses SysUtils, MacOSAll, MacOSXPosix, macport, macportdefines;
{$else}

uses jwawindows, Windows, LCLIntf, SysUtils, Dialogs, Classes, Controls,
  {$ifndef STANDALONECH}dbk32functions, vmxfunctions, debug,
  multicpuexecution, globals,{$endif} contnrs, Clipbrd;
{$endif}

const
  dbkdll = 'DBK32.dll';

const
  VQE_PAGEDONLY = 1;
  VQE_DIRTYONLY = 2;
  VQE_NOSHARED = 4;

  {$ifdef windows}

type
PPROCESSENTRY32 = ^PROCESSENTRY32;

tagPROCESSENTRY32 = record
  dwSize: DWORD;
  cntUsage: DWORD;
  th32ProcessID: DWORD;
  th32DefaultHeapID: ULONG_PTR;
  th32ModuleID: DWORD;
  cntThreads: DWORD;
  th32ParentProcessID: DWORD;
  pcPriClassBase: LONG;
  dwFlags: DWORD;
  szExeFile: array [0..MAX_PATH - 1] of Char;
end;
PROCESSENTRY32 = tagPROCESSENTRY32;
LPPROCESSENTRY32 = ^PROCESSENTRY32;
TProcessEntry32 = PROCESSENTRY32;

PMODULEENTRY32 = ^MODULEENTRY32;
tagMODULEENTRY32 = record
  dwSize: DWORD;
  th32ModuleID: DWORD;
  th32ProcessID: DWORD;
  GlblcntUsage: DWORD;
  ProccntUsage: DWORD;
  modBaseAddr: LPBYTE;
  modBaseSize: DWORD;
  hModule: HMODULE;
  szModule: array [0..MAX_MODULE_NAME32] of Char;
  szExePath: array [0..MAX_PATH - 1] of Char;
end;
MODULEENTRY32 = tagMODULEENTRY32;
LPMODULEENTRY32 = ^MODULEENTRY32;
TModuleEntry32 = MODULEENTRY32;

{$ifdef cpu32}
const
  CONTEXT_EXTENDED_REGISTERS = (CONTEXT_i386 or $00000020);

type
   M128A = record
        Low: ULONGLONG;
        High: LONGLONG;
     end;
   _M128A = M128A;
   TM128A = M128A;
   PM128A = TM128A;

{$endif}

type
   XMM_SAVE_AREA32 = record
        ControlWord: WORD;
        StatusWord: WORD;
        TagWord: BYTE;
        Reserved1: BYTE;
        ErrorOpcode: WORD;
        ErrorOffset: DWORD;
        ErrorSelector: WORD;
        Reserved2: WORD;
        DataOffset: DWORD;
        DataSelector: WORD;
        Reserved3: WORD;
        MxCsr: DWORD;
        MxCsr_Mask: DWORD;
        FloatRegisters: array[0..7] of M128A;
        XmmRegisters: array[0..15] of M128A;
        Reserved4: array[0..95] of BYTE;
     end;
   _XMM_SAVE_AREA32 = XMM_SAVE_AREA32;
   TXmmSaveArea = XMM_SAVE_AREA32;
   PXmmSaveArea = ^TXmmSaveArea;

{$ifdef cpu64}
const
  CONTEXT_EXTENDED_REGISTERS = 0;

  CONTEXT_XSTATE          = (CONTEXT_AMD64 or $00000040);

const
   LEGACY_SAVE_AREA_LENGTH = sizeof(XMM_SAVE_AREA32);

type
  CONTEXT = packed record

       P1Home: DWORD64;
       P2Home: DWORD64;
       P3Home: DWORD64;
       P4Home: DWORD64;
       P5Home: DWORD64;
       P6Home: DWORD64;

       ContextFlags: DWORD;
       MxCsr: DWORD;

       SegCs: WORD;
       SegDs: WORD;
       SegEs: WORD;
       SegFs: WORD;
       SegGs: WORD;
       SegSs: WORD;
       EFlags: DWORD;

       Dr0: DWORD64;
       Dr1: DWORD64;
       Dr2: DWORD64;
       Dr3: DWORD64;
       Dr6: DWORD64;
       Dr7: DWORD64;

       Rax: DWORD64;
       Rcx: DWORD64;
       Rdx: DWORD64;
       Rbx: DWORD64;
       Rsp: DWORD64;
       Rbp: DWORD64;
       Rsi: DWORD64;
       Rdi: DWORD64;
       R8: DWORD64;
       R9: DWORD64;
       R10: DWORD64;
       R11: DWORD64;
       R12: DWORD64;
       R13: DWORD64;
       R14: DWORD64;
       R15: DWORD64;

       Rip: DWORD64;

       FltSave: XMM_SAVE_AREA32;

       VectorRegister: array[0..25] of m128a;
       VectorControl: DWORD64;

       DebugControl: DWORD64;
       LastBranchToRip: DWORD64;
       LastBranchFromRip: DWORD64;
       LastExceptionToRip: DWORD64;
       LastExceptionFromRip: DWORD64;
   end;

  TCONTEXT=CONTEXT;
  PCONTEXT=^TCONTEXT;
  _CONTEXT=CONTEXT;

{$endif}

{$endif}

type
  TARMCONTEXT = packed record
    R0: DWORD;
    R1: DWORD;
    R2: DWORD;
    R3: DWORD;
    R4: DWORD;
    R5: DWORD;
    R6: DWORD;
    R7: DWORD;
    R8: DWORD;
    R9: DWORD;
    R10: DWORD;
    FP: DWORD;
    IP: DWORD;
    SP: DWORD;
    LR: DWORD;
    PC: DWORD;
    CPSR: DWORD;
    ORIG_R0: DWORD;

    fpu: array [0..31] of uint64;
    fpureg: dword;
  end;

  PARMCONTEXT = ^TARMCONTEXT;

  TARM64CONTEXT_REGISTERS = packed record
    case boolean of
      True: (
        X0: QWORD;
        X1: QWORD;
        X2: QWORD;
        X3: QWORD;
        X4: QWORD;
        X5: QWORD;
        X6: QWORD;
        X7: QWORD;
        X8: QWORD;
        X9: QWORD;
        X10: QWORD;
        X11: QWORD;
        X12: QWORD;
        X13: QWORD;
        X14: QWORD;
        X15: QWORD;
        X16: QWORD;
        X17: QWORD;
        X18: QWORD;
        X19: QWORD;
        X20: QWORD;
        X21: QWORD;
        X22: QWORD;
        X23: QWORD;
        X24: QWORD;
        X25: QWORD;
        X26: QWORD;
        X27: QWORD;
        X28: QWORD;
        X29: QWORD;
        X30: QWORD;);

      False: (
        X: array [0..30] of QWORD;);

  end;

  {$ifndef darwin}
  TARM64CONTEXT = record
    regs: TARM64CONTEXT_REGISTERS;
    SP: QWORD;
    PC: QWORD;
    PSTATE: QWORD;

    fp: record
      vregs: array [0..31] of m128a;
      fpsr: uint32;
      fpcr: uint32;
      reserved: array [0..1] of uint32;
      end;
  end;

  PARM64CONTEXT = ^TARM64CONTEXT;
{$endif}

  {$ifdef windows}
type
  PSAPI_WORKING_SET_INFORMATION=record
    NumberOfEntries: ULONG_PTR;
    working_set_info: array [0..0] of ULONG_PTR;
  end;
  PPSAPI_WORKING_SET_INFORMATION=^PSAPI_WORKING_SET_INFORMATION;

  PSAPI_WS_WATCH_INFORMATION=record
    FaultingPc: ptruint;
    FaultingVa: ptruint;
  end;

  PPSAPI_WS_WATCH_INFORMATION=^PSAPI_WS_WATCH_INFORMATION;

  t_jcl_mm_content_type = (mt8_bytes, mt4_words, mt2d_words, mt1q_word, mt2_singles, mt1_double);

  t_jcl_mm_register = packed record
    case t_jcl_mm_content_type of
      mt8_bytes:
        (Bytes: array [0..7] of Byte;);
      mt4_words:
        (Words: array [0..3] of Word;);
      mt2d_words:
        (DWords: array [0..1] of Cardinal;);
      mt1q_word:
        (QWords: Int64;);
      mt2_singles:
        (Singles: array [0..1] of Single;);
      mt1_double:
        (Doubles: double;);
  end;

  t_jcl_fpu_content_type = (ftExtended, ft_mm);

  t_jcl_fpu_data = packed record
    case t_jcl_fpu_content_type of
      ftExtended:
        (FloatValue: Extended;);
      ft_mm:
        (mm_register: t_jcl_mm_register;
         Reserved: Word;);
  end;

  t_jcl_fpu_register = packed record
    Data: t_jcl_fpu_data;
    Reserved: array [0..5] of Byte;
  end;

  t_jcl_fpu_registers = array [0..7] of t_jcl_fpu_register;

  t_jcl_xmm_content_type = (xt16_bytes, xt8_words, xt4d_words, xt2q_words, xt4_singles, xt2_doubles);

  t_jcl_xmm_register = packed record
    case t_jcl_xmm_content_type of
      xt16_bytes:
        (Bytes: array [0..15] of Byte;);
      xt8_words:
        (Words: array [0..7] of Word;);
      xt4d_words:
        (DWords: array [0..3] of Cardinal;);
      xt2q_words:
        (QWords: array [0..1] of Int64;);
      xt4_singles:
        (Singles: array [0..3] of Single;);
      xt2_doubles:
        (Doubles: array [0..1] of Double;);
  end;

  t_jcl_processor_size = (ps32_bits, ps64_bits);

  t_jcl_xmm_registers = packed record
    case t_jcl_processor_size of
      ps32_bits:
        (legacy_xmm: array [0..7] of t_jcl_xmm_register;
         legacy_reserved: array [0..127] of Byte;);
      ps64_bits:
        (long_xmm: array [0..15] of t_jcl_xmm_register;);
  end;

  textended_registers = packed record
    FCW: Word;
    FSW: Word;
    FTW: Byte;
    Reserved1: Byte;
    FOP: Word;
    FpuIp: Cardinal;
    CS: Word;
    Reserved2: Word;
    FpuDp: Cardinal;
    DS: Word;
    Reserved3: Word;
    MXCSR: Cardinal;
    MXCSRMask: Cardinal;
    fpu_registers: t_jcl_fpu_registers;
    XMMRegisters: t_jcl_xmm_registers;
    Reserved4: array [416..511] of Byte;
  end;

type
  {$ifdef cpu64}
  _CONTEXT32 = packed record
  {$else}
  _CONTEXT = packed record
  {$endif}
    ContextFlags: DWORD;
    Dr0: DWORD;
    Dr1: DWORD;
    Dr2: DWORD;
    Dr3: DWORD;
    Dr6: DWORD;
    Dr7: DWORD;

    FloatSave: TFloatingSaveArea;

    SegGs: DWORD;
    SegFs: DWORD;
    SegEs: DWORD;
    SegDs: DWORD;

    Edi: DWORD;
    Esi: DWORD;
    Ebx: DWORD;
    Edx: DWORD;
    Ecx: DWORD;
    Eax: DWORD;

    Ebp: DWORD;
    Eip: DWORD;
    SegCs: DWORD;
    EFlags: DWORD;
    Esp: DWORD;
    SegSs: DWORD;

    ext: TXmmSaveArea;
  end;
  {$ifdef cpu64}
  CONTEXT32=_CONTEXT32;
  t_context32=CONTEXT32;
  PContext32 = ^t_context32;
  {$else}
  CONTEXT=_CONTEXT;
  CONTEXT32=_CONTEXT;
  PCONTEXT32=^CONTEXT32;
  TContext=CONTEXT;
  PContext = ^TContext;
  {$endif}

type TDebuggerstate=packed record
  threadid: uint64;
  causedbydeengvm: uint64;
	eflags : uint64;
	eax : uint64;
	ebx : uint64;
	ecx : uint64;
	edx : uint64;
	esi : uint64;
	edi : uint64;
	ebp : uint64;
	esp : uint64;
	eip : uint64;
	r8  : uint64;
	r9  : uint64;
	r10 : uint64;
	r11 : uint64;
	r12 : uint64;
	r13 : uint64;
	r14 : uint64;
	r15 : uint64;
	cs  : uint64;
	ds  : uint64;
	es  : uint64;
	fs  : uint64;
	gs  : uint64;
	ss  : uint64;
  dr0 : uint64;
  dr1 : uint64;
  dr2 : uint64;
  dr3 : uint64;
  dr6 : uint64;
  dr7 : uint64;
  fxstate: textended_registers;
  LBR_Count: uint64;
  LBR: array [0..15] of UINT64;
end;
type PDebuggerstate=^TDebuggerstate;
{$endif}

type
  TBreakType = (bt_OnInstruction = 0, bt_OnWrites = 1, bt_OnIOAccess = 2, bt_OnReadsAndWrites = 3);

type
  TBreakLength = (bl_1byte = 0, bl_2byte = 1, bl_8byte = 2, bl_4byte = 3);
  {$ifdef windows}

type t_enum_device_drivers=function(lpImageBase: LPLPVOID; cb: DWORD; var lpcbNeeded: DWORD): BOOL; stdcall;
type t_get_device_driver_base_name_a=function(ImageBase: LPVOID; lpBaseName: LPSTR; nSize: DWORD): DWORD; stdcall;
type t_get_device_driver_file_name=function(ImageBase: LPVOID; lpFilename: LPTSTR; nSize: DWORD): DWORD; stdcall;

type t_get_large_page_minimum=function: SIZE_T; stdcall;

type t_write_process_memory64=function(hProcess: THandle; BaseAddress: UINT64; lpBuffer: Pointer; nSize: size_t; var lpNumberOfBytesWritten: ptruint): BOOL; stdcall;
type t_read_process_memory64=function(hProcess: THandle; lpBaseAddress: UINT64; lpBuffer: pointer; nSize: size_t; var lpNumberOfBytesRead: PTRUINT): BOOL; stdcall;

{$endif}

type
  t_read_process_memory = function(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer;
    nSize: size_t; var lpNumberOfBytesRead: PTRUINT): BOOL; stdcall;

type
  t_write_process_memory = function(hProcess: THandle; const lpBaseAddress: Pointer;
    lpBuffer: Pointer; nSize: size_t; var lpNumberOfBytesWritten: PTRUINT): BOOL; stdcall;

type
  t_get_thread_context = function(hThread: THandle; var lpContext: TContext): BOOL; stdcall;

type
  t_set_thread_context = function(hThread: THandle; const lpContext: TContext): BOOL; stdcall;

type
  t_open_process = function(dwDesiredAccess: DWORD; bInheritHandle: BOOL;
    dwProcessId: DWORD): THandle; stdcall;

  {$ifdef windows}
type t_wow64_get_thread_context=function(hThread: THandle; var lpContext: CONTEXT32): BOOL; stdcall;
type t_wow64_set_thread_context=function(hThread: THandle; const lpContext: CONTEXT32): BOOL; stdcall;

{$ifdef cpu64}
type t_get_thread_selector_entry=function(hThread: THandle; dwSelector: DWORD; var lpSelectorEntry: TLDTEntry): BOOL; stdcall;
{$endif}

type t_suspend_thread=function(hThread: THandle): DWORD; stdcall;
type t_resume_thread=function(hThread: THandle): DWORD; stdcall;

{$endif}

type
  t_create_toolhelp32_snapshot = function(dwFlags, th32ProcessID: DWORD): THandle; stdcall;

type
  t_process32_first = function(hSnapshot: THandle; var lppe: TProcessEntry32): BOOL; stdcall;

type
  t_process32_next = function(hSnapshot: THandle; var lppe: TProcessEntry32): BOOL; stdcall;

type
  t_thread32_first = function(hSnapshot: THandle; var lpte: TThreadEntry32): BOOL; stdcall;

type
  t_thread32_next = function(hSnapshot: THandle; var lpte: TThreadENtry32): BOOL; stdcall;

type
  t_module32_first = function(hSnapshot: THandle; var lpme: TModuleEntry32): BOOL; stdcall;

type
  t_module32_next = function(hSnapshot: THandle; var lpme: TModuleEntry32): BOOL; stdcall;
  {$ifdef windows}
type t_heap32_list_first=function (hSnapshot: THandle; var lphl: THeapList32): BOOL; stdcall;
type t_heap32_list_next=function (hSnapshot: THandle; var lphl: THeapList32): BOOL; stdcall;
type TIsWow64Process=function (processhandle: THandle; var isWow: BOOL): BOOL; stdcall;

type t_wait_for_debug_event=function(var lpDebugEvent: TDebugEvent; dwMilliseconds: DWORD): BOOL; stdcall;
type t_continue_debug_event=function(dwProcessId, dwThreadId, dwContinueStatus: DWORD): BOOL; stdcall;
type t_debug_active_process=function(dwProcessId: DWORD): BOOL; stdcall;

type t_virtual_protect=function(lpAddress: Pointer; dwSize, flNewProtect: DWORD; var OldProtect: DWORD): BOOL; stdcall;

{$endif}

type
  t_virtual_free_ex = function(hProcess: HANDLE; lpAddress: LPVOID; dwSize: SIZE_T;
    dwFreeType: DWORD): BOOL; stdcall;

type
  t_virtual_protect_ex = function(hProcess: THandle; lpAddress: Pointer;
    dwSize, flNewProtect: DWORD; var OldProtect: DWORD): BOOL; stdcall;

type
  t_virtual_query_ex = function(hProcess: THandle; lpAddress: Pointer;
    var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;

type
  TVirtualAllocEx = function(hProcess: THandle; lpAddress: Pointer;
    dwSize, flAllocationType: DWORD; flProtect: DWORD): Pointer; stdcall;

type
  t_create_remote_thread = function(hProcess: THandle; lpThreadAttributes: Pointer;
    dwStackSize: DWORD; lpStartAddress: TFNThreadStartRoutine; lpParameter: Pointer;
    dwCreationFlags: DWORD; var lpThreadId: DWORD): THandle; stdcall;

  {$ifdef windows}
type t_open_thread=function(dwDesiredAccess:DWORD;bInheritHandle:BOOL;dwThreadId:DWORD):THANDLE; stdcall;
type t_get_pe_process=function(ProcessID:DWORD):UINT64; stdcall;
type t_get_pe_thread=function(Threadid: dword):UINT64; stdcall;
type t_get_debugport_offset=function:DWORD; stdcall;
type t_get_threads_process_offset=function: dword; stdcall;
type t_get_thread_list_entry_offset=function: dword; stdcall;

type t_get_physical_address=function(hProcess:THandle;lpBaseAddress:pointer;var Address:qword): BOOL; stdcall;
type t_get_cr4=function:ptrUint; stdcall;
type t_get_cr3=function(hProcess:THANDLE;var CR3: QWORD):BOOL; stdcall;
type t_set_cr3=function(hProcess:THANDLE;CR3: ptrUint):BOOL; stdcall;
type t_get_cr0=function:ptrUint; stdcall;
type t_get_sdt=function:ptrUint; stdcall;
type t_get_sdt_shadow=function:ptrUint; stdcall;

type t_create_remote_apc=function(threadid: dword; lpStartAddress: pointer): THandle; stdcall;

type t_get_process_name_from_id=function(processid:dword; buffer:pchar;buffersize:dword):integer; stdcall;
type t_get_process_name_from_pe_process=function(peprocess:uint64; buffer:pchar;buffersize:dword):integer; stdcall;

type t_start_process_watch=function:BOOL;stdcall;
type t_wait_for_process_list_data=function(processpointer:pointer;threadpointer:pointer;timeout:dword):dword; stdcall;

type t_is_valid_handle=function(hProcess:THandle):BOOL; stdcall;
type t_get_idt_current_thread=function:dword; stdcall;
type t_get_id_ts=function(idtstore: pointer; maxidts: integer):integer; stdcall;
type t_make_writable=function(Address,Size:dword;copyonwrite:boolean): boolean; stdcall;
type t_get_loaded_state=function : BOOLEAN; stdcall;

type tdbk_suspend_thread=function(ThreadID:dword):boolean; stdcall;
type tdbk_resume_thread=function(ThreadID:dword):boolean; stdcall;
type tdbk_suspend_process=function(ProcessID:dword):boolean; stdcall;
type tdbk_resume_process=function(ProcessID:dword):boolean; stdcall;

type t_kernel_alloc=function(size: dword):pointer; stdcall;
type t_kernel_alloc64=function(size: dword):UINT64; stdcall;
type t_get_k_proc_address=function(s: pwidechar):pointer; stdcall;
type t_get_k_proc_address64=function(s: pwidechar):UINT64; stdcall;

type t_get_sdt_entry=function (nr: integer; address: PDWORD; paramcount: PBYTE):boolean; stdcall;
type t_get_ssdt_entry=function (nr: integer; address: PDWORD; paramcount: PBYTE):boolean; stdcall;
type t_get_gdt=function(var limit: word):dword; stdcall;

type tis_driver_loaded=function(SigningIsTheCause: PBOOL): BOOL; stdcall;
type t_launch_deengvm=procedure(cpuid: integer); stdcall;

type tdbk_debug_continue_debug_event=function(handled: BOOL): boolean; stdcall;
type tdbk_debug_wait_for_debug_event=function(timeout: dword): boolean; stdcall;
type tdbk_debug_get_debugger_state=function(state: PDebuggerstate): boolean; stdcall;
type tdbk_debug_set_debugger_state=function(state: PDebuggerstate): boolean; stdcall;
type tdbk_debug_set_global_debug_state=function(state: BOOL): BOOL; stdcall;
type tdbk_debug_set_ability_to_step_kernel_code=function(state: boolean):BOOL; stdcall;
type tdbk_debug_start_debugging=function(processid:dword):BOOL; stdcall;
type tdbk_debug_stop_debugging=function:BOOL; stdcall;
type tdbk_debug_gd_set_breakpoint=function(active: BOOL; debugregspot: integer; Address: ptruint; breakType: TBreakType; breakLength: TbreakLength): BOOL; stdcall;

type Tdeengvm_version=function: dword; stdcall;
type Tdeengvm_changeselectors=function(cs,ss,ds,es,fs,gs: dword): DWORD; stdcall;
type Tdeengvm_restore_interrupts=function: DWORD; stdcall;
type Tdeengvm_block_interrupts=function: DWORD; stdcall;
type Tdeengvm_raise_privilege=function: DWORD; stdcall;

type Tdeengvm_read_physical_memory=function(PhysicalAddress: UINT64; destination: pointer; size: integer): dword; stdcall;
type Tdeengvm_write_physical_memory=function(PhysicalAddress: UINT64; source: pointer; size: integer): dword; stdcall;

{$endif}

type
  t_virtual_query_ex_start_cache = function(hProcess: THandle; flags: DWORD): boolean;

type
  t_virtual_query_ex_end_cache = procedure(hProcess: THandle);

{$ifdef windows}

procedure dont_use_dbk_query_memory_region;
procedure dont_use_dbk_read_write_memory;
procedure dont_use_dbk_open_process;
procedure use_dbk_query_memory_region;
procedure use_dbk_read_write_memory;
procedure use_dbk_open_process;
{$endif}
procedure dbk_file_as_memory(fn: string; baseaddress: ptruint = 0); overload;
procedure dbk_file_as_memory; overload;
{$ifdef windows}
function VirtualQueryExPhysical(hProcess: THandle; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;
procedure dbk_physical_memory;
procedure dbk_physical_memory_deengvm;
procedure dbk_process_memory;
procedure LoadDBK32; stdcall;

procedure OutputDebugString(msg: string);

procedure needs_deengvm(Reason: string='');

{$endif}
function loaddeengvmifneeded(reason: string = ''): BOOL; stdcall;

function isRunningDEENGVM: boolean;
function isDEENGVMCapable: boolean;
function has_ept_support: boolean;
{$ifdef windows}

function is_intel: boolean;
function isAMD: boolean;

{$endif}
function Is64bitOS: boolean;
function is64_bit_process(processhandle: THandle): boolean;

function WriteProcessMemory(hProcess: THandle; const lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL; stdcall;
function ReadProcessMemory(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer;
  nSize: size_t; var lpNumberOfBytesRead: PTRUINT): BOOL; stdcall;
function VirtualQueryEx(hProcess: THandle; lpAddress: Pointer;
  var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;

{$ifdef windows}

function VirtualToPhysicalCR3(cr3: QWORD; VirtualAddress: QWORD; var PhysicalAddress: QWORD): boolean;
function ReadProcessMemoryCR3(cr3: QWORD; lpBaseAddress, lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL; stdcall;
function write_process_memory_cr3(cr3: QWORD; lpBaseAddress, lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL; stdcall;
function virtual_query_ex_cr3(cr3: QWORD; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;

function get_page_info_cr3(cr3: QWORD; VirtualAddress: ptruint; out lpBuffer: TMemoryBasicInformation): boolean;
function get_next_readable_page_cr3(cr3: QWORD; VirtualAddress: ptruint; out readable_virtual_address: ptruint): boolean;

{$endif}

var
  {$ifdef windows}
  EnumDeviceDrivers       :t_enum_device_drivers;
  GetDeviceDriverBaseNameA:t_get_device_driver_base_name_a;
  GetDeviceDriverFileName :t_get_device_driver_file_name;

  QueryWorkingSet: function(hProcess: HANDLE; pv: PVOID; cb: DWORD): BOOL; stdcall;
  EmptyWorkingSet: function(hProcess: HANDLE): BOOL; stdcall;
  InitializeProcessForWsWatch: function(hProcess: HANDLE): BOOL; stdcall;
  GetWsChanges: function(hProcess: HANDLE; lpWatchInfo: PPSAPI_WS_WATCH_INFORMATION; cb: DWORD): BOOL; stdcall;
{$endif}

  {$ifdef windows}
  ReadProcessMemory64   :t_read_process_memory64;
{$endif}
  read_process_memory_actual: t_read_process_memory;
  write_process_memory_actual: t_write_process_memory;

  default_rpm: pointer;
  default_wpm: pointer;

  GetThreadContext: t_get_thread_context;
  SetThreadContext: t_set_thread_context;
  OpenProcess: t_open_process;
  {$ifdef windows}
  wow64_get_thread_context      :t_wow64_get_thread_context;
  wow64_set_thread_context      :t_wow64_set_thread_context;

  {$ifdef cpu64}
  GetThreadSelectorEntry: t_get_thread_selector_entry;
  {$endif}

  SuspendThread         :t_suspend_thread;
  ResumeThread          :t_resume_thread;

{$endif}
  CreateToolhelp32Snapshot: t_create_toolhelp32_snapshot;

  Process32First: t_process32_first;
  Process32Next: t_process32_next;

  Thread32First: t_thread32_first;
  Thread32Next: t_thread32_next;
  Module32First: t_module32_first;
  Module32Next: t_module32_next;
  {$ifdef windows}
  Heap32ListFirst       :t_heap32_list_first;
  Heap32ListNext        :t_heap32_list_next;
  IsWow64Process        :TIsWow64Process;

  WaitForDebugEvent     :t_wait_for_debug_event;
  ContinueDebugEvent    :t_continue_debug_event;
  DebugActiveProcess    :t_debug_active_process;

  GetLargePageMinimum   :t_get_large_page_minimum;
  VirtualProtect        :t_virtual_protect;
{$endif}
  VirtualProtectEx: t_virtual_protect_ex;
  virtual_query_ex_actual: t_virtual_query_ex;
  VirtualAllocEx: TVirtualAllocEx;
  VirtualFreeEx: t_virtual_free_ex;
  CreateRemoteThread: t_create_remote_thread;
  {$ifdef windows}

  OpenThread            :t_open_thread;
  GetThreadsProcessOffset:t_get_threads_process_offset;
  GetThreadListEntryOffset:t_get_thread_list_entry_offset;

  GetDebugportOffset    :t_get_debugport_offset;
  GetPhysicalAddress    :t_get_physical_address;
  GetCR4                :t_get_cr4;
  GetCR3                :t_get_cr3;
  GetCR0                :t_get_cr0;
  GetSDT                :t_get_sdt;
  GetSDTShadow          :t_get_sdt_shadow;

  StartProcessWatch     :t_start_process_watch;
  WaitForProcessListData:t_wait_for_process_list_data;
  GetProcessNameFromID  :t_get_process_name_from_id;
  GetProcessNameFromPEProcess:t_get_process_name_from_pe_process;

  IsValidHandle           :t_is_valid_handle;
  GetIDTCurrentThread     :t_get_idt_current_thread;
  GetIDTs                 :t_get_id_ts;
  MakeWritable            :t_make_writable;
  GetLoadedState          :t_get_loaded_state;

  DBKSuspendThread        :tdbk_suspend_thread;
  DBKResumeThread         :tdbk_resume_thread;
  DBKSuspendProcess       :tdbk_suspend_process;
  DBKResumeProcess        :tdbk_resume_process;

  KernelAlloc             :t_kernel_alloc;
  KernelAlloc64           :t_kernel_alloc64;
  GetKProcAddress         :t_get_k_proc_address;
  GetKProcAddress64       :t_get_k_proc_address64;

  GetSDTEntry             :t_get_sdt_entry;
  GetSSDTEntry            :t_get_ssdt_entry;

  isDriverLoaded          :tis_driver_loaded;
  LaunchDEENGVM              :t_launch_deengvm;

  ReadPhysicalMemory      :t_read_process_memory;
  WritePhysicalMemory     :t_write_process_memory;

  CreateRemoteAPC         :t_create_remote_apc;
  GetGDT                  :t_get_gdt;

  DBKDebug_ContinueDebugEvent : tdbk_debug_continue_debug_event;
  DBKDebug_WaitForDebugEvent  : tdbk_debug_wait_for_debug_event;
  DBKDebug_GetDebuggerState   : tdbk_debug_get_debugger_state;
  DBKDebug_SetDebuggerState   : tdbk_debug_set_debugger_state;
  DBKDebug_SetGlobalDebugState: tdbk_debug_set_global_debug_state;
  DBKDebug_SetAbilityToStepKernelCode: tdbk_debug_set_ability_to_step_kernel_code;
  DBKDebug_StartDebugging     : tdbk_debug_start_debugging;
  DBKDebug_StopDebugging      : tdbk_debug_stop_debugging;
  DBKDebug_GD_SetBreakpoint   : tdbk_debug_gd_set_breakpoint;

{$endif}
  closeHandle: function(hObject: HANDLE): WINBOOL; stdcall;
  {$ifdef windows}

  GetLogicalProcessorInformation: function(Buffer: PSYSTEM_LOGICAL_PROCESSOR_INFORMATION; ReturnedLength: PDWORD): BOOL; stdcall;
  PrintWindow                 : function (hwnd: HWND; hdcBlt: HDC; nFlags: UINT): BOOL; stdcall;
  change_window_message_filter   : function (msg: Cardinal; Action: Dword): BOOL; stdcall;

{$endif}
  virtual_query_ex_start_cache: t_virtual_query_ex_start_cache;
  virtual_query_ex_end_cache: t_virtual_query_ex_end_cache;

  get_region_info: function(hProcess: THandle; lpAddress: Pointer;
  var lpBuffer: TMemoryBasicInformation; dwLength: DWORD; var mapsline: string): DWORD; stdcall;
  {$ifdef windows}
  set_process_dep_policy: function(dwFlags: DWORD): BOOL; stdcall;
  get_process_dep_policy: function(h: HANDLE; dwFlags: PDWORD; permanent: PBOOL):BOOL; stdcall;

  GetProcessId: function(h: HANDLE): PTRUINT; stdcall;

{$endif}

var
  {$ifdef windows}
    WindowsKernel: Thandle;
    ntdll_handle: THandle;
{$endif}

  dbk_loaded: boolean;

  Usephysical: boolean;
  use_file_as_memory: boolean;
  usephysicaldeengvm: boolean;
  usedbkquery: boolean;
  dbk_read_write: boolean;

  deny_list: boolean;
  deny_list_global: boolean;
  module_list_size: integer;
  ModuleList: pointer;

  MAXPHYADDR: byte;
  MAXPHYADDRMASK: QWORD = QWORD($fffffffff);
  MAXPHYADDRMASKPB: QWORD = QWORD($ffffff000);
  MAXPHYADDRMASKPBBIG: QWORD = QWORD($fffe00000);

  MAXLINEARADDR: byte;
  MAXLINEARADDRTEST: QWORD;
  MAXLINEARADDRMASK: QWORD;

implementation

{$ifndef JNI}
{$ifndef STANDALONECH}
uses
  {$ifdef cemain}
     plugin,
     deengvmPhysicalMemoryHandler,
{$endif}
  Filehandler,
  autoassembler, frmEditHistoryUnit, frmautoinjectunit, cpuidUnit, MemoryBrowserFormUnit;
  {$endif}
{$endif}

resourcestring
  rs_to_use_this_function_you_will_need_to_run_deengvm =
    'To use this function you will need to run DEENGVM. There is a high chance running DEENGVM can crash your system and make '
    + 'you lose your data(So don''t forget to save first). Do you want to run DEENGVM?';
  rs_did_not_load_deengvm =
    'I don''t know what you did, you didn''t crash, but you also didn''t load DEENGVM';
  rs_please_reboot_and_press_f8_before_windows_boots =
    'Please reboot and press f8 before windows boots. Then enable unsigned drivers. Alternatively, you could buy yourself a business '
    + 'class certificate and sign the driver yourself (or try debug signing)';
  rs_the_driver_needs_to_be_loaded_to_be_able_to_use_this_function =
    'The driver needs to be loaded to be able to use this function.';
  rs_your_cpu_must_be_able_to_run_deengvm_to_use_this_function =
    'Your cpu must be able to run deengvm to use this function';
  rs_couldn_t_be_opened = '%s couldn''t be opened';
  rs_deengvm_is_not_loaded_this_feature_is_not_usable =
    'DEENGVM is not loaded. This feature is not usable';

{$ifndef JNI}

function verify_address(a: qword): boolean; inline;
begin
  Result := False;
  if (a and MAXLINEARADDRTEST) > 0 then
  begin
    Result := (a and MAXLINEARADDRMASK) = MAXLINEARADDRMASK;
  end
  else
  begin
    Result := (a and MAXLINEARADDRMASK) = 0;
  end;
end;

{$ifdef windows}
function page_entry_to_protection(entry: qword): dword;
var r,w,x: boolean;
begin
  r:=(entry and 1)=1;
  w:=(entry and 2)=2;
  x:=not ((entry and (qword(1) shl 63))=(qword(1) shl 63));

  if not r then exit(PAGE_NOACCESS);
  if w then
  begin
    if x then
      exit(PAGE_EXECUTE_READWRITE)
    else
      exit(PAGE_READWRITE);
  end
  else
  begin
    if x then
      exit(PAGE_EXECUTE_READ)
    else
      exit(PAGE_READONLY);
  end;
end;

function get_next_readable_page_cr3(cr3: QWORD; VirtualAddress: ptruint; out readable_virtual_address: ptruint): boolean;
var
  pml4index: integer;
  pagedirptrindex: integer;
  pagedirindex: integer;
  pagetableindex: integer;
  offset: integer;

  pml4entry: QWORD;
  pagedirptrentry: QWORD;
  pagedirentry: qword;
  pagetableentry: qword;

  pml4page: array [0..512] of qword;
  pagedirptrpage: array [0..512] of qword;
  pagedirpage: array [0..512] of qword;
  pagetablepage: array [0..512] of qword;

  x: PTRUINT;
  found: boolean=false;
begin
  cr3:=cr3 and MAXPHYADDRMASKPB;

  result:=false;
  pml4index:=(VirtualAddress shr 39) and $1ff;
  pagedirptrindex:=(VirtualAddress shr 30) and $1ff;
  pagedirindex:=(VirtualAddress shr 21) and $1ff;
  pagetableindex:=(VirtualAddress shr 12) and $1ff;

  if ReadPhysicalMemory(0,pointer(cr3),@pml4page,4096,x) then
  begin
    while pml4index<512 do
    begin
      if (pml4page[pml4index] and 1)=1 then
      begin
        x:=pml4page[pml4index] and MAXPHYADDRMASKPB;
        if ReadPhysicalMemory(0,pointer(x),@pagedirptrpage,4096,x) then
        begin
          while pagedirptrindex<512 do
          begin
            if (pagedirptrpage[pagedirptrindex] and 1)=1 then
            begin
              x:=pagedirptrpage[pagedirptrindex] and MAXPHYADDRMASKPB;
              if ReadPhysicalMemory(0,pointer(x),@pagedirpage,4096,x) then
              begin
                while pagedirindex<512 do
                begin
                  if (pagedirpage[pagedirindex] and 1)=1 then
                  begin
                    if (pagedirpage[pagedirindex] and (1 shl 7))=(1 shl 7) then
                    begin
                      if (pml4index and (1<<8))=(1<<8) then
                        pml4index:=pml4index or ((qword($ffffffffffffffff) shl 8));

                      readable_virtual_address:=(QWORD(pagedirindex) shl 21)+(QWORD(pagedirptrindex) shl 30)+(QWORD(pml4index) shl 39);
                      exit(true);
                    end
                    else
                    begin
                      x:=pagedirpage[pagedirindex] and MAXPHYADDRMASKPB;
                      if ReadPhysicalMemory(0,pointer(x),@pagetablepage,4096,x) then
                      while pagetableindex<512 do
                      begin
                        if (pagetablepage[pagetableindex] and 1)=1 then
                        begin
                          if (pml4index and (1<<8))=(1<<8) then
                            pml4index:=pml4index or ((qword($ffffffffffffffff) shl 8));

                          readable_virtual_address:=(QWORD(pagetableindex) shl 12)+(QWORD(pagedirindex) shl 21)+(QWORD(pagedirptrindex) shl 30)+(QWORD(pml4index) shl 39);
                          exit(true);
                        end;
                        inc(pagetableindex);
                      end;
                    end;
                  end;

                  pagetableindex:=0;
                  inc(pagedirindex);
                end;
              end;
            end;

            pagedirindex:=0;
            pagetableindex:=0;
            inc(pagedirptrindex);
          end;
        end;
      end;

      pagedirptrindex:=0;
      pagedirindex:=0;
      pagetableindex:=0;
      inc(pml4index);
    end;
  end;

end;

function get_page_info_cr3(cr3: QWORD; VirtualAddress: ptruint; out lpBuffer: TMemoryBasicInformation): boolean;
var
  pml4index: integer;
  pagedirptrindex: integer;
  pagedirindex: integer;
  pagetableindex: integer;
  offset: integer;

  pml4entry: QWORD;
  pagedirptrentry: QWORD;
  pagedirentry: qword;
  pagetableentry: qword;

  x: PTRUINT;
begin
  cr3:=cr3 and MAXPHYADDRMASKPB;

  lpbuffer.BaseAddress:=pointer(VirtualAddress and $fffffffffffff000);
  result:=false;
  pml4index:=(VirtualAddress shr 39) and $1ff;
  pagedirptrindex:=(VirtualAddress shr 30) and $1ff;
  pagedirindex:=(VirtualAddress shr 21) and $1ff;
  pagetableindex:=(VirtualAddress shr 12) and $1ff;
  offset:=VirtualAddress and $fff;

  if ReadPhysicalMemory(0,pointer(cr3+pml4index*8),@pml4entry,8,x) then
  begin
    if (pml4entry and 1)=1 then
    begin
      pml4entry:=pml4entry and MAXPHYADDRMASKPB;
      if ReadPhysicalMemory(0,pointer(pml4entry+pagedirptrindex*8),@pagedirptrentry,8,x) then
      begin
        if (pagedirptrentry and 1)=1 then
        begin
          pagedirptrentry:=pagedirptrentry and MAXPHYADDRMASKPB;
          if ReadPhysicalMemory(0,pointer(pagedirptrentry+pagedirindex*8),@pagedirentry,8,x) then
          begin
            if (pagedirentry and 1)=1 then
            begin
              if (pagedirentry and (1 shl 7))>0 then
              begin
                lpbuffer.AllocationBase:=pointer(VirtualAddress and $ffffffffffe00000);
                lpbuffer.AllocationProtect:=PAGE_EXECUTE_READWRITE;
                lpbuffer.Protect:=page_entry_to_protection(pagedirentry);
                lpbuffer.RegionSize:=$200000-(lpbuffer.BaseAddress-lpbuffer.AllocationBase);
                lpbuffer.state:=MEM_COMMIT;
                lpbuffer._Type:=MEM_PRIVATE;
                exit(true);
              end
              else
              begin
                pagedirentry:=pagedirentry and MAXPHYADDRMASKPB;
                if ReadPhysicalMemory(0,pointer(pagedirentry+pagetableindex*8),@pagetableentry,8,x) then
                begin
                  if (pagetableentry and 1)=1 then
                  begin
                    lpbuffer.AllocationBase:=pointer(VirtualAddress and $fffffffffffff000);
                    lpbuffer.AllocationProtect:=PAGE_EXECUTE_READWRITE;
                    lpbuffer.Protect:=page_entry_to_protection(pagetableentry);
                    lpbuffer.RegionSize:=4096;
                    lpbuffer.state:=MEM_COMMIT;
                    lpbuffer._Type:=MEM_PRIVATE;
                    exit(true);
                  end;
                end;
              end;
            end;
          end;
        end;
      end;
    end;
  end;
end;

function VirtualToPhysicalCR3(cr3: QWORD; VirtualAddress: QWORD; var PhysicalAddress: QWORD): boolean;
var
  pml4index: integer;
  pagedirptrindex: integer;
  pagedirindex: integer;
  pagetableindex: integer;
  offset: integer;

  pml4entry: QWORD;
  pagedirptrentry: QWORD;
  pagedirentry: qword;
  pagetableentry: qword;

  x: PTRUINT;
begin
  cr3:=cr3 and MAXPHYADDRMASKPB;

  result:=false;
  pml4index:=(VirtualAddress shr 39) and $1ff;
  pagedirptrindex:=(VirtualAddress shr 30) and $1ff;
  pagedirindex:=(VirtualAddress shr 21) and $1ff;
  pagetableindex:=(VirtualAddress shr 12) and $1ff;
  offset:=VirtualAddress and $fff;

  if ReadPhysicalMemory(0,pointer(cr3+pml4index*8),@pml4entry,8,x) then
  begin
    if (pml4entry and 1)=1 then
    begin
      pml4entry:=pml4entry and MAXPHYADDRMASKPB;
      if ReadPhysicalMemory(0,pointer(pml4entry+pagedirptrindex*8),@pagedirptrentry,8,x) then
      begin
        if (pagedirptrentry and 1)=1 then
        begin
          pagedirptrentry:=pagedirptrentry and MAXPHYADDRMASKPB;
          if ReadPhysicalMemory(0,pointer(pagedirptrentry+pagedirindex*8),@pagedirentry,8,x) then
          begin
            if (pagedirentry and 1)=1 then
            begin
              if (pagedirentry and (1 shl 7))>0 then
              begin
                PhysicalAddress:=(pagedirentry and MAXPHYADDRMASKPB) + (VirtualAddress and $1fffff);
                exit(true);
              end
              else
              begin
                pagedirentry:=pagedirentry and MAXPHYADDRMASKPB;
                if ReadPhysicalMemory(0,pointer(pagedirentry+pagetableindex*8),@pagetableentry,8,x) then
                begin
                  if (pagetableentry and 1)=1 then
                  begin
                    PhysicalAddress:=(pagetableentry and MAXPHYADDRMASKPB)+Offset;
                    exit(true);
                  end;
                end;
              end;
            end;
          end;
        end;
      end;
    end;
  end;
end;

function virtual_query_ex_cr3(cr3: QWORD; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;
var
  currentmbi: TMEMORYBASICINFORMATION;
  nextreadable: ptruint;
  p: ptruint;
begin
  if not verify_address(qword(lpAddress)) then
    exit(0);

  result:=0;
  lpbuffer.BaseAddress:=pointer(ptruint(lpAddress) and $fffffffffffff000);

  if get_page_info_cr3(cr3,qword(lpAddress), lpBuffer) then
  begin
    p:=ptruint(lpBuffer.BaseAddress)+lpBuffer.RegionSize;

    while lpBuffer.RegionSize<$20000000 do
    begin
      if get_page_info_cr3(cr3,p,currentmbi) then
      begin
        if currentmbi.Protect=lpBuffer.Protect then
        begin
          p:=ptruint(currentmbi.BaseAddress)+currentmbi.RegionSize;
          lpBuffer.RegionSize:=p-ptruint(lpBuffer.BaseAddress);
        end
        else
          exit(dwLength);
      end
      else
        exit(dwlength);
    end;

    lpBuffer.RegionSize:=p-ptruint(lpBuffer.BaseAddress);
  end
  else
  begin

    if get_next_readable_page_cr3(cr3, ptruint(lpaddress), nextReadable) then
    begin
      lpBuffer.AllocationBase:=lpbuffer.BaseAddress;
      lpBuffer.RegionSize:=nextReadable-ptruint(lpBuffer.BaseAddress);
      lpbuffer.Protect:=PAGE_NOACCESS;
      lpbuffer.state:=MEM_FREE;
      lpbuffer._Type:=0;
      exit(dwlength);
    end
  end;
end;

function ReadProcessMemoryCR3(cr3: QWORD; lpBaseAddress, lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL; stdcall;
var
  currentAddress: qword;
  PA: qword;
  i: integer;
  x: PtrUInt;

  blocksize: integer;
begin
  if not verify_address(qword(lpBaseAddress)) then
  begin
    lpNumberOfBytesRead:=0;
    exit(false);
  end;

  cr3:=cr3 and MAXPHYADDRMASKPB;

  result:=false;
  if nsize=0 then exit(false);

  lpNumberOfBytesRead:=0;
  currentAddress:=qword(lpBaseAddress);

  while nsize>0 do
  begin
    blocksize:=min(nsize, $1000-(currentAddress and $fff));

    if not VirtualToPhysicalCR3(cr3, currentaddress, PA) then exit;
    if not ReadPhysicalMemory(0, pointer(PA), lpBuffer, blocksize,x) then exit;

    lpNumberOfBytesRead:=lpNumberOfBytesRead+x;
    inc(currentAddress, x);
    lpBuffer:=pointer(qword(lpbuffer)+x);
    dec(nsize,x);

  end;

  result:=true;
end;

function write_process_memory_cr3(cr3: QWORD; lpBaseAddress, lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL; stdcall;
var
  currentAddress: qword;
  PA: qword;
  i: integer;
  x: PtrUInt;

  blocksize: integer;
begin
  if not verify_address(qword(lpBaseAddress)) then
  begin
    lpNumberOfBytesWritten:=0;
    exit(false);
  end;

  cr3:=cr3 and MAXPHYADDRMASKPB;

  result:=false;
  if nsize=0 then exit(false);

  lpNumberOfBytesWritten:=0;
  currentAddress:=qword(lpBaseAddress);

  while nsize>0 do
  begin
    blocksize:=min(nsize, $1000-(currentAddress and $fff));

    if not VirtualToPhysicalCR3(cr3, currentaddress, PA) then exit;
    if not WritePhysicalMemory(0, pointer(PA), lpBuffer, blocksize,x) then exit;

    lpNumberOfBytesWritten:=lpNumberOfBytesWritten+x;
    inc(currentAddress, x);
    lpBuffer:=pointer(qword(lpbuffer)+x);
    dec(nsize,x);
  end;

  result:=true;
end;

{$endif}

function WriteProcessMemory(hProcess: THandle; const lpBaseAddress: Pointer;
  lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL; stdcall;
var
  {$ifndef STANDALONECH}
  wle: t_write_log_entry;
  {$endif}
  x: PTRUINT;
  cr3: ptruint;
begin
  {$ifndef darwin}
  if not verify_address(qword(lpBaseAddress)) then
  begin
    lpNumberOfBytesWritten := 0;
    exit(False);
  end;
  {$endif}

  Result := False;
  {$ifndef STANDALONECH}
  wle := nil;

  if log_writes then
  begin
    if nsize < 64 * 1024 * 1024 then
    begin
      wle := t_write_log_entry.Create;
      wle.address := ptruint(lpBaseAddress);

      getmem(wle.originalbytes, nsize);
      ReadProcessMemory(hProcess, lpBaseaddress, wle.originalbytes, nsize, x);
      wle.originalsize := x;
    end;
  end;
  {$endif}

  {$ifdef windows}
  {$ifdef cpu64}
  {$ifndef STANDALONECH}
  if (((qword(lpBaseAddress) and (qword(1) shl 63))<>0) and
      (@write_process_memory_actual=default_wpm) and
      isRunningDEENGVM)
  or
      deengvm_watch_bp_active
 then
  begin
    if dbk32functions.GetCR3(hProcess, cr3) then
      result:=write_process_memory_cr3(cr3, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesWritten);
  end
  else
  {$endif}
  {$endif}
{$endif}
  Result := write_process_memory_actual(hProcess, lpBaseAddress, lpbuffer, nSize,
    lpNumberOfBytesWritten);

  {$ifndef STANDALONECH}
  if Result and log_writes and (wle <> nil) then
  begin
    getmem(wle.newbytes, lpNumberOfBytesWritten);
    ReadProcessMemory(hProcess, lpBaseaddress, wle.newbytes, lpNumberOfBytesWritten, x);
    wle.newsize := x;
    add_write_log_entry_to_list(wle);
  end;
  {$endif}
end;

function ReadProcessMemory(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer;
  nSize: size_t; var lpNumberOfBytesRead: PTRUINT): BOOL; stdcall;
var
  cr3: ptruint;
begin
  {$ifndef darwin}
  if not verify_address(qword(lpBaseAddress)) then
  begin
    lpNumberOfBytesRead := 0;
    exit(False);
  end;
  {$endif}

  {$ifdef windows}
  {$ifdef cpu64}
  {$ifndef STANDALONECH}
  if (((qword(lpBaseAddress) and (qword(1) shl 63))<>0) and
     (default_rpm=@read_process_memory_actual) and
     isRunningDEENGVM)
  or
     deengvm_watch_bp_active
 then
  begin
    if dbk32functions.GetCR3(hProcess, cr3) then
      exit(ReadProcessMemoryCR3(cr3, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesRead));
  end;
  {$endif}
  {$endif}
{$endif}
  Result := read_process_memory_actual(hProcess, lpBaseAddress, lpBuffer, nsize, lpNumberOfBytesRead);
end;

function VirtualQueryEx(hProcess: THandle; lpAddress: Pointer;
  var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;
var
  cr3: ptruint;
begin
  {$ifdef windows}
  {$ifdef cpu64}
  {$ifndef STANDALONECH}
  if force_cr3_virtual_query_ex then
  begin
    if dbk32functions.GetCR3(hProcess, cr3) then
      exit(virtual_query_ex_cr3(cr3, lpAddress, lpBuffer, dwLength));
  end;
  {$endif}
  {$endif}
{$endif}
  Result := virtual_query_ex_actual(hProcess, lpAddress, lpBuffer, dwLength);
end;

function virtual_query_ex_start_cache_stub(hProcess: THandle; flags: dword): boolean;
begin
  Result := False;
end;

procedure virtual_query_ex_end_cache_stub(hProcess: THandle);
begin
end;

{$endif}

function Is64bitOS: boolean;
  {$ifndef CPU64 }
var
  iswow64: BOOL;
  {$endif}
begin
  {$ifndef CPU64 }

  Result := False;
  {$ifdef windows}
  if assigned(IsWow64Process) then
  begin
    iswow64:=false;
    if IsWow64Process(GetCurrentProcess,iswow64) and iswow64 then
      result:=true;
  end;
{$endif}
  {$else}
  result:=true;
{$endif}
end;

function is64_bit_process(processhandle: THandle): boolean;
var
  iswow64: BOOL;
begin
  {$ifdef darwin}
  outputdebugstring('newkernelhandler.is64bitprocess');
  exit(macport.is64bit(processhandle));
{$endif}
  {$ifdef windows}
  result:=true;
  if Is64bitOS then
  begin
    iswow64:=false;
    if IsWow64Process(processhandle,iswow64) then
    begin
      if iswow64 then
        result:=false;

    end
    else
      result:=false;

  end else result:=false;
{$else}
  {$ifdef cpu64}
    result:=true;
{$else}
  Result := False;
  {$endif}
  {$endif}
end;

{$ifdef windows}
procedure needs_deengvm(reason: string='');
var r: string;
begin
{$ifndef JNI}
  if (not isRunningDEENGVM) then
  begin
    r:=reason;
    if r='' then
      r:=rs_to_use_this_function_you_will_need_to_run_deengvm;
    if isDEENGVMCapable and (MessageDlg(r, mtWarning, [mbyes, mbno], 0)=mryes) then
    begin
      LaunchDEENGVM(-1);
      if not isRunningDEENGVM then raise exception.Create(rs_did_not_load_deengvm);
    end;

    if not isRunningDEENGVM then
      raise exception.create(rs_deengvm_is_not_loaded_this_feature_is_not_usable);
  end;
{$endif}

end;

{$endif}

function loaddeengvmifneeded(reason: string = ''): BOOL; stdcall;
var
  signed: BOOL;
  r: string;
begin
  {$if defined(windows) and not defined(STANDALONECH)}
  result:=isRunningDEENGVM;
  if result then exit;

  r:=reason;
  if r='' then r:=rs_to_use_this_function_you_will_need_to_run_deengvm;

{$ifndef JNI}
  LoadDBK32;
  if assigned(isDriverLoaded) then
  begin
    result:=false;
    if Is64bitOS and (not isRunningDEENGVM) then
    begin
      if isDEENGVMCapable then
      begin
        signed:=false;
        if isDriverLoaded(@signed) then
        begin
          if (MainThreadID=GetCurrentThreadId) and (MessageDlg(r, mtWarning, [mbyes, mbno], 0)<>mryes) then
            exit;

          LaunchDEENGVM(-1);
          if not isRunningDEENGVM then raise exception.Create(rs_did_not_load_deengvm);
          result:=true;

          if (MainThreadID=GetCurrentThreadId) then
            memory_browser.Kerneltools1.enabled:=true;

        end else
        begin
          if signed then
            raise exception.Create(rs_please_reboot_and_press_f8_before_windows_boots)
          else
            raise exception.Create(rs_the_driver_needs_to_be_loaded_to_be_able_to_use_this_function);
        end;
      end else raise exception.Create(rs_your_cpu_must_be_able_to_run_deengvm_to_use_this_function);
    end
    else result:=true;

  end;
{$endif}
{$else}
  Result := False;
  {$endif}
end;

function isRunningDEENGVM: boolean;
begin
  {$if defined(windows) and not defined(STANDALONECH)}
  result:=deengvm_version>0;
{$else}
  Result := False;
  {$endif}
end;

{$ifdef CPUX86_64}
{$define MAYUSEDEENGVM}
{$endif}

{$ifdef CPUi386}
{$define MAYUSEDEENGVM}
{$endif}

{$ifndef MAYUSEDEENGVM}
function is_intel: boolean;
begin
  Result := False;
end;

function isAMD: boolean;
begin
  Result := False;
end;

function isDEENGVMCapable: boolean;
begin
  Result := False;
end;

function has_ept_support: boolean;
begin
  Result := False;
end;

{$else}
function is_intel: boolean;
var a,b,c,d: dword;
begin
  asm

    push {$ifdef cpu64}rax{$else}eax{$endif}
    push {$ifdef cpu64}rbx{$else}ebx{$endif}
    push {$ifdef cpu64}rcx{$else}ecx{$endif}
    push {$ifdef cpu64}rdx{$else}edx{$endif}
    mov eax,0
    cpuid
    mov a,eax
    mov b,ebx
    mov c,ecx
    mov d,edx
    pop {$ifdef cpu64}rdx{$else}edx{$endif}
    pop {$ifdef cpu64}rcx{$else}ecx{$endif}
    pop {$ifdef cpu64}rbx{$else}ebx{$endif}
    pop {$ifdef cpu64}rax{$else}eax{$endif}
  end;

  result:=(b=$756e6547) and (d=$49656e69) and (c=$6c65746e);
end;

function isAMD: boolean;
var a,b,c,d: dword;
begin
  asm

    push {$ifdef cpu64}rax{$else}eax{$endif}
    push {$ifdef cpu64}rbx{$else}ebx{$endif}
    push {$ifdef cpu64}rcx{$else}ecx{$endif}
    push {$ifdef cpu64}rdx{$else}edx{$endif}
    mov eax,0
    cpuid
    mov a,eax
    mov b,ebx
    mov c,ecx
    mov d,edx
    pop {$ifdef cpu64}rdx{$else}edx{$endif}
    pop {$ifdef cpu64}rcx{$else}ecx{$endif}
    pop {$ifdef cpu64}rbx{$else}ebx{$endif}
    pop {$ifdef cpu64}rax{$else}eax{$endif}
  end;

  result:=(b=$68747541) and (d=$69746e65) and (c=$444d4163);
end;

function isDEENGVMCapable: boolean;
var a,b,c,d: dword;
begin
  result:=false;
  {$IFDEF windows}
  if not isRunningDEENGVM then
  begin
    if is_intel then
    begin
      asm
        push {$ifdef cpu64}rax{$else}eax{$endif}
        push {$ifdef cpu64}rbx{$else}ebx{$endif}
        push {$ifdef cpu64}rcx{$else}ecx{$endif}
        push {$ifdef cpu64}rdx{$else}edx{$endif}
        mov eax,1
        cpuid
        mov a,eax
        mov b,ebx
        mov c,ecx
        mov d,edx
        pop {$ifdef cpu64}rdx{$else}edx{$endif}
        pop {$ifdef cpu64}rcx{$else}ecx{$endif}
        pop {$ifdef cpu64}rbx{$else}ebx{$endif}
        pop {$ifdef cpu64}rax{$else}eax{$endif}
      end;

      if ((c shr 5) and 1)=1 then
        result:=true;
    end
    else
    if isAMD then
    begin
{$ifdef DEENGVMFORAMDISWORKING}
      asm
        push {$ifdef cpu64}rax{$else}eax{$endif}
        push {$ifdef cpu64}rbx{$else}ebx{$endif}
        push {$ifdef cpu64}rcx{$else}ecx{$endif}
        push {$ifdef cpu64}rdx{$else}edx{$endif}
        mov eax,$80000001
        cpuid
        mov a,eax
        mov b,ebx
        mov c,ecx
        mov d,edx
        pop {$ifdef cpu64}rdx{$else}edx{$endif}
        pop {$ifdef cpu64}rcx{$else}ecx{$endif}
        pop {$ifdef cpu64}rbx{$else}ebx{$endif}
        pop {$ifdef cpu64}rax{$else}eax{$endif}
      end;

      if ((c shr 2) and 1)=1 then
        result:=true;
{$else}
      result:=false;
{$endif}

    end;

  end else result:=true;
{$ENDIF}
end;

function has_ept_support: boolean;
const
  IA32_VMX_BASIC_MSR=$480;
  IA32_VMX_TRUE_PROCBASED_CTLS_MSR=$48e;
  IA32_VMX_PROCBASED_CTLS_MSR=$482;
  IA32_VMX_PROCBASED_CTLS2_MSR=$48b;
var procbased1flags: DWORD;
begin
  {$if defined(windows) and not defined(STANDALONECH)}
  try
    result:=isDEENGVMCapable;

    if assigned(isDriverLoaded) and isDriverLoaded(nil) then
    begin
      if is_intel then
      begin
        result:=false;
        if (readMSR(IA32_VMX_BASIC_MSR) and (1 shl 55))<>0 then
          procbased1flags:=readMSR(IA32_VMX_TRUE_PROCBASED_CTLS_MSR) shr 32
        else
          procbased1flags:=readMSR(IA32_VMX_PROCBASED_CTLS_MSR) shr 32;

        if (procbased1flags and (1 shl 31))<>0 then
        begin
          if ((readMSR(IA32_VMX_PROCBASED_CTLS2_MSR) shr 32) and (1 shl 1))<>0 then
            result:=true;
        end;

      end
      else
      if isAMD then
        result:=true;
    end;

  except
    result:=false;
  end;
  {$else}
  result:=false;
  {$endif}
end;

{$endif}

{$ifdef windows}

procedure LoadDBK32; stdcall;
begin
{$if defined(windows) and not defined(STANDALONECH)}
  if not dbk_loaded then
  begin
    outputdebugstring('LoadDBK32');

    DBK32Initialize;
    dbk_loaded:=(dbk32functions.hdevice<>0) and (dbk32functions.hdevice<>INVALID_HANDLE_VALUE);

    GetThreadsProcessOffset:=@dbk32functions.GetThreadsProcessOffset;
    GetThreadListEntryOffset:=@dbk32functions.GetThreadListEntryOffset;
    GetDebugportOffset:=@dbk32functions.GetDebugportOffset;

    GetCR4:=@dbk32functions.GetCR4;
    GetCR3:=@dbk32functions.GetCR3;
    GetCR0:=@dbk32functions.GetCR0;
    GetSDT:=@dbk32functions.GetSDT;
    GetSDTShadow:=@dbk32functions.GetSDTShadow;

    StartProcessWatch:=@dbk32functions.StartProcessWatch;
    WaitForProcessListData:=@dbk32functions.WaitForProcessListData;
    GetProcessNameFromID:=@dbk32functions.GetProcessNameFromID;
    GetProcessNameFromPEProcess:=@dbk32functions.GetProcessNameFromPEProcess;

    GetIDTs:=@dbk32functions.GetIDTs;

    GetIDTCurrentThread:=@dbk32functions.GetIDTCurrentThread;
    GetGDT:=@dbk32functions.GetGDT;
    MakeWritable:=@dbk32functions.MakeWritable;
    GetLoadedState:=@dbk32functions.GetLoadedState;

    DBKResumeThread:=@dbk32functions.DBKResumeThread;
    DBKSuspendThread:=@dbk32functions.DBKSuspendThread;

    DBKResumeProcess:=@dbk32functions.DBKResumeProcess;
    DBKSuspendProcess:=@dbk32functions.DBKSuspendProcess;

    KernelAlloc:=@dbk32functions.KernelAlloc;
    KernelAlloc64:=@dbk32functions.KernelAlloc64;
    GetKProcAddress:=@dbk32functions.GetKProcAddress;
    GetKProcAddress64:=@dbk32functions.GetKProcAddress64;

    GetSDTEntry:= @dbk32functions.GetSDTEntry;
    GetSSDTEntry:=@dbk32functions.GetSSDTEntry;

    LaunchDEENGVM:=@dbk32functions.LaunchDEENGVM;

    CreateRemoteAPC:=@dbk32functions.CreateRemoteAPC;

    DBKDebug_ContinueDebugEvent:=@debug.DBKDebug_ContinueDebugEvent;
    DBKDebug_WaitForDebugEvent:=@debug.DBKDebug_WaitForDebugEvent;
    DBKDebug_GetDebuggerState:=@debug.DBKDebug_GetDebuggerState;
    DBKDebug_SetDebuggerState:=@debug.DBKDebug_SetDebuggerState;

    DBKDebug_SetGlobalDebugState:=@debug.DBKDebug_SetGlobalDebugState;
    DBKDebug_SetAbilityToStepKernelCode:=@debug.DBKDebug_SetAbilityToStepKernelCode;
    DBKDebug_StartDebugging:=@debug.DBKDebug_StartDebugging;
    DBKDebug_StopDebugging:=@debug.DBKDebug_StopDebugging;
    DBKDebug_GD_SetBreakpoint:=@debug.DBKDebug_GD_SetBreakpoint;

    {$ifdef cemain}
    if pluginhandler<>nil then
      pluginhandler.handlechangedpointers(0);
    {$endif}

    memory_browser.Kerneltools1.Enabled:=dbk_loaded or isRunningDEENGVM;
    memory_browser.mi_cr3_switcher.visible:=memory_browser.Kerneltools1.Enabled;
  end;
{$endif}
end;

{$endif}

procedure dbk_file_as_memory; overload;
begin
  {$if defined(windows) and not defined(STANDALONECH)}
  use_file_as_memory:=true;
  usephysical:=false;
  Usephysicaldeengvm:=false;
  read_process_memory_actual:=@read_process_memory_file;
  write_process_memory_actual:=@write_process_memory_file;
  virtual_query_ex_actual:=@virtual_query_ex_file;

  {$ifdef cemain}
  if pluginhandler<>nil then
    pluginhandler.handlechangedpointers(3);
  {$endif}
{$endif}
end;

procedure dbk_file_as_memory(fn: string; baseaddress: ptruint = 0); overload;
begin
  {$if defined(windows) and not defined(STANDALONECH)}
  filehandler.filename:=filename;
  if filehandler.filedata<>nil then
    freeandnil(filehandler.filedata);

  filehandler.filedata:=tmemorystream.create;
  filehandler.filedata.LoadFromFile(fn);
  filehandler.filebaseaddress:=baseaddress;
  dbk_file_as_memory;
{$endif}
end;

{$ifdef windows}

function VirtualQueryExPhysical(hProcess: THandle; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD): DWORD; stdcall;
var buf:_MEMORYSTATUS;
begin
{$if defined(windows) and not defined(STANDALONECH)}

  if dbk32functions.hdevice<>INVALID_HANDLE_VALUE then
  begin
    result:=dbk32functions.VirtualQueryExPhysical(hProcess, lpAddress, lpBuffer, dwLength);
  end
  else
  begin
    GlobalMemoryStatus(buf);

    lpBuffer.BaseAddress:=pointer((ptrUint(lpAddress) div $1000)*$1000);
    lpbuffer.AllocationBase:=lpbuffer.BaseAddress;
    lpbuffer.AllocationProtect:=PAGE_EXECUTE_READWRITE;
    lpbuffer.RegionSize:=buf.dwTotalPhys-ptrUint(lpBuffer.BaseAddress);
    lpbuffer.RegionSize:=lpbuffer.RegionSize+($1000-lpbuffer.RegionSize mod $1000);

    lpbuffer.State:=mem_commit;
    lpbuffer.Protect:=PAGE_EXECUTE_READWRITE;
    lpbuffer._Type:=MEM_PRIVATE;

    if (ptrUint(lpAddress)>buf.dwTotalPhys)
 then
    begin
      zeromemory(@lpbuffer,dwlength);
      result:=0
    end
    else
      result:=dwlength;

  end;
{$endif}
end;

procedure dbk_physical_memory_deengvm;
begin
{$ifdef cemain}
  use_file_as_memory:=false;
  usephysical:=false;
  usephysicaldeengvm:=true;
  read_process_memory_actual:=@read_process_memory_phys;
  write_process_memory_actual:=@write_process_memory_phys;
  virtual_query_ex_actual:=@virtual_query_ex_phys;

  if pluginhandler<>nil then
    pluginhandler.handlechangedpointers(3);

{$endif}
end;

procedure dbk_physical_memory;
begin
{$if defined(windows) and not defined(STANDALONECH)}
  LoadDBK32;
  If not dbk_loaded then exit;

  UsePhysical:=true;
  Usephysicaldeengvm:=false;
  if use_file_as_memory then
  begin
    if filedata<>nil then
      freeandnil(filedata);
  end;
  use_file_as_memory:=false;
  read_process_memory_actual:=@ReadPhysicalMemory;
  write_process_memory_actual:=@WritePhysicalMemory;
  virtual_query_ex_actual:=@VirtualQueryExPhysical;

  {$ifdef cemain}
  if pluginhandler<>nil then
    pluginhandler.handlechangedpointers(4);
  {$endif}
{$endif}
end;

procedure dbk_process_memory;
begin
{$if defined(windows) and not defined(STANDALONECH)}
  usephysical:=false;
  Usephysicaldeengvm:=false;

  if dbk_read_write then
    use_dbk_read_write_memory
  else
    dont_use_dbk_read_write_memory;

  if usedbkquery then
    use_dbk_query_memory_region
  else
    dont_use_dbk_query_memory_region;

  if filedata<>nil then
    freeandnil(filedata);

  use_file_as_memory:=false;
{$endif}
end;

procedure dont_use_dbk_query_memory_region;
begin
{$if defined(windows) and not defined(STANDALONECH)}
  virtual_query_ex_actual:=GetProcAddress(WindowsKernel,'VirtualQueryEx');
  usedbkquery:=false;
  if usephysicaldeengvm then dbk_physical_memory_deengvm;
  if usephysical then dbk_physical_memory;
  if use_file_as_memory then dbk_file_as_memory;

  {$ifdef cemain}
  if pluginhandler<>nil then
    pluginhandler.handlechangedpointers(5);
  {$endif}
{$endif}
end;

procedure use_dbk_query_memory_region;
begin
{$if defined(windows) and not defined(STANDALONECH)}
  LoadDBK32;
  If not dbk_loaded then exit;
  use_dbk_open_process;
  virtual_query_ex_actual:=@VQE;
  usedbkquery:=true;

  if usephysical then dbk_physical_memory;
  if usephysicaldeengvm then dbk_physical_memory_deengvm;
  if use_file_as_memory then dbk_file_as_memory;

  {$ifdef cemain}
  if pluginhandler<>nil then
    pluginhandler.handlechangedpointers(6);
  {$endif}
{$endif}
end;

procedure dont_use_dbk_read_write_memory;
begin
{$if defined(windows) and not defined(STANDALONECH)}
  dbk_read_write:=false;
  read_process_memory_actual:=GetProcAddress(WindowsKernel,'ReadProcessMemory');
  write_process_memory_actual:=GetProcAddress(WindowsKernel,'WriteProcessMemory');
  VirtualAllocEx:=GetProcAddress(WindowsKernel,'VirtualAllocEx');
  if usephysical then dbk_physical_memory;
  if usephysicaldeengvm then dbk_physical_memory_deengvm;
  if use_file_as_memory then dbk_file_as_memory;

  {$ifdef cemain}
  if pluginhandler<>nil then
    pluginhandler.handlechangedpointers(7);
  {$endif}
{$endif}
end;

procedure use_dbk_read_write_memory;
var
  nthookscript: Tstringlist;
  func: pointer;
  old: pointer;
  olds: string;
begin
{$if defined(windows) and not defined(STANDALONECH)}
  LoadDBK32;
  If not dbk_loaded then exit;
  use_dbk_open_process;
  read_process_memory_actual:=@RPM;
  write_process_memory_actual:=@WPM;
  VirtualAllocEx:=@VAE;
  dbk_read_write:=true;
  if usephysical then dbk_physical_memory;
  if usephysicaldeengvm then dbk_physical_memory_deengvm;
  if use_file_as_memory then dbk_file_as_memory;

  {$ifdef cemain}
  if pluginhandler<>nil then
    pluginhandler.handlechangedpointers(8);
  {$endif}
{$endif}

{$ifdef privatebuild}
  if not assigned(OldNtQueryInformationProcess) then
  begin
    nthookscript:=tstringlist.create;

    func:=GetProcAddress(ntdll_handle,'NtQueryInformationProcess');
    generate_api_hook_script(nthookscript,IntToHex(ptruint(func),8),IntToHex(ptruint(@dbk_NtQueryInformationProcess),8),inttohex(ptruint(@@oldNtQueryInformationProcess),8),'0',true);
    auto_assemble(nthookscript, false, true, false, true);

    nthookscript.clear;

    func:=GetProcAddress(ntdll_handle,'NtReadVirtualMemory');
    generate_api_hook_script(nthookscript,IntToHex(ptruint(func),8),IntToHex(ptruint(@dbk_NtReadVirtualMemory),8),inttohex(ptruint(@@oldNtReadVirtualMemory),8),'0',true);
    auto_assemble(nthookscript, false, true, false, true);

    nthookscript.free;
  end;
{$endif}

end;

procedure dont_use_dbk_open_process;
begin
{$if defined(windows) and not defined(STANDALONECH)}
  OpenProcess:=GetProcAddress(WindowsKernel,'OpenProcess');
  OpenThread:=GetProcAddress(WindowsKernel,'OpenThread');

  {$ifdef cemain}
  pluginhandler.handlechangedpointers(9);
  {$endif}
{$endif}
end;

procedure use_dbk_open_process;
var
  nthookscript: Tstringlist;
  zwc: pointer;
  func: pointer;
begin
{$if defined(windows) and not defined(STANDALONECH)}
  LoadDBK32;
  If not dbk_loaded then exit;
  OpenProcess:=@OP;
  OpenThread:=@OT;

  {$ifdef privatebuild}
  nthookscript:=tstringlist.create;

  if not assigned(oldNtOpenProcess) then
  begin
    nthookscript.clear;
    func:=GetProcAddress(ntdll_handle,'NtOpenProcess');
    generate_api_hook_script(nthookscript,IntToHex(ptruint(func),8),IntToHex(ptruint(@NOP),8),IntToHex(ptruint(@@oldNtOpenProcess),8),'0',true);
    auto_assemble(nthookscript, false, true, false, true);
  end;

  if not assigned(oldZwClose) then
  begin
    nthookscript.clear;
    func:=GetProcAddress(ntdll_handle,'NtClose');
    generate_api_hook_script(nthookscript,IntToHex(ptruint(func),8),IntToHex(ptruint(@ZC),8),IntToHex(ptruint(@@oldZwClose),8),'0',true);
    auto_assemble(nthookscript, false, true, false, true);
  end;

  nthookscript.free;
  {$endif}

  {$ifdef cemain}
  pluginhandler.handlechangedpointers(10);
  {$endif}
{$endif}
end;

function get_large_page_minimum_stub: SIZE_T; stdcall;
begin
  result:=0;
end;

procedure OutputDebugString(msg: string);
begin
{$ifndef NoODS}
  {$ifdef windows}
    windows.outputdebugstring(pchar(msg));
  {$endif}

  {$ifdef android}
    log(msg);
  {$endif}
{$endif}
end;

{$endif}

{$ifndef STANDALONECH}
procedure init_max_phys_mask;
var
  cpuidr: tcpuid_result;
  iswow: BOOL;
begin
  cpuidr := CPUID($80000008, 0);
  outputdebugstring(format('cpuid $80000008=%x, %x, %x, %x', [cpuidr.eax,
    cpuidr.ebx, cpuidr.ecx, cpuidr.edx]));

  if cpuidr.eax <> 0 then
  begin
    MAXPHYADDR := cpuidr.eax and $ff;
    MAXPHYADDRMASK := qword($ffffffffffffffff);
    MAXPHYADDRMASK := MAXPHYADDRMASK shr MAXPHYADDR;
    MAXPHYADDRMASK := not (MAXPHYADDRMASK shl MAXPHYADDR);
    MAXPHYADDRMASKPB := MAXPHYADDRMASK and qword($fffffffffffff000);

    MAXLINEARADDR := (cpuidr.eax shr 8) and $ff;
    MAXLINEARADDRMASK := qword($ffffffffffffffff);
    MAXLINEARADDRMASK := MAXLINEARADDRMASK shr MAXLINEARADDR;
    MAXLINEARADDRMASK := MAXLINEARADDRMASK shl MAXLINEARADDR;

    MAXLINEARADDRTEST := qword(1) shl (MAXLINEARADDR - 1);

    {$ifdef cpu64}
    MAXPHYADDRMASKPBBIG:=MAXPHYADDRMASK and qword($ffffffffffe00000);
{$else}
    MAXPHYADDRMASKPBBIG := MAXPHYADDRMASK and qword($ffffffffffc00000);

    if assigned(IsWow64Process) then
    begin
      if IsWow64Process(GetCurrentProcess, iswow) then
      begin
        if iswow then
          MAXPHYADDRMASKPBBIG := MAXPHYADDRMASK and qword($ffffffffffe00000);
      end;
    end;

    {$endif}
  end
  else
  begin
    MAXPHYADDRMASK := qword($ffffffffffffffff);
    MAXLINEARADDRMASK := qword($ffffffffffffffff);
  end;
end;
{$endif}

{$ifdef windows}
procedure get_lbr_offset;
var x: TDebuggerState;
begin
  OutputDebugString('Offset of LBR_Count='+inttostr(ptruint(@x.LBR_Count)-ptruint(@x)));
  OutputDebugString('sizeof fxstate = '+inttostr(sizeof(x.fxstate)));
end;

function no_get_logical_processor_information(Buffer: PSYSTEM_LOGICAL_PROCESSOR_INFORMATION; ReturnedLength: PDWORD): BOOL; stdcall;
begin
  ReturnedLength^:=0;
  result:=false;
end;

{$ifdef windows}
function get_region_info_windows(hProcess: THandle; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD; var mapsline: string): DWORD;  stdcall;
var
  i: integer;
  mappedfilename: pchar;

begin
  result:=VirtualQueryEx(hProcess, lpAddress, lpBuffer, dwLength);

  if (result=sizeof(lpbuffer)) then
  begin
    getmem(mappedfilename,256);
    i:=GetMappedFileName(hProcess,lpBuffer.BaseAddress, mappedfilename, 255);
    mappedfilename[i]:=#0;
    mapsline:=mappedfilename;

    freememandnil(mappedfilename);
  end;
end;
{$endif}

function get_region_info_stub(hProcess: THandle; lpAddress: Pointer; var lpBuffer: TMemoryBasicInformation; dwLength: DWORD; var mapsline: string): DWORD;  stdcall;
begin
  result:=VirtualQueryEx(hProcess, lpAddress, lpBuffer, dwLength);
  mapsline:='';
end;

var
  psa: thandle;
  u32: thandle;

resourcestring
  rsfucked='Something is really messed up on your computer! You don''t seem to have a kernel!!!!';

{$endif}

initialization
  virtual_query_ex_start_cache := virtual_query_ex_start_cache_stub;
  virtual_query_ex_end_cache := virtual_query_ex_end_cache_stub;

  {$if defined(windows) and not defined(STANDALONECH)}
  dbk_loaded:=false;

  usephysical:=false;
  Usephysicaldeengvm:=false;
  use_file_as_memory:=false;
  usedbkquery:=false;

  deny_list:=true;
  deny_list_global:= false;
  module_list_size:= 0;
  ModuleList:= nil;
  deny_list:= false;

  WindowsKernel:=LoadLibrary('Kernel32.dll');
  if WindowsKernel=0 then Raise Exception.create(rsFucked);

  ntdll_handle:=LoadLibrary('ntdll.dll');

  read_process_memory_actual:=GetProcAddress(WindowsKernel,'ReadProcessMemory');
  write_process_memory_actual:=GetProcAddress(WindowsKernel,'WriteProcessMemory');

  default_rpm:=@read_process_memory_actual;
  default_wpm:=@write_process_memory_actual;

  OpenProcess:=GetProcAddress(WindowsKernel,'OpenProcess');

  virtual_query_ex_actual:=GetProcAddress(WindowsKernel,'VirtualQueryEx');
  VirtualAllocEx:=GetProcAddress(WindowsKernel,'VirtualAllocEx');
  VirtualFreeEx:=GetProcAddress(WindowsKernel,'VirtualFreeEx');

  GetThreadContext:=GetProcAddress(WindowsKernel,'GetThreadContext');
  SetThreadContext:=GetProcAddress(WindowsKernel,'SetThreadContext');

  wow64_get_thread_context:=GetProcAddress(WindowsKernel,'Wow64GetThreadContext');
  wow64_set_thread_context:=GetProcAddress(WindowsKernel,'Wow64SetThreadContext');

  {$ifdef cpu64}
  GetThreadSelectorEntry:=GetProcAddress(WindowsKernel,'Wow64GetThreadSelectorEntry');
  {$endif}

  SuspendThread:=GetProcAddress(WindowsKernel,'SuspendThread');
  ResumeThread:=GetProcAddress(WindowsKernel,'ResumeThread');
  WaitForDebugEvent:=GetProcAddress(WindowsKernel,'WaitForDebugEvent');
  ContinueDebugEvent:=GetProcAddress(WindowsKernel,'ContinueDebugEvent');
  DebugActiveProcess:=GetProcAddress(WindowsKernel,'DebugActiveProcess');
  VirtualProtect:=GetProcAddress(WindowsKernel,'VirtualProtect');
  VirtualProtectEx:=GetProcAddress(WindowsKernel,'VirtualProtectEx');
  CreateRemoteThread:=GetProcAddress(WindowsKernel,'CreateRemoteThread');
  OpenThread:=GetProcAddress(WindowsKernel,'OpenThread');

  CreateToolhelp32Snapshot:=GetProcAddress(WindowsKernel, 'CreateToolhelp32Snapshot');

  Process32First:=   GetProcAddress(WindowsKernel, 'Process32First');
  Process32Next:=    GetProcAddress(WindowsKernel, 'Process32Next');
  Thread32First:=    GetProcAddress(WindowsKernel, 'Thread32First');
  Thread32Next:=     GetProcAddress(WindowsKernel, 'Thread32Next');
  Module32First:=    GetProcAddress(WindowsKernel, 'Module32First');
  Module32Next:=     GetProcAddress(WindowsKernel, 'Module32Next');
  Heap32ListFirst:=  GetProcAddress(WindowsKernel, 'Heap32ListFirst');
  Heap32ListNext:=   GetProcAddress(WindowsKernel, 'Heap32ListNext');

  IsWow64Process:=   GetProcAddress(WindowsKernel, 'IsWow64Process');

  CloseHandle:=GetProcAddress(WindowsKernel, 'CloseHandle');
  GetLogicalProcessorInformation:=GetProcAddress(WindowsKernel, 'GetLogicalProcessorInformation');
  if not assigned(GetLogicalProcessorInformation) then
    GetLogicalProcessorInformation:=@no_get_logical_processor_information;

  GetLargePageMinimum:=GetProcAddress(WindowsKernel, 'GetLargePageMinimum');
  if not assigned(GetLargePageMinimum) then
    GetLargePageMinimum:=@get_large_page_minimum_stub;

  set_process_dep_policy:=GetProcAddress(WindowsKernel, 'SetProcessDEPPolicy');
  get_process_dep_policy:=GetProcAddress(WindowsKernel, 'GetProcessDEPPolicy');

  GetProcessId:=GetProcAddress(WindowsKernel, 'GetProcessId');

  psa:=loadlibrary('Psapi.dll');
  EnumDeviceDrivers:=GetProcAddress(psa,'EnumDeviceDrivers');
  GetDevicedriverBaseNameA:=GetProcAddress(psa,'GetDeviceDriverBaseNameA');
  QueryWorkingSet:=GetProcAddress(psa,'QueryWorkingSet');
  if not assigned(QueryWorkingSet) then
    QueryWorkingSet:=GetProcAddress(WindowsKernel,'K32QueryWorkingSet');

  EmptyWorkingSet:=GetProcAddress(psa,'EmptyWorkingSet');
  if not assigned(EmptyWorkingSet) then
    EmptyWorkingSet:=GetProcAddress(WindowsKernel,'K32EmptyWorkingSet');

  InitializeProcessForWsWatch:=GetProcAddress(psa,'InitializeProcessForWsWatch');
  if not assigned(InitializeProcessForWsWatch) then
    InitializeProcessForWsWatch:=GetProcAddress(WindowsKernel,'K32InitializeProcessForWsWatch');

  GetWsChanges:=GetProcAddress(psa,'GetWsChanges');
  if not assigned(InitializeProcessForWsWatch) then
    InitializeProcessForWsWatch:=GetProcAddress(WindowsKernel,'K32GetWsChanges');

  u32:=loadlibrary('user32.dll');
  PrintWindow:=GetProcAddress(u32,'PrintWindow');
  change_window_message_filter:=GetProcAddress(u32,'ChangeWindowMessageFilter');

  ReadPhysicalMemory:=@dbk32functions.ReadPhysicalMemory;
  WritePhysicalMemory:=@dbk32functions.WritePhysicalMemory;
  GetPhysicalAddress:=@dbk32functions.GetPhysicalAddress;
  IsValidHandle:=@dbk32functions.IsValidHandle;
  isDriverLoaded:=@dbk32functions.isDriverLoaded;

  {$ifdef windows}
  get_region_info:=get_region_info_windows;
  {$else}
  get_region_info:=get_region_info_stub;
  {$endif}

  get_lbr_offset;
{$endif}

  {$ifndef STANDALONECH}
  init_max_phys_mask;
  {$endif}

  {$ifdef darwin}
  read_process_memory_actual:=@macport.ReadProcessMemory;
  write_process_memory_actual:=@macport.WriteProcessMemory;
  SetThreadContext:=@macport.SetThreadContext;
  GetThreadContext:=@macport.GetThreadContext;
  virtual_query_ex_actual:=@macport.Virtualqueryex;
  VirtualProtectEx:=@macport.VirtualProtectEx;
  OpenProcess:=@macport.OpenProcess;
  CreateToolhelp32Snapshot:=@macport.CreateToolhelp32Snapshot;

  Process32First:=@macport.Process32First;
  Process32Next:=@macport.Process32Next;
  Thread32First:=@macport.Thread32First;
  Thread32Next:=@macport.Thread32Next;
  Module32First:=@macport.Module32First;
  Module32Next:=@macport.Module32Next;

  closeHandle:=@macport.closeHandle;
  VirtualAllocEx:=@macport.virtualallocex;
  VirtualFreeEx:=@macport.virtualfreeex;
  CreateRemoteThread:=@macport.CreateRemoteThread;

  get_region_info:=@macport.get_region_info;

{$else}

  {$endif}

finalization

end.
