unit vmxfunctions;

interface

{$mode DELPHI}

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  classes, dialogs, sysutils;

const
  VMCALL_GETVERSION=0;
  VMCALL_CHANGEPASSWORD=1;
  VMCALL_READPHYSICALMEMORY=3;
  VMCALL_WRITEPHYSICALMEMORY=4;
  VMCALL_REDIRECTINT1=9;
  VMCALL_INT1REDIRECTED=10;
  VMCALL_CHANGESELECTORS=12;
  VMCALL_BLOCK_INTERRUPTS=13;
  VMCALL_RESTORE_INTERRUPTS=14;
  VMCALL_GETCR0=18;
  VMCALL_GETCR3=19;
  VMCALL_GETCR4=20;
  VMCALL_RAISEPRIVILEGE=21;
  VMCALL_REDIRECTINT14=22;
  VMCALL_INT14REDIRECTED=23;
  VMCALL_REDIRECTINT3=24;
  VMCALL_INT3REDIRECTED=25;
  VMCALL_READMSR=26;
  VMCALL_WRITEMSR=27;

  VMCALL_SWITCH_TO_KERNELMODE=30;

  VMCALL_DISABLE_DATAPAGEFAULTS= 31;
  VMCALL_ENABLE_DATAPAGEFAULTS= 32;
  VMCALL_GETLASTSKIPPEDPAGEFAULT =33;

  VMCALL_ULTIMAP_PAUSE =34;
  VMCALL_ULTIMAP_RESUME= 35;

  VMCALL_ULTIMAP_DEBUGINFO = 36;
  VMCALL_TESTPSOD = 37;


  VMCALL_GETMEM = 38;
  VMCALL_JTAGBP = 39;
  VMCALL_GETNMICOUNT = 40;

  VMCALL_WATCH_WRITES = 41;
  VMCALL_WATCH_READS = 42;
  VMCALL_WATCH_RETRIEVELOG = 43;
  VMCALL_WATCH_DELETE = 44;

  VMCALL_CLOAK_ACTIVATE = 45;
  VMCALL_CLOAK_DEACTIVATE = 46;
  VMCALL_CLOAK_READORIGINAL = 47;
  VMCALL_CLOAK_WRITEORIGINAL = 48;

  VMCALL_CLOAK_CHANGEREGONBP = 49;
  VMCALL_CLOAK_REMOVECHANGEREGONBP = 50;

  VMCALL_EPT_RESET = 51;

  VMCALL_LOG_CR3VALUES_START = 52;
  VMCALL_LOG_CR3VALUES_STOP = 53;

  VMCALL_REGISTERPLUGIN = 54;
  VMCALL_RAISEPMI = 55;
  VMCALL_ULTIMAP2_HIDERANGEUSAGE = 56;

  VMCALL_ADD_MEMORY = 57;
  VMCALL_DISABLE_EPT = 58;

  VMCALL_GET_STATISTICS = 59;
  VMCALL_WATCH_EXECUTES = 60;

  VMCALL_SETTSCADJUST = 61;
  VMCALL_SETSPEEDHACK = 62;


  VMCALL_DISABLETSCHOOK=66;
  VMCALL_ENABLETSCHOOK=67;

  VMCALL_WATCH_GETSTATUS=68;

  VMCALL_CLOAK_TRACEONBP=69;
  VMCALL_CLOAK_TRACEONBP_REMOVE=70;
  VMCALL_CLOAK_TRACEONBP_READLOG=71;
  VMCALL_CLOAK_TRACEONBP_GETSTATUS=72;
  VMCALL_CLOAK_TRACEONBP_STOPTRACE=73;

  VMCALL_GETBROKENTHREADLISTSIZE=74;
  VMCALL_GETBROKENTHREADENTRYSHORT=75;
  VMCALL_GETBROKENTHREADENTRYFULL=76;
  VMCALL_SETBROKENTHREADENTRYFULL=77;
  VMCALL_RESUMEBROKENTHREAD=78;

  VMCALL_HIDEDEENGVMPHYSICALADDRESSES=79;
  VMCALL_HIDEDEENGVMPHYSICALADDRESSESALL=80;

  VMCALL_DEBUG_SETSPINLOCKTIMEOUT=254;




  EPTO_MULTIPLERIP  =1 shl 0;
  EPTO_LOG_ALL      =1 shl 1;
  EPTO_SAVE_FXSAVE  =1 shl 2;
  EPTO_SAVE_STACK   =1 shl 3;
  EPTO_PMI_WHENFULL =1 shl 4;
  EPTO_GROW_WHENFULL=1 shl 5;
  EPTO_INTERRUPT    =1 shl 6;
  EPTO_DEENGVMBP       =1 shl 7;




  EXCEPTION_DEENGVM_BREAKPOINT = $CEDB0001;

type
  _CLIENT_ID = record
    UniqueProcess: HANDLE;
    UniqueThread: HANDLE;
  end;
  CLIENT_ID = _CLIENT_ID;
  PCLIENT_ID = ^CLIENT_ID;
  TClientID = CLIENT_ID;
  PClientID = ^TClientID;


  TOriginalState=packed record
    oldflags: dword;
    oldcs, oldss, oldds, oldes, oldfs, oldgs: word;
  end;
  POriginalState=^TOriginalState;

  TULTIMAPDEBUGINFO=packed record
    Active: QWORD;
    CR3: QWORD;
    DEBUGCTL:QWORD;
    DS_AREA:QWORD;
    OriginalDebugCTL :QWORD;
    OriginalDS_AREA :QWORD;
    CR3_switchcount:QWORD;
    CR3_switchcount2:QWORD;
    LastOldCR3:QWORD;
    LastNewCR3:QWORD;
    cpunr: QWORD;
  end;
  PULTIMAPDEBUGINFO=^TULTIMAPDEBUGINFO;

  TDEENGVMBPShortState=record
    watchid: integer;
    status: integer;
    cs: DWORD;
    rip: QWORD;
    cr3: QWORD;
    fsbase: QWORD;
    gsbase: qword;
    gsbase_kernel: qword;
    heartbeat: qword;
  end;


  TPageEventBasic=record
    VirtualAddress: QWORD;
    PhysicalAddress: QWORD;
    CR3: QWORD;
    FSBASE: QWORD;
    GSBASE: QWORD;
    GSBASE_KERNEL: QWORD;
    FLAGS: QWORD;
    RAX: QWORD;
    RBX: QWORD;
    RCX: QWORD;
    RDX: QWORD;
    RSI: QWORD;
    RDI: QWORD;
    R8: QWORD;
    R9: QWORD;
    R10: QWORD;
    R11: QWORD;
    R12: QWORD;
    R13: QWORD;
    R14: QWORD;
    R15: QWORD;
    RBP: QWORD;
    RSP: QWORD;
    RIP: QWORD;
    DR0: QWORD;
    DR1: QWORD;
    DR2: QWORD;
    DR3: QWORD;
    DR6: QWORD;
    DR7: QWORD;
    CS: WORD;
    DS: WORD;
    ES: WORD;
    SS: WORD;
    FS: WORD;
    GS: WORD;
    Count: DWORD;
  end;

  TPageEventBasicArray=array [0..0] of TPageEventBasic;
  PPageEventBasic=^TPageEventBasic;

  TFXSAVE64=packed record
    FCW: WORD;
    FSW: WORD;
    FTW: BYTE;
    Reserved: BYTE;
    FOP: WORD;
    FPU_IP: UINT64;
    FPU_DP: UINT64;
    MXCSR: DWORD;
    MXCSR_MASK: DWORD;
    FP_MM0: QWORD;
    FP_MM0_H: QWORD;
    FP_MM1: QWORD;
    FP_MM1_H: QWORD;
    FP_MM2: QWORD;
    FP_MM2_H: QWORD;
    FP_MM3: QWORD;
    FP_MM3_H: QWORD;
    FP_MM4: QWORD;
    FP_MM4_H: QWORD;
    FP_MM5: QWORD;
    FP_MM5_H: QWORD;
    FP_MM6: QWORD;
    FP_MM6_H: QWORD;
    FP_MM7: QWORD;
    FP_MM7_H: QWORD;
    XMM0: QWORD;
    XMM0_H: QWORD;
    XMM1: QWORD;
    XMM1_H: QWORD;
    XMM2: QWORD;
    XMM2_H: QWORD;
    XMM3: QWORD;
    XMM3_H: QWORD;
    XMM4: QWORD;
    XMM4_H: QWORD;
    XMM5: QWORD;
    XMM5_H: QWORD;
    XMM6: QWORD;
    XMM6_H: QWORD;
    XMM7: QWORD;
    XMM7_H: QWORD;
    XMM8: QWORD;
    XMM8_H: QWORD;
    XMM9: QWORD;
    XMM9_H: QWORD;
    XMM10: QWORD;
    XMM10_H: QWORD;
    XMM11: QWORD;
    XMM11_H: QWORD;
    XMM12: QWORD;
    XMM12_H: QWORD;
    XMM13: QWORD;
    XMM13_H: QWORD;
    XMM14: QWORD;
    XMM14_H: QWORD;
    XMM15: QWORD;
    XMM15_H: QWORD;
    res1: QWORD;
    res1_H: QWORD;
    res2: QWORD;
    res2_H: QWORD;
    res3: QWORD;
    res3_H: QWORD;
    res4: QWORD;
    res4_H: QWORD;
    res5: QWORD;
    res5_H: QWORD;
    res6: QWORD;
    res6_H: QWORD;
  end;

  PFXSAVE64=^TFXSAVE64;

  TPageEventExtended=record
    basic: TPageEventBasic;
    fpudata: TFXSAVE64;
  end;
  TPageEventExtendedArray=array [0..0] of TPageEventExtended;
  PPageEventExtended=^TPageEventExtended;

  TPageEventBasicWithStack=record
    basic: TPageEventBasic;
    stack: array [0..4095] of byte;
  end;
  TPageEventBasicWithStackArray=array [0..0] of TPageEventBasicWithStack;
  PPageEventBasicWithStack=^TPageEventBasicWithStack;

  TPageEventExtendedWithStack=record
    basic: TPageEventBasic;
    fpudata: TFXSAVE64;
    stack: array [0..4095] of byte;
  end;
  TPageEventExtendedWithStackArray=array [0..0] of TPageEventExtendedWithStack;
  PPageEventExtendedWithStack=^TPageEventExtendedWithStack;

  PPageEventBasicArray=^TPageEventBasicArray;
  PPageEventExtendedArray=^TPageEventExtendedArray;
  PPageEventBasicWithStackArray=^TPageEventBasicWithStackArray;
  PPageEventExtendedWithStackArray=^TPageEventExtendedWithStackArray;

  TPageEventListDescriptor=packed record
    ID: DWORD;
    maxSize: DWORD ;
    numberOfEntries: DWORD ;
    missedEntries: DWORD;
    entryType: DWORD ;
    reserved: DWORD;







  end;
  PPageEventListDescriptor=^TPageEventListDescriptor;


  TTracerListDescriptor=packed record
    datatype: DWORD ;
    count: DWORD;






  end;

  PTracerListDescriptor=^TTracerListDescriptor;




  TChangeRegOnBPInfo=packed record
    Flags: bitpacked record
      changeRAX: 0..1;
      changeRBX: 0..1;
      changeRCX: 0..1;
      changeRDX: 0..1;
      changeRSI: 0..1;
      changeRDI: 0..1;
      changeRBP: 0..1;
      changeRSP: 0..1;
      changeRIP: 0..1;
      changeR8:  0..1;
      changeR9:  0..1;
      changeR10: 0..1;
      changeR11: 0..1;
      changeR12: 0..1;
      changeR13: 0..1;
      changeR14: 0..1;
      changeR15: 0..1;
      changeCF: 0..1;
      changePF: 0..1;
      changeAF: 0..1;
      changeZF: 0..1;
      changeSF: 0..1;
      changeOF: 0..1;
      newCF: 0..1;
      newPF: 0..1;
      newAF: 0..1;
      newZF: 0..1;
      newSF: 0..1;
      newOF: 0..1;
      reserved: 0..7;
    end;
    changeXMM: QWORD;
    changeFP: QWORD;

    newRAX: QWORD;
    newRBX: QWORD;
    newRCX: QWORD;
    newRDX: QWORD;
    newRSI: QWORD;
    newRDI: QWORD;
    newRBP: QWORD;
    newRSP: QWORD;
    newRIP: QWORD;
    newR8:  QWORD;
    newR9:  QWORD;
    newR10: QWORD;
    newR11: QWORD;
    newR12: QWORD;
    newR13: QWORD;
    newR14: QWORD;
    newR15: QWORD;

    newFP0: QWORD;
    newFP0_H: QWORD;
    newFP1: QWORD;
    newFP1_H: QWORD;
    newFP2: QWORD;
    newFP2_H: QWORD;
    newFP3: QWORD;
    newFP3_H: QWORD;
    newFP4: QWORD;
    newFP4_H: QWORD;
    newFP5: QWORD;
    newFP5_H: QWORD;
    newFP6: QWORD;
    newFP6_H: QWORD;
    newFP7: QWORD;
    newFP7_H: QWORD;
    XMM0: QWORD;
    XMM0_H: QWORD;
    XMM1: QWORD;
    XMM1_H: QWORD;
    XMM2: QWORD;
    XMM2_H: QWORD;
    XMM3: QWORD;
    XMM3_H: QWORD;
    XMM4: QWORD;
    XMM4_H: QWORD;
    XMM5: QWORD;
    XMM5_H: QWORD;
    XMM6: QWORD;
    XMM6_H: QWORD;
    XMM7: QWORD;
    XMM7_H: QWORD;
    XMM8: QWORD;
    XMM8_H: QWORD;
    XMM9: QWORD;
    XMM9_H: QWORD;
    XMM10: QWORD;
    XMM10_H: QWORD;
    XMM11: QWORD;
    XMM11_H: QWORD;
    XMM12: QWORD;
    XMM12_H: QWORD;
    XMM13: QWORD;
    XMM13_H: QWORD;
    XMM14: QWORD;
    XMM14_H: QWORD;
    XMM15: QWORD;
    XMM15_H: QWORD;

  end;

  TDEENGVMStatistics=packed record
    eventCountersCurrentCPU: array [0..55] of integer;
    eventCountersAllCPUS: array [0..55] of integer;
  end;

  TDEENGVMBreakpoint=record
    VirtualAddress: qword;
    PhysicalAddress: qword;
    breakoption: integer;
    originalbyte: byte;
  end;
  PDEENGVMBreakpoint=^TDEENGVMBreakpoint;

  TEPTWatchLogData=record
    physicalAddress: QWORD;
    initialID: QWORD;
    actualID: QWORD;
    rip: QWORD;
    data: QWORD;
    cacheIssue: QWORD;
    skipped: QWORD;
  end;


function deengvm_version: dword; stdcall;
function deengvm_changepassword(password1:Qword; password2: dword; password3: Qword): DWORD; stdcall;
function deengvm_changeselectors(cs,ss,ds,es,fs,gs: dword): DWORD; stdcall;
function deengvm_restore_interrupts: DWORD; stdcall;
function deengvm_block_interrupts: DWORD; stdcall;
function deengvm_redirect_interrupt1(redirecttype: integer; newintvector: dword; int1cs: dword; int1eip: dword): dword; stdcall;
function deengvm_read_physical_memory(PhysicalAddress: UINT64; destination: pointer; size: integer): dword; stdcall;
function deengvm_write_physical_memory(PhysicalAddress: UINT64; source: pointer; size: integer): dword; stdcall;
function deengvm_raise_privilege: DWORD; stdcall;

function deengvm_readMSR(msr: dword): QWORD;
procedure deengvm_writeMSR(msr: dword; value: qword);

function deengvm_getRealCR0: QWORD;
function deengvm_getRealCR3: QWORD;
function deengvm_getRealCR4: QWORD;

function deengvm_ultimap_pause: DWORD;
function deengvm_ultimap_resume: DWORD;
function deengvm_ultimap_debuginfo(debuginfo: PULTIMAPDEBUGINFO): DWORD;

procedure deengvm_switchToKernelMode(cs: word; rip: pointer; parameters: pointer);

function deengvm_getMemory(var pages: QWORD): QWORD;
function deengvm_jtagbp: boolean;
function deengvm_getNMIcount: QWORD;
procedure deengvm_psod;

procedure deengvm_enterkernelmode(originalstate: POriginalState);
procedure deengvm_returntousermode(originalstate: POriginalState);
function deengvm_kernelalloc(size: dword): pointer;
function deengvm_copyMemory(destination, target: pointer; size: integer): boolean;

procedure deengvm_hidephysicalmemory;
procedure deengvm_hidephysicalmemoryall;


function deengvm_executeDriverEntry(driverentry: pointer; DriverObject: pointer; RegistryPath: pointer): integer;


function deengvm_executeDispatchIoctl(DispatchIoctl: pointer; DriverObject: pointer; dwIoControlCode: DWORD; lpInBuffer: pointer; nInBufferSize:integer; lpOutBuffer: pointer; nOutBufferSize: integer; lpBytesReturned: pdword): BOOL;
function deengvm_testSwitchToKernelmode: integer;

function deengvm_getProcAddress(functionname: string): pointer;

procedure deengvm_testPSOD;

function deengvm_ensure_pages_free(pagecount: integer): boolean;

function deengvm_watch_writes(PhysicalAddress: QWORD; size: integer; Options: DWORD; MaxEntryCount: Integer; UserModeLoop: qword=0; KernelModeLoop: qword=0): integer;
function deengvm_watch_reads(PhysicalAddress: QWORD; size: integer; Options: DWORD; MaxEntryCount: Integer; UserModeLoop: qword=0; KernelModeLoop: qword=0): integer;
function deengvm_watch_executes(PhysicalAddress: QWORD; size: integer; Options: DWORD; MaxEntryCount: Integer; UserModeLoop: qword=0; KernelModeLoop: qword=0): integer;
function deengvm_watch_retrievelog(ID: integer; results: PPageEventListDescriptor; var resultsize: integer): integer;
function deengvm_watch_delete(ID: integer): boolean;
function deengvm_watch_getstatus(out last: TEPTWatchLogData; out best: TEPTWatchLogData): boolean;

function deengvm_bp_getBrokenThreadListSize:integer;
function deengvm_bp_getBrokenThreadEventShort(id: integer; var shortstate: TDEENGVMBPShortState):integer;
function deengvm_bp_getBrokenThreadEventFull(id: integer; out watchid: integer; out status: integer; out state: TPageEventExtended):integer;
function deengvm_bp_setBrokenThreadEventFull(id: integer; state: TPageEventExtended):integer;

function deengvm_bp_resumeBrokenThread(id: integer; continueMethod: integer): integer;

function deengvm_cloak_activate(PhysicalBase: QWORD; virtualAddress: Qword=0; mode: integer=1): integer;
function deengvm_cloak_deactivate(PhysicalBase: QWORD): boolean;
function deengvm_cloak_readoriginal(PhysicalBase: QWORD; destination: pointer): integer;
function deengvm_cloak_writeoriginal(PhysicalBase: QWORD; source: pointer): integer;

function deengvm_cloak_changeregonbp(PhysicalAddress: QWORD; var changeregonbpinfo: TChangeRegOnBPInfo; VirtualAddress: qword=0): integer;
function deengvm_cloak_removechangeregonbp(PhysicalAddress: QWORD): integer;

function deengvm_cloak_traceonbp(PhysicalAddress: QWORD; count: integer; options: dword; VirtualAddress: qword=0): integer;
function deengvm_cloak_traceonbp_getstatus(out count: dword; out  max: dword): integer;
function deengvm_cloak_traceonbp_stoptrace: integer;
function deengvm_cloak_traceonbp_remove(PhysicalAddress: QWORD=0; force: boolean=false): integer;
function deengvm_cloak_traceonbp_readlog(results: PTracerListDescriptor; var resultsize: integer): integer;


procedure deengvm_ept_reset;

function deengvm_get_statistics(out statistics: TDEENGVMStatistics):qword;

procedure deengvm_setTSCAdjust(enabled: boolean; timeout: integer);
procedure deengvm_speedhack_setSpeed(speed: double);
procedure deengvm_enableTSCHook;
function deengvm_disableTSCHook: boolean;


function deengvm_log_cr3values_start: boolean;
function deengvm_log_cr3values_stop(log: pointer): boolean;

function deengvm_findCR3(hProcess: THandle): QWORD;

function deengvm_registerPlugin(pluginaddress: pointer; pluginsize: integer; plugintype: integer): integer;
procedure deengvm_raisePMI;
procedure deengvm_ultimap2_hideRangeUsage;

procedure configure_vmx(userpassword1: qword; userpassword2: dword; userpassword3: qword);
procedure configure_vmx_kernel;

function ReadProcessMemoryWithCloakSupport(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL; stdcall;
function WriteProcessMemoryWithCloakSupport(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL; stdcall;
function hasCloakedRegionInRange(virtualAddress: qword; size: integer; out VA:qword; out PA: qword): boolean;

procedure deengvm_getBreakpointList(l: TStrings);
function deengvm_isBreakpoint(virtualAddress: ptruint; out physicalAddress: qword; out breakoption: integer; var originalbyte: byte): boolean;


procedure deengvm_debug_setSpinlockTimeout(timeout: qword);

function getClientIDFromDEENGVMBPState(const state: TPageEventExtended; out clientid: TClientID): boolean;
function getClientIDFromDEENGVMBPShortState(state: TDEENGVMBPShortState; out clientid: TClientID): boolean;




var
  vmx_password1: qword;
  vmx_password2: dword;
  vmx_password3: qword;

  vmx_enabled: boolean;

  vmx_loaded: boolean;



implementation

uses DBK32functions, cefuncproc, PEInfoFunctions, NewKernelHandler, syncobjs,
  ProcessHandlerUnit, Globals, AvgLvlTree, maps, debuggertypedefinitions,
  DebugHelper, frmBreakpointlistunit, math{$ifdef darwin},mactypes{$endif},
  multicpuexecution, CEDebugger;

resourcestring
rsInvalidInstruction = 'Invalid instruction';
rsBigError = 'Error';
rsSmallError = 'error';

var vmcall :function(vmcallinfo:pointer): PtrUInt; stdcall;
var vmcall2 :function(vmcallinfo:pointer; secondaryOut: pptruint): PtrUInt; stdcall;


  cloakedregionsCS: TCriticalSection=nil;

  cloakedregions: array of record
        VirtualAddress: qword;
        PhysicalAddress: qword;
      end;

  cloakedregioncache: tmap;

  hassetbp: boolean;
  breakpoints: array of TDEENGVMBreakpoint;
  breakpointsCS: TCriticalSection=nil;

type
  TCloakedMemInfo=record
    memory: array [0..4095] of byte;
    time: qword;
  end;
  PCloakedMemInfo=^TCloakedMemInfo;

procedure flushCloakedMemoryCache(address: ptruint=0);
var
  mi: TMapIterator;
  cmi: PCloakedMemInfo;
  id: qword;
begin
  address:=address and MAXPHYADDRMASKPB;

  if cloakedregioncache<>nil then
  begin
    if address=0 then
    begin
      mi:=TMapIterator.Create(cloakedregioncache);
      mi.First;
      while not mi.EOM do
      begin
        mi.GetData(cmi);
        freemem(cmi);
        mi.Next;
      end;

      mi.free;
      cloakedregioncache.Clear;
    end
    else
    begin
      if cloakedregioncache.GetData(address,cmi) then
      begin
        freemem(cmi);
        cloakedregioncache.Delete(address);
      end;
    end;
  end;
end;

function getCloakedMemory(PhysicalAddress: qword; VirtualAddress: ptruint; destination: pointer; size: integer): integer;

var
  d: PCloakedMemInfo;
  offset: integer;
begin

  if cloakedregioncache=nil then
  begin
    cloakedregionsCS.enter;
    if cloakedregioncache=nil then
      cloakedregioncache:=TMap.Create(itu8,sizeof(PCloakedMemInfo));

    cloakedregionsCS.Leave;
  end;

  offset:=VirtualAddress and $fff;
  size:=min(size,4096-offset);

  if cloakedregioncache.GetData(PhysicalAddress, d)=false then
  begin

    cloakedregionsCS.enter;
    if cloakedregioncache.GetData(PhysicalAddress, d)=false then
    begin
      getmem(d,sizeof(TCloakedMemInfo));
      cloakedregioncache.Add(PhysicalAddress, d);
      d^.time:=0;
    end;
    cloakedregionsCS.Leave;
  end;

  if GetTickCount64>d^.time+2000 then
  begin

    deengvm_cloak_readoriginal(PhysicalAddress,@d^.memory[0]);
    d^.time:=GetTickCount64;
  end;

  copymemory(destination, @d^.memory[offset],size);
  exit(size);
end;

function hasCloakedRegionInRange(virtualAddress: qword; size: integer; out VA:qword; out PA: qword): boolean;
var i: integer;
begin
  result:=false;
  if cloakedregionsCS=nil then exit;

  cloakedregionsCS.enter;
  try
    for i:=0 to length(cloakedregions)-1 do
    begin
      if (cloakedregions[i].VirtualAddress<(virtualAddress+size)) and
         (virtualAddress<(cloakedregions[i].VirtualAddress+4096)) then
      begin

        result:=true;
        VA:=cloakedregions[i].VirtualAddress;
        PA:=cloakedregions[i].PhysicalAddress;
        exit;
      end;
    end;
  finally
    cloakedregionsCS.leave;
  end;
end;

function ReadProcessMemoryWithCloakSupport(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesRead: PTRUINT): BOOL; stdcall;
var
  VA,PA: qword;
  x: ptruint;
  i: integer;
  cr3: qword;
begin
  if hasCloakedRegionInRange(qword(lpBaseAddress),nsize, VA, PA) then
  begin
    result:=true;
    if VA>qword(lpBaseAddress) then
    begin

      i:=VA-qword(lpBaseAddress);
      i:=min(nsize,i);
      x:=0;
      result:=ReadProcessMemory(processhandle,lpBaseAddress, lpBuffer, i, x);

      lpNumberOfBytesRead:=x;

      if (x<>i) or (result=false) then
        exit(result);

      lpBaseAddress:=pointer(ptruint(lpBaseAddress)+i);
      nSize:=nsize-i;
      lpBuffer:=pointer(ptruint(lpBuffer)+i);
    end;

    if nsize>0 then
    begin

      x:=getCloakedMemory(PA, ptruint(lpBaseAddress), lpBuffer, min(4096,nsize));
      inc(lpNumberOfBytesRead, x);

      lpBaseAddress:=pointer(ptruint(lpBaseAddress)+x);
      nSize:=nsize-x;
      lpBuffer:=pointer(ptruint(lpBuffer)+x);

      if (nsize>0) then
      begin

        x:=0;
        result:=ReadProcessMemoryWithCloakSupport(processhandle,lpBaseAddress, lpBuffer, nsize, x);
        inc(lpNumberOfBytesRead,x);
      end;
    end;
  end
  else
    result:=ReadProcessMemory(processhandle, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesRead);

end;

function WriteProcessMemoryWithCloakSupport(hProcess: THandle; lpBaseAddress, lpBuffer: Pointer; nSize: DWORD; var lpNumberOfBytesWritten: PTRUINT): BOOL; stdcall;
var
  VA,PA: qword;
  x: ptruint;
  buf: pointer;
  i: integer;
begin
  if hasCloakedRegionInRange(qword(lpBaseAddress),nsize, VA, PA) then
  begin
    result:=true;
    lpNumberOfBytesWritten:=0;
    if nsize=0 then exit(true);

    if VA>qword(lpBaseAddress) then
    begin

      i:=VA-qword(lpBaseAddress);
      i:=min(nsize,i);
      x:=0;
      result:=WriteProcessMemory(processhandle,lpBaseAddress, lpBuffer, i, x);
      lpNumberOfBytesWritten:=x;

      if (x<>i) or (result=false) then
        exit(result);

      lpBaseAddress:=pointer(ptruint(lpBaseAddress)+i);
      nSize:=nsize-i;
      lpBuffer:=pointer(ptruint(lpBuffer)+i);
    end;

    if nsize>0 then
    begin

      getmem(buf,4096);
      deengvm_cloak_readoriginal(PA, buf);
      i:=min(4096,nsize);
      copymemory(pointer(ptruint(buf)+(ptruint(lpBaseAddress)-VA)), lpBuffer, i);
      deengvm_cloak_writeoriginal(PA, buf);

      inc(lpNumberOfBytesWritten, i);
      lpBaseAddress:=pointer(ptruint(lpBaseAddress)+i);
      nSize:=nsize-i;
      lpBuffer:=pointer(ptruint(lpBuffer)+i);

      if (nsize>0) then
      begin
        x:=0;
        result:=WriteProcessMemoryWithCloakSupport(processhandle,lpBaseAddress, lpBuffer, nsize, x);
        inc(lpNumberOfBytesWritten,x);
      end;
    end;
  end
  else
    result:=WriteProcessMemory(processhandle, lpBaseAddress, lpBuffer, nSize, lpNumberOfBytesWritten);
end;


function vmcall2UnSupported(vmcallinfo:pointer; secondaryOut: pptruint): PtrUInt; stdcall;
begin
  result:=0;
end;


function vmcallUnSupported(vmcallinfo:pointer): PtrUInt; stdcall;
begin
  result:=0;
end;


procedure invalidinstruction;
begin

  raise exception.create(rsInvalidInstruction);
end;

{$IFDEF windows}
function vmcallexceptiontest(ExceptionInfo: PEXCEPTION_POINTERS): LONG; stdcall;
begin
  result:=EXCEPTION_CONTINUE_SEARCH;

  if ExceptionInfo.ExceptionRecord.ExceptionCode=EXCEPTION_ILLEGAL_INSTRUCTION then
  begin
    ExceptionInfo.ContextRecord.{$ifdef cpu64}rip{$else}eip{$endif}:=ptruint(@invalidinstruction);

    {$ifdef cpu64}
    ExceptionInfo.ContextRecord.rsp:=(ExceptionInfo.ContextRecord.rsp-$20) and qword($fffffffffffffff0)-8;
    {$endif}
    result:=EXCEPTION_CONTINUE_EXECUTION;
  end;

end;
{$ENDIF}

function vmcallSupported_amd(vmcallinfo:pointer): PtrUInt; stdcall;
var
{$ifdef cpu64}
  originalrdx: ptruint;
  originalrcx: ptruint;
{$endif}
  r: ptruint;
begin
  {$ifdef darwinarm64}
  exit(0);
  {$else}

  asm
{$ifdef cpu64}
    mov originalrdx,rdx
    mov originalrcx,rcx
    mov rax,vmcallinfo
    mov rdx,[RIP+vmx_password1]
    mov rcx,[RIP+vmx_password3]
    vmmcall

    mov rdx,originalrdx
    mov r,rax
{$else}
    mov eax,vmcallinfo
    mov edx,[vmx_password1]
    mov ecx,[vmx_password3]
    vmmcall
    mov r,eax
{$endif}
  end;

  result:=r;
  {$endif}
end;

function vmcallSupported2_amd(vmcallinfo:pointer; output2: pptruint): PtrUInt; stdcall;
var
{$ifdef cpu64}
  originalrdx: ptruint;
  originalrcx: ptruint;
{$endif}
  r,r2: ptruint;
begin
  {$ifdef darwinarm64}
  exit(0);
  {$else}
  asm
{$ifdef cpu64}
    mov originalrdx,rdx
    mov originalrcx,rcx
    mov rax,vmcallinfo
    mov rdx,[RIP+vmx_password1]
    mov rcx,[RIP+vmx_password3]
    vmmcall

    mov r2,rdx

    mov rdx,originalrdx
    mov rcx,originalrcx
    mov r,rax
{$else}
    mov eax,vmcallinfo
    mov edx,[vmx_password1]
    mov ecx,[vmx_password3]
    vmmcall
    mov r,eax
    mov r2,edx
{$endif}
  end;

  result:=r;
  if output2<>nil then
    output2^:=r2;
{$endif}
end;


function vmcallSupported2_intel(vmcallinfo:pointer; output2: pptruint): PtrUInt; stdcall;
var
{$ifdef cpu64}
  originalrdx: ptruint;
  originalrcx: ptruint;
{$endif}
  r: ptruint;
  r2: ptruint;
begin
  {$ifdef darwinarm64}
  exit(0);
  {$else}
  asm
{$ifdef cpu64}
    mov originalrdx,rdx
    mov originalrcx,rcx
    mov rax,vmcallinfo
    mov rdx,[RIP+vmx_password1]
    mov rcx,[RIP+vmx_password3]
    vmcall

    mov r2,rdx

    mov rdx,originalrdx
    mov rcx,originalrcx
    mov r,rax
{$else}
    mov eax,vmcallinfo
    mov edx,[vmx_password1]
    mov ecx,[vmx_password3]
    vmcall
    mov r,eax
    mov r2,edx
{$endif}
  end;

  result:=r;
  if output2<>nil then
    output2^:=r2;
{$endif}
end;

function vmcallSupported_intel(vmcallinfo:pointer): PtrUInt; stdcall;
var
{$ifdef cpu64}
  originalrdx: ptruint;
  originalrcx: ptruint;
{$endif}
  r: ptruint;
begin
  {$ifdef darwinarm64}
  exit(0);
  {$else}
  asm
{$ifdef cpu64}
    mov originalrdx,rdx
    mov originalrcx,rcx
    mov rax,vmcallinfo
    mov rdx,[RIP+vmx_password1]
    mov rcx,[RIP+vmx_password3]


    vmcall

    mov rdx,originalrdx
    mov rcx,originalrcx
    mov r,rax
{$else}
    mov eax,vmcallinfo
    mov edx,[vmx_password1]
    mov ecx,[vmx_password3]
    vmcall
    mov r,eax
{$endif}
  end;

  result:=r;
  {$endif}
end;



function deengvm_version: dword; stdcall;
var vmcallinfo: record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin

  if (vmx_password1=0) and (vmx_password2=0) and (vmx_password3=0) then
  begin

    vmx_password1:=$0000000076543210;
    vmx_password2:=$fedcba98;
    vmx_password3:=$0000000090909090;
  end;


  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GETVERSION;
  try
    result:=vmcall(@vmcallinfo);

    if (result shr 24)<>$ce then
    begin

      result:=0;
    end
    else
      vmx_loaded:=true;

  except
    result:=0;
  end;
end;

function deengvm_changepassword(password1:Qword; password2: dword; password3: Qword): DWORD; stdcall;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  password1: qword;
  password2: dword;
  password3: qword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CHANGEPASSWORD;
  vmcallinfo.password1:=password1;
  vmcallinfo.password2:=password2;
  vmcallinfo.password3:=password3;
  try
    result:=vmcall(@vmcallinfo);
    if result=0 then
    begin
      vmx_password1:=password1;
      vmx_password2:=password2;
      vmx_password3:=password3;
    end;
  except
    result:=$ffffffff;
  end;
end;

function deengvm_changeselectors(cs,ss,ds,es,fs,gs: dword): DWORD; stdcall;
var vmcallinfo: record
  structsize: dword;
  level2pass: dword;
  command: dword;
  cs,ss,ds,es,fs,gs: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CHANGESELECTORS;
  vmcallinfo.cs:=cs;
  vmcallinfo.ss:=ss;
  vmcallinfo.ds:=ds;
  vmcallinfo.es:=es;
  vmcallinfo.fs:=fs;
  vmcallinfo.gs:=gs;

  result:=vmcall(@vmcallinfo);
end;

function deengvm_redirect_interrupt1(redirecttype: integer; newintvector: dword; int1cs: dword; int1eip: dword): dword; stdcall;
var vmcallinfo: record
  structsize: dword;
  level2pass: dword;
  command: dword;
  redirecttype: dword;
  intvector: dword;
  eip: uint64;
  cs: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_REDIRECTINT1;
  vmcallinfo.redirecttype:=redirecttype;
  vmcallinfo.intvector:=newintvector;
  vmcallinfo.eip:=int1eip;
  vmcallinfo.cs:=int1cs;

  try
    result:=vmcall(@vmcallinfo);
  except
    result:=$ffffffff;
  end;
end;

function deengvm_block_interrupts: DWORD; stdcall;
var vmcallinfo: record
  structsize: dword;
  level2pass: dword;
  command: dword;
  end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_BLOCK_INTERRUPTS;

  result:=vmcall(@vmcallinfo);
end;

function deengvm_restore_interrupts: DWORD; stdcall;
var vmcallinfo: record
  structsize: dword;
  level2pass: dword;
  command: dword;
  end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_RESTORE_INTERRUPTS;
  result:=vmcall(@vmcallinfo);
end;


function deengvm_write_physical_memory(PhysicalAddress: UINT64; source: pointer; size: integer): dword; stdcall;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  destinationPA: UINT64;
  size: dword;
  sourceVA: UINT64;
  nopagefault: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_WRITEPHYSICALMEMORY;
  vmcallinfo.destinationPA:=PhysicalAddress;
  vmcallinfo.size:=size;
  vmcallinfo.sourceVA:=ptrUint(source);
  vmcallinfo.nopagefault:=0;

  try
    result:=size-vmcall(@vmcallinfo);
  except
    result:=0;
  end;
end;

function deengvm_read_physical_memory(PhysicalAddress: UINT64; destination: pointer; size: integer): dword; stdcall;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  sourcePA: UINT64;
  size: dword;
  destinationVA: UINT64;
  nopagefault: dword;
end;
begin
  ZeroMemory(@vmcallinfo,sizeof(vmcallinfo));
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_READPHYSICALMEMORY;
  vmcallinfo.sourcePA:=PhysicalAddress;
  vmcallinfo.size:=size;
  vmcallinfo.destinationVA:=ptrUint(destination);
  vmcallinfo.nopagefault:=0;

  try
    result:=size-vmcall(@vmcallinfo);
  except
    result:=0;

  end;
end;

function deengvm_raise_privilege: DWORD; stdcall;
{
NEEDS interrupts being disabled first (taskswitch would set it back to normal)
Returns 0 if success, 1 if interrupts are not disabled, -1 is no deengvm
}
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_RAISEPRIVILEGE;
  result:=vmcall(@vmcallinfo);
end;

function deengvm_ultimap_debuginfo(debuginfo: PULTIMAPDEBUGINFO): DWORD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  debuginfo: TULTIMAPDEBUGINFO;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_ULTIMAP_DEBUGINFO;
  result:=vmcall(@vmcallinfo);

  debuginfo^:=vmcallinfo.debuginfo;
end;

function deengvm_ultimap_resume: DWORD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_ULTIMAP_RESUME;
  result:=vmcall(@vmcallinfo);
end;

function deengvm_ultimap_pause: DWORD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_ULTIMAP_PAUSE;
  result:=vmcall(@vmcallinfo);
end;

procedure deengvm_testPSOD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_TESTPSOD;
  vmcall(@vmcallinfo);
end;

function deengvm_readMSR(msr: dword): QWORD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  msr: dword;
  msrreturn: qword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_READMSR;
  vmcallinfo.msr:=msr;
  result:=vmcall(@vmcallinfo);
end;

procedure deengvm_writeMSR(msr: dword; value: qword);
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  msr: dword;
  msrvalue: qword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_WRITEMSR;
  vmcallinfo.msr:=msr;
  vmcallinfo.msrvalue:=value;
  vmcall(@vmcallinfo);
end;

function deengvm_getMemory(var pages: QWORD): QWORD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GETMEM;
  result:=vmcall2(@vmcallinfo, @pages);
end;

function deengvm_jtagbp: boolean;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_JTAGBP;
  result:=vmcall(@vmcallinfo)<>0;;
end;

procedure deengvm_psod;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_TESTPSOD;
  vmcall(@vmcallinfo);
end;


function deengvm_getNMIcount: QWORD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GETNMICOUNT;
  result:=vmcall(@vmcallinfo);
end;

function deengvm_getRealCR0: QWORD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GETCR0;
  result:=vmcall(@vmcallinfo);
end;

function deengvm_getRealCR3: QWORD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GETCR3;
  result:=vmcall(@vmcallinfo);
end;

function deengvm_getRealCR4: QWORD;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GETCR4;
  result:=vmcall(@vmcallinfo);
end;

procedure deengvm_switchToKernelMode(cs: word; rip: pointer; parameters: pointer);
{
Will emulate a software interrupt that goes to the given cs:rip
Make sure cs:rip is paged in because paging is not possible until interrupts are enabled back again (so swapgs and sti as soon as possible)
}
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  cs: dword;
  rip: qword;
  parameters: qword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_SWITCH_TO_KERNELMODE;
  vmcallinfo.cs:=cs;
  vmcallinfo.rip:=ptruint(rip);
  vmcallinfo.parameters:=ptruint(parameters);
  vmcall(@vmcallinfo);
end;


function deengvm_ensure_pages_free(pagecount: integer): boolean;
var pagesfree: qword;
begin
  deengvm_getMemory(pagesfree);
  if pagesfree<qword(pagecount) then
  begin
    {$ifdef windows}
    allocateMemoryForDEENGVM(pagecount*2);

    deengvm_getMemory(pagesfree);
    if pagesfree<pagecount then
    {$endif}
      exit(false);
  end;

  result:=true;
end;

function deengvm_watch_writes(PhysicalAddress: QWORD; size: integer; Options: DWORD; MaxEntryCount: Integer; UserModeLoop: qword=0; KernelModeLoop: qword=0): integer;
var vmcallinfo: packed record
      structsize: dword;
      level2pass: dword;
      command: dword;
      PhysicalAddress: QWORD;
      OptionalField1: QWORD;
      OptionalField2: QWORD;
      Size: integer;
      Options: DWORD;
      MaxEntryCount: integer;
      ID: integer;
    end;
    r: integer;

    entrysize: integer;
begin
  result:=-1;
  outputdebugstring('deengvm_watch_writes');

  entrysize:=sizeof(TPageEventBasic);
  if (EPTO_SAVE_FXSAVE and options)<>0 then inc(entrysize,sizeof(TFXSAVE64));
  if (EPTO_SAVE_STACK and options)<>0 then inc(entrysize,4096);

  if not deengvm_ensure_pages_free(GetCPUCount*3+((MaxEntryCount*entrysize) shr 12)) then exit;

  options:=options and (not EPTO_PMI_WHENFULL);

  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_WATCH_WRITES;

  vmcallinfo.PhysicalAddress:=PhysicalAddress;
  vmcallinfo.OptionalField1:=UserModeLoop;
  vmcallinfo.OptionalField2:=KernelModeLoop;
  vmcallinfo.Size:=size;
  vmcallinfo.Options:=Options;
  vmcallinfo.MaxEntryCount:=MaxEntryCount;
  vmcallinfo.ID:=-1;

  OutputDebugString('MaxEntryCount at offset '+inttostr(QWORD(@vmcallinfo.MaxEntryCount)-QWORD(@vmcallinfo)));

  OutputDebugString('vmcallinfo.MaxEntryCount='+inttostr(vmcallinfo.MaxEntryCount));
  r:=vmcall(@vmcallinfo);
  OutputDebugString('r='+inttostr(r));

  if r=0 then
    result:=vmcallinfo.ID;

  OutputDebugString('returning '+inttostr(result));
end;

function deengvm_watch_reads(PhysicalAddress: QWORD; size: integer; Options: DWORD; MaxEntryCount: Integer; UserModeLoop: qword=0; KernelModeLoop: qword=0): integer;
var vmcallinfo: packed record
      structsize: dword;
      level2pass: dword;
      command: dword;
      PhysicalAddress: QWORD;
      OptionalField1: QWORD;
      OptionalField2: QWORD;
      Size: integer;
      Options: DWORD;
      MaxEntryCount: integer;
      ID: integer;
    end;
    r: integer;

    entrysize: integer;
begin
  result:=-1;
  outputdebugstring('deengvm_watch_reads');

  entrysize:=sizeof(TPageEventBasic);
  if (EPTO_SAVE_FXSAVE and options)<>0 then inc(entrysize,sizeof(TFXSAVE64));
  if (EPTO_SAVE_STACK and options)<>0 then inc(entrysize,4096);
  if not deengvm_ensure_pages_free(GetCPUCount*3+((MaxEntryCount*entrysize) shr 12)) then exit;

  options:=options and (not EPTO_PMI_WHENFULL);

  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_WATCH_READS;
  vmcallinfo.PhysicalAddress:=PhysicalAddress;
  vmcallinfo.OptionalField1:=UserModeLoop;
  vmcallinfo.OptionalField2:=KernelModeLoop;
  vmcallinfo.Size:=size;
  vmcallinfo.Options:=Options;
  vmcallinfo.MaxEntryCount:=MaxEntryCount;
  vmcallinfo.ID:=-1;

  OutputDebugString('MaxEntryCount at offset '+inttostr(QWORD(@vmcallinfo.MaxEntryCount)-QWORD(@vmcallinfo)));

  OutputDebugString('vmcallinfo.MaxEntryCount='+inttostr(vmcallinfo.MaxEntryCount));
  r:=vmcall(@vmcallinfo);
  OutputDebugString('r='+inttostr(r));

  if r=0 then
    result:=vmcallinfo.ID;

  OutputDebugString('returning '+inttostr(result));
end;

function deengvm_watch_executes(PhysicalAddress: QWORD; size: integer; Options: DWORD; MaxEntryCount: Integer; UserModeLoop: qword=0; KernelModeLoop: qword=0): integer;
var vmcallinfo: packed record
      structsize: dword;
      level2pass: dword;
      command: dword;
      PhysicalAddress: QWORD;
      OptionalField1:   QWORD;
      OptionalField2:   QWORD;
      Size: integer;
      Options: DWORD;
      MaxEntryCount: integer;
      ID: integer;
    end;
    r: integer;

    entrysize: integer;
begin
  result:=-1;
  outputdebugstring(format('deengvm_watch_executes(%x,%d,%x,%d)',[PhysicalAddress, Size, Options, MaxEntryCount]));

  entrysize:=sizeof(TPageEventBasic);
  if (EPTO_SAVE_FXSAVE and options)<>0 then inc(entrysize,sizeof(TFXSAVE64));
  if (EPTO_SAVE_STACK and options)<>0 then inc(entrysize,4096);
  if not deengvm_ensure_pages_free(GetCPUCount*3+((MaxEntryCount*entrysize) shr 12)) then exit;


  options:=options and (not EPTO_PMI_WHENFULL);

  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_WATCH_EXECUTES;
  vmcallinfo.PhysicalAddress:=PhysicalAddress;
  vmcallinfo.OptionalField1:=UserModeLoop;
  vmcallinfo.OptionalField2:=KernelModeLoop;
  vmcallinfo.Size:=size;
  vmcallinfo.Options:=Options;


  vmcallinfo.MaxEntryCount:=MaxEntryCount;
  vmcallinfo.ID:=-1;

  OutputDebugString('MaxEntryCount at offset '+inttostr(QWORD(@vmcallinfo.MaxEntryCount)-QWORD(@vmcallinfo)));

  OutputDebugString('vmcallinfo.MaxEntryCount='+inttostr(vmcallinfo.MaxEntryCount));
  r:=vmcall(@vmcallinfo);
  OutputDebugString('r='+inttostr(r));

  if r=0 then
    result:=vmcallinfo.ID;

  OutputDebugString('returning '+inttostr(result));
end;

function deengvm_watch_retrievelog(ID: integer; results: PPageEventListDescriptor; var resultsize: integer): integer;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  ID: DWORD;
  results: QWORD;
  resultssize: DWORD;
  copied: DWORD;
end;
begin

  result:=1;
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_WATCH_RETRIEVELOG;
  vmcallinfo.ID:=ID;
  vmcallinfo.results:=QWORD(results);
  vmcallinfo.resultssize:=resultsize;
  vmcallinfo.copied:=0;

  result:=vmcall(@vmcallinfo);
  resultsize:=vmcallinfo.resultssize;



  resultsize:=vmcallinfo.resultssize;
end;

function deengvm_watch_delete(ID: integer): boolean;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  ID: DWORD;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_WATCH_DELETE;
  vmcallinfo.ID:=ID;
  result:=vmcall(@vmcallinfo)=0;
end;

function deengvm_watch_getstatus(out last: TEPTWatchLogData; out best: TEPTWatchLogData): boolean;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  last: TEPTWatchLogData;
  best: TEPTWatchLogData;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_WATCH_GETSTATUS;
  result:=vmcall(@vmcallinfo)=0;

  if result then
  begin
    last:=vmcallinfo.last;
    best:=vmcallinfo.best;
  end;
end;

function deengvm_bp_getBrokenThreadListSize:integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
  end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GETBROKENTHREADLISTSIZE;
  result:=vmcall(@vmcallinfo);
end;


function deengvm_bp_getBrokenThreadEventShort(id: integer; var shortstate: TDEENGVMBPShortState):integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    id: integer;
    watchid: integer;
    status: integer;
    cs: DWORD;
    rip: QWORD;
    cr3: QWORD;
    FSBASE: QWORD;
    GSBASE: qword;
    GSBASE_KERNEL: qword;
    Heartbeat: qword;
  end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GETBROKENTHREADENTRYSHORT;
  vmcallinfo.id:=id;
  result:=vmcall(@vmcallinfo);

  if result=0 then
  begin
    shortstate.watchid:=vmcallinfo.watchid;
    shortstate.status:=vmcallinfo.status;
    shortstate.cs:=vmcallinfo.cs;
    shortstate.rip:=vmcallinfo.rip;
    shortstate.cr3:=vmcallinfo.cr3;
    shortstate.FSBASE:=vmcallinfo.FSBASE;
    shortstate.GSBASE:=vmcallinfo.GSBASE;
    shortstate.GSBASE_KERNEL:=vmcallinfo.GSBASE_KERNEL;
    shortstate.Heartbeat:=vmcallinfo.Heartbeat;
  end;
end;

function deengvm_bp_getBrokenThreadEventFull(id: integer; out watchid: integer; out status: integer; out state: TPageEventExtended): integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    id: integer;
    watchid: integer;
    status: integer;
    state: TPageEventExtended;
  end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GETBROKENTHREADENTRYFULL;
  vmcallinfo.id:=id;
  result:=vmcall(@vmcallinfo);

  if result=0 then
  begin
    watchid:=vmcallinfo.watchid;
    state:=vmcallinfo.state;
    status:=vmcallinfo.status;
  end;
end;

function deengvm_bp_setBrokenThreadEventFull(id: integer; state: TPageEventExtended):integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    id: integer;
    state: TPageEventExtended;
  end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_SETBROKENTHREADENTRYFULL;
  vmcallinfo.id:=id;
  vmcallinfo.state:=state;
  result:=vmcall(@vmcallinfo);
end;

function deengvm_bp_resumeBrokenThread(id: integer; continueMethod: integer): integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    id: integer;
    continueMethod: integer;
  end;
begin
  OutputDebugString(format('deengvm_bp_resumeBrokenThread(%d,%d)',[id, continueMethod]));
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_RESUMEBROKENTHREAD;
  vmcallinfo.id:=id;
  vmcallinfo.continueMethod:=continueMethod;
  result:=vmcall(@vmcallinfo);
end;



function deengvm_cloak_activate(PhysicalBase: QWORD; virtualAddress: QWORD=0; mode: integer=1): integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    PhysicalBase: QWORD;
    Mode: QWORD;
  end;
  i: integer;
begin
  if not deengvm_ensure_pages_free(GetCPUCount*3) then exit(-1);

  PhysicalBase:=PhysicalBase and MAXPHYADDRMASKPB;
  virtualAddress:=virtualAddress and qword($fffffffffffff000);

  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_ACTIVATE;
  vmcallinfo.PhysicalBase:=PhysicalBase;
  vmcallinfo.Mode:=mode;
  result:=vmcall(@vmcallinfo);

  outputdebugstring('deengvm_cloak_activate: result='+inttostr(result));

  if ((result=0) or (result=1)) and (virtualAddress<>0) then
  begin


    cloakedregionscs.enter;

    outputdebugstring('It has a virtual address assigned');

    try
      if (result=1) then
      begin

        for i:=0 to length(cloakedregions)-1 do
          if cloakedregions[i].PhysicalAddress=PhysicalBase then exit;
      end;
      i:=length(cloakedregions);
      setlength(cloakedregions,i+1);
      cloakedregions[i].PhysicalAddress:=PhysicalBase;
      cloakedregions[i].virtualAddress:=virtualAddress;

      outputdebugstring('added it to entry '+inttostr(i));
    finally
      cloakedregionscs.leave;
    end;

  end;
end;

function deengvm_cloak_deactivate(PhysicalBase: QWORD): boolean;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  PhysicalBase: QWORD;
end;
i,j,k: integer;
begin
  PhysicalBase:=PhysicalBase and MAXPHYADDRMASKPB;
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_DEACTIVATE;
  vmcallinfo.PhysicalBase:=PhysicalBase;
  result:=vmcall(@vmcallinfo)<>0;;

  if result and (cloakedregionscs<>nil) then
  begin
    OutputDebugString('deengvm_cloak_deactivate');
    cloakedregionscs.enter;
    try
      for i:=0 to length(cloakedregions)-1 do
      begin
        if cloakedregions[i].PhysicalAddress=PhysicalBase then
        begin
          OutputDebugString(format('Found entry for virtual address %.8x and physical address %.8x',[cloakedregions[i].VirtualAddress, cloakedregions[i].PhysicalAddress]));
          for j:=i to length(cloakedregions)-2 do
            cloakedregions[i]:=cloakedregions[i+1];

          setlength(cloakedregions, length(cloakedregions)-1);


          outputdebugstring('Checking if there is a changereg at this location');

          breakpointscs.enter;
          try
            j:=0;
            outputdebugstring(format('length(breakpoints)=%d',[length(breakpoints)]));
            while j<length(breakpoints) do
            begin
              OutputDebugString(format('Is %.8x inside %.8x to %.8x? (BO=%d)',[breakpoints[j].PhysicalAddress, PhysicalBase,PhysicalBase+4095, breakpoints[j].breakoption]));

              if (breakpoints[j].breakoption=integer(bo_ChangeRegister)) and inrangex(breakpoints[j].PhysicalAddress, PhysicalBase, physicalbase+4095) then
              begin
                OutputDebugString('Yes, deleting changeregonbp in this range');
                for k:=j to length(breakpoints)-2 do
                  breakpoints[k]:=breakpoints[k+1];

                setlength(breakpoints, length(breakpoints)-1);
              end
              else
              begin
                OutputDebugString('No');
                inc(j);
              end;
            end
          finally
            hassetbp:=length(breakpoints)<>0;
            breakpointscs.leave;
          end;

          exit;
        end;
      end;
    finally
      cloakedregionscs.leave;
    end;
  end;
end;

function deengvm_cloak_readoriginal(PhysicalBase: QWORD; destination: pointer): integer;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  PhysicalBase: QWORD;
  destination: qword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_READORIGINAL;
  vmcallinfo.PhysicalBase:=PhysicalBase;
  vmcallinfo.destination:=qword(destination);
  result:=vmcall(@vmcallinfo);
end;

function deengvm_cloak_writeoriginal(PhysicalBase: QWORD; source: pointer): integer;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  PhysicalBase: QWORD;
  source: qword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_WRITEORIGINAL;
  vmcallinfo.PhysicalBase:=PhysicalBase;
  vmcallinfo.source:=qword(source);
  result:=vmcall(@vmcallinfo);
end;


function deengvm_cloak_traceonbp_readlog(results: PTracerListDescriptor; var resultsize: integer): integer;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  results: QWORD;
  resultssize: DWORD;
  copied: DWORD;
end;
begin
  OutputDebugString('vmxfunctions.pas: deengvm_cloak_traceonbp_readlog (results='+inttohex(QWORD(results),8)+' resultsize='+inttostr(resultsize)+')');
  result:=1;
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_TRACEONBP_READLOG;
  vmcallinfo.results:=QWORD(results);
  vmcallinfo.resultssize:=resultsize;
  vmcallinfo.copied:=0;

  result:=vmcall(@vmcallinfo);
  resultsize:=vmcallinfo.resultssize;

  OutputDebugString('vmxfunctions.pas: deengvm_cloak_traceonbp_readlog returned '+inttostr(result)+' resultsize='+inttostr(resultsize)+' vmcallinfo.copied='+inttostr(vmcallinfo.copied));
end;

function deengvm_cloak_traceonbp_remove(PhysicalAddress: QWORD=0; force: boolean=false): integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    forced: DWORD;
  end;
  i,j: integer;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_TRACEONBP_REMOVE;
  vmcallinfo.forced:=ifthen(force,1,0);
  result:=vmcall(@vmcallinfo);

  if PhysicalAddress<>0 then
  begin
    breakpointsCS.Enter;
    for i:=0 to length(breakpoints)-1 do
      if breakpoints[i].PhysicalAddress=PhysicalAddress then
      begin
        for j:=i to length(breakpoints)-2 do
          breakpoints[j]:=breakpoints[j+1];

        setlength(breakpoints, length(breakpoints)-1);
        break;
      end;

    if (GetCurrentThreadId=MainThreadID) and (frmbreakPointList<>nil) and (frmbreakPointList.visible) then
      frmbreakPointList.updatebplist;

    hassetbp:=length(breakpoints)<>0;

    breakpointsCS.Leave;

    flushCloakedMemoryCache(PhysicalAddress);
  end;

end;

function deengvm_cloak_traceonbp_getstatus(out count: dword; out max: dword): integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    count: dword;
    max: dword;
  end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_TRACEONBP_GETSTATUS;

  result:=vmcall(@vmcallinfo);

  OutputDebugString(pchar(format('deengvm_cloak_traceonbp_getstatus:  result=%d count=%d max=%d',[result, vmcallinfo.count, vmcallinfo.max])));


  count:=vmcallinfo.count;
  max:=vmcallinfo.max;
end;

function deengvm_cloak_traceonbp_stoptrace: integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
  end;

begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_TRACEONBP_STOPTRACE;

  result:=vmcall(@vmcallinfo);

  flushCloakedMemoryCache;
end;


function deengvm_cloak_traceonbp(PhysicalAddress: QWORD; count: integer; options: dword; VirtualAddress: qword=0): integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    PhysicalAddress: QWORD;
    flags: DWORD;
    tracecount: DWORD;
  end;

  ob: byte;
  br: ptruint;
  i: integer;
  PhysicalBase: qword;
begin
  if virtualaddress<>0 then
    ReadProcessMemory(processhandle, pointer(virtualaddress), @ob,1,br);

  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_TRACEONBP;
  vmcallinfo.PhysicalAddress:=PhysicalAddress;
  vmcallinfo.flags:=options;
  vmcallinfo.tracecount:=count;
  result:=vmcall(@vmcallinfo);

  outputdebugstring('deengvm_cloak_traceonbp returned '+inttostr(result));


  if (result=0) then
  begin
    breakpointsCS.enter;
    setlength(breakpoints,length(breakpoints)+1);
    breakpoints[length(breakpoints)-1].PhysicalAddress:=PhysicalAddress;
    breakpoints[length(breakpoints)-1].VirtualAddress:=virtualAddress;
    breakpoints[length(breakpoints)-1].BreakOption:=integer(bo_BreakAndTrace);
    breakpoints[length(breakpoints)-1].originalbyte:=ob;
    hassetbp:=true;
    breakpointscs.leave;

    if (VirtualAddress<>0) then
    begin
      cloakedregionscs.Enter;
      try
        PhysicalBase:=PhysicalAddress and MAXPHYADDRMASKPB;

        for i:=0 to length(cloakedregions)-1 do
          if cloakedregions[i].PhysicalAddress=PhysicalBase then exit;

        i:=length(cloakedregions);
        setlength(cloakedregions,i+1);
        cloakedregions[i].PhysicalAddress:=PhysicalBase;
        cloakedregions[i].virtualAddress:=virtualAddress and qword($fffffffffffff000);

        outputdebugstring('added it to entry '+inttostr(i));
      finally
        cloakedregionscs.leave;
      end;
    end;

    if (GetCurrentThreadId=MainThreadID) and (frmbreakPointList<>nil) and (frmbreakPointList.visible) then
      frmbreakPointList.updatebplist;
  end
  else
    log('VMCALL_CLOAK_TRACEONBP failed. it returned '+inttohex(result,8));
end;

function deengvm_cloak_changeregonbp(PhysicalAddress: QWORD; var changeregonbpinfo: TChangeRegOnBPInfo; VirtualAddress: qword=0): integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    PhysicalAddress: QWORD;
    changeregonbpinfo: TChangeRegOnBPInfo;
  end;

  PhysicalBase: qword;
  i: integer;

  ob: byte;
  br: size_t;
begin
  log(format('deengvm_cloak_changeregonbp(%x,struct,%x)',[PhysicalAddress, VirtualAddress]));

  if virtualaddress<>0 then
    ReadProcessMemory(processhandle, pointer(virtualaddress), @ob,1,br);

  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_CHANGEREGONBP;
  vmcallinfo.PhysicalAddress:=PhysicalAddress;
  vmcallinfo.changeregonbpinfo:=changeregonbpinfo;
  result:=vmcall(@vmcallinfo);

  if (result=0) then
  begin
    breakpointsCS.enter;
    setlength(breakpoints,length(breakpoints)+1);
    breakpoints[length(breakpoints)-1].PhysicalAddress:=PhysicalAddress;
    breakpoints[length(breakpoints)-1].VirtualAddress:=virtualAddress;
    breakpoints[length(breakpoints)-1].BreakOption:=integer(bo_ChangeRegister);
    breakpoints[length(breakpoints)-1].originalbyte:=ob;
    hassetbp:=true;
    breakpointscs.leave;

    if (VirtualAddress<>0) then
    begin
      cloakedregionscs.Enter;
      try
        PhysicalBase:=PhysicalAddress and MAXPHYADDRMASKPB;

        for i:=0 to length(cloakedregions)-1 do
          if cloakedregions[i].PhysicalAddress=PhysicalBase then exit;

        i:=length(cloakedregions);
        setlength(cloakedregions,i+1);
        cloakedregions[i].PhysicalAddress:=PhysicalBase;
        cloakedregions[i].virtualAddress:=virtualAddress and qword($fffffffffffff000);

        outputdebugstring('added it to entry '+inttostr(i));
      finally
        cloakedregionscs.leave;
      end;
    end;

    if (GetCurrentThreadId=MainThreadID) and (frmbreakPointList<>nil) and (frmbreakPointList.visible) then
      frmbreakPointList.updatebplist;
  end
  else
    log('VMCALL_CLOAK_CHANGEREGONBP failed. it returned '+inttostr(result));
end;

function deengvm_cloak_removechangeregonbp(PhysicalAddress: QWORD): integer;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    PhysicalAddress: QWORD;
  end;
  i,j: integer;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_CLOAK_REMOVECHANGEREGONBP;
  vmcallinfo.PhysicalAddress:=PhysicalAddress;
  result:=vmcall(@vmcallinfo);

  breakpointsCS.Enter;
  for i:=0 to length(breakpoints)-1 do
    if breakpoints[i].PhysicalAddress=PhysicalAddress then
    begin
      for j:=i to length(breakpoints)-2 do
        breakpoints[j]:=breakpoints[j+1];

      setlength(breakpoints, length(breakpoints)-1);
      break;
    end;

  if (GetCurrentThreadId=MainThreadID) and (frmbreakPointList<>nil) and (frmbreakPointList.visible) then
    frmbreakPointList.updatebplist;

  hassetbp:=length(breakpoints)<>0;

  breakpointsCS.Leave;

  flushCloakedMemoryCache(PhysicalAddress);

end;


function deengvm_isBreakpoint(virtualAddress: ptruint; out physicalAddress: qword; out breakoption: integer; var originalbyte: byte): boolean;
var i: integer;
begin
  result:=false;
  if hassetbp then
  begin
    breakpointsCS.Enter;
    try
      for i:=0 to length(breakpoints)-1 do
      begin
        if breakpoints[i].VirtualAddress=virtualAddress then
        begin
          physicaladdress:=breakpoints[i].PhysicalAddress;
          breakoption:=breakpoints[i].breakoption;
          originalbyte:=breakpoints[i].originalbyte;
          result:=true;
        end;
      end;
    finally
      breakpointscs.leave;
    end;

  end;
end;

procedure deengvm_getBreakpointList(l: TStrings);

var
  i: integer;
  s: string;
begin
  s:='';
  breakpointscs.enter;
  try
    for i:=0 to length(breakpoints)-1 do
    begin
      if breakpoints[i].VirtualAddress<>0 then
        s:=inttohex(breakpoints[i].VirtualAddress,8);

      s:=s+' ('+inttohex(breakpoints[i].physicaladdress,8)+')';
      l.Add(s);
    end
  finally
    breakpointscs.leave;
  end;
end;

procedure deengvm_debug_setSpinlockTimeout(timeout: qword);
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    timeout: qword;
  end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_DEBUG_SETSPINLOCKTIMEOUT;
  vmcallinfo.timeout:=timeout;
  vmcall(@vmcallinfo);
end;

function deengvm_get_statistics(out statistics: TDEENGVMStatistics):qword;
var
  vmcallinfo: packed record
    structsize: dword;
    level2pass: dword;
    command: dword;
    eventcountercpu: array [0..55] of integer;
    eventcounterall: array [0..55] of integer;
  end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_GET_STATISTICS;
  result:=vmcall(@vmcallinfo);

  CopyMemory(@statistics.eventCountersCurrentCPU[0],@vmcallinfo.eventcountercpu,sizeof(int)*56);
  CopyMemory(@statistics.eventCountersAllCPUS[0],@vmcallinfo.eventcounterall,sizeof(int)*56);
end;

procedure deengvm_setTSCAdjust(enabled: boolean; timeout: integer);
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  enabled: integer;
  timeout: integer;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_SETTSCADJUST;
  if enabled then
  begin
    vmcallinfo.enabled:=1;
    vmcallinfo.timeout:=timeout;
  end
  else
  begin
    vmcallinfo.enabled:=0;
    vmcallinfo.timeout:=2000;
  end;

  vmcall(@vmcallinfo);
end;

procedure deengvm_speedhack_setSpeed(speed: double);
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  speed: double;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_SETSPEEDHACK;
  vmcallinfo.speed:=speed;

  vmcall(@vmcallinfo);
end;


function deengvm_enableTSCHook_internal(parameters: pointer): BOOL; stdcall;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_ENABLETSCHOOK;
  result:=vmcall(@vmcallinfo)<>0;;
end;

procedure deengvm_enableTSCHook;
begin
  foreachcpu(deengvm_enableTSCHook_internal,nil);
end;

function deengvm_disableTSCHook_internal(parameters: pointer): BOOL; stdcall;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_DISABLETSCHOOK;
  result:=vmcall(@vmcallinfo)<>0;;
end;

function deengvm_disableTSCHook: boolean;
begin
  result:=foreachcpu(deengvm_disableTSCHook_internal,nil);
end;

procedure deengvm_ept_reset;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_EPT_RESET;
  vmcall(@vmcallinfo);

  if cloakedregionsCS<>nil then
  begin
    cloakedregionsCS.enter;
    setlength(cloakedregions,0);
    cloakedregionsCS.leave;
  end;
end;

function deengvm_log_cr3_start(parameters: pointer): BOOL; stdcall;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_LOG_CR3VALUES_START;
  result:=vmcall(@vmcallinfo)<>0;;
end;

function deengvm_log_cr3values_start: boolean;
begin
  result:=foreachcpu(deengvm_log_cr3_start,nil);
end;

function deengvm_log_cr3_fullstop(parameters: pointer): BOOL; stdcall;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  destination: QWORD;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_LOG_CR3VALUES_STOP;
  vmcallinfo.destination:=0;
  result:=vmcall(@vmcallinfo)<>0;;
end;

function deengvm_log_cr3values_stop(log: pointer): boolean;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  destination: QWORD;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_LOG_CR3VALUES_STOP;
  vmcallinfo.destination:=ptruint(log);
  result:=vmcall(@vmcallinfo)<>0;;

  foreachcpu(deengvm_log_cr3_fullstop,nil);
end;


var
  PIDToCR3Map: tmap;
  deengvm_findCR3_CS: TCriticalsection;

function deengvm_findCR3(hProcess: thandle): QWORD;
{
Finds a compatible CR3
on systems with PID enabled there could be 2. a usermode and a system CR3
Right now it doesn't care which one is found

on fail, return 0
}
var
  processheader: record
    address: ptruint;
    data: array[0..4095] of byte;
  end;

  teb: record
    address: ptruint;
    data: array[0..79] of byte;
  end;

  allocated: record
    address: ptruint;
    data: array[0..15] of byte;
  end;

  pid: qword;
  r: qword;
  ths: thandle;
  me32: TModuleEntry32;
  te32: TThreadEntry32;
  x: ptruint;

  th: THandle;
  tbi: _THREAD_BASIC_INFORMATION;

  cr3log: array [0..512] of qword;
  i: integer;

  temp: array [0..8191] of byte;
begin
  processheader.address:=0;
  teb.address:=0;
  allocated.address:=0;

  result:=0;
  {$ifdef windows}

  deengvm_findCR3_CS.enter;
  try
    if (hprocess=0) or (hprocess=ptruint(-1)) or (hprocess=ptruint(-2)) then exit;

    pid:=0;
    if assigned(NewKernelHandler.GetProcessId) then
      pid:=GetProcessId(hProcess);

    if pid=0 then exit;

    if PIDToCR3Map=nil then
      PIDToCR3Map:=TMap.Create(ituPtrSize,8);

    if PIDToCR3Map.GetData(pid,r) then
      exit(r);


    processheader.address:=0;


    ths:=CreateToolhelp32Snapshot(TH32CS_SNAPMODULE or TH32CS_SNAPMODULE32, pid);
    zeromemory(@me32,sizeof(me32));
    me32.dwSize:=sizeof(me32);
    if module32first(ths,me32) then
      processheader.address:=ptruint(me32.modBaseAddr);

    closehandle(ths);



    ths:=CreateToolhelp32Snapshot(TH32CS_SNAPTHREAD, pid);
    zeromemory(@te32,sizeof(te32));
    te32.dwSize:=sizeof(te32);
    if Thread32First(ths,te32) then
    repeat
      if te32.th32OwnerProcessID=pid then
      begin
        th:=OpenThread(ifthen(GetSystemType<=6,THREAD_QUERY_INFORMATION, THREAD_QUERY_LIMITED_INFORMATION), false, te32.th32ThreadID);

        if NtQueryInformationThread(th, ThreadBasicInformation, @tbi, sizeof(tbi), @x)=0 then
          teb.address:=qword(tbi.TebBaseAddress)
        else
          teb.address:=0;

        closehandle(th);


        break;
      end;
    until Thread32Next(ths,te32)=false;

    for i:=0 to 15 do
      allocated.data[i]:=random(255);

    if (processheader.address=0) and (teb.address=0) then
    begin
      allocated.address:=ptruint(VirtualAllocEx(hprocess, nil,4096,MEM_COMMIT or MEM_RESERVE, PAGE_READWRITE));
      if allocated.address=0 then exit;
    end;

    zeromemory(@cr3log, 4096);

    if deengvm_log_cr3values_start then
    begin
      if processheader.address<>0 then
        if readProcessMemory(hprocess, pointer(processheader.address), @processheader.data, 4096,x)=false then
          processheader.address:=0;

      if teb.address<>0 then
        if readProcessMemory(hprocess, pointer(teb.address), @teb.data, 80,x)=false then
          teb.address:=0;

      if (processheader.address=0) and (teb.address=0) and (allocated.address=0) then
        allocated.address:=ptruint(VirtualAllocEx(hprocess, nil,4096,MEM_COMMIT or MEM_RESERVE, PAGE_READWRITE));

      if allocated.address<>0 then
      begin

        if WriteProcessMemory(hProcess, pointer(allocated.address), @allocated.data[0],80,x)=false then
        begin

          VirtualFreeEx(hprocess, pointer(allocated.address),0,MEM_RELEASE);
          allocated.address:=0;
        end;
      end;

      if deengvm_log_cr3values_stop(@cr3log[0]) then
      begin


        if allocated.address<>0 then
          VirtualFreeEx(hprocess, pointer(allocated.address),0,MEM_RELEASE);


        for i:=0 to 511 do
        begin
          if cr3log[i]<>0 then
          begin
            if processheader.address<>0 then
            begin
              if ReadProcessMemoryCR3(cr3log[i],pointer(processheader.address),@temp[0],4096,x) then
              begin
                if not CompareMem(@processheader.data[0], @temp[0], 4096) then
                  continue;
              end
              else
                continue;
            end;

            if teb.address<>0 then
            begin
              if ReadProcessMemoryCR3(cr3log[i],pointer(teb.address),@temp[0],80,x) then
              begin
                if not CompareMem(@teb.data[0], @temp[0],80) then
                  continue;
              end
              else
                continue;
            end;

            if allocated.address<>0 then
            begin
              if ReadProcessMemoryCR3(cr3log[i],pointer(allocated.address),@temp[0],16,x) then
              begin
                if not CompareMem(@allocated.data[0], @temp[0],16) then
                  continue;
              end
              else
                continue;
            end;


            r:=cr3log[i];
            PIDToCR3Map.add(pid, r);
            exit(cr3log[i]);
          end
          else
            break;
        end;
      end;
    end;

  finally
    deengvm_findCR3_CS.leave;
  end;
  {$endif}
end;

function deengvm_registerPlugin(pluginaddress: pointer; pluginsize: integer; plugintype: integer): integer;
{
registers a plugin with DEENGVM.  (The contents of pluginaddress to size are copied
into DEENGVM, so make sure there is enough RAM available inside DEENGVM, and that you
are inside DEENGVM)

plugintype: 0=vmexit_pre: Called before DEENGVM handles the current vmexit
            1=vmexit_post: After DEENGVM has handled the current vmexit

look at the DEENGVM source for more info
typedef BOOL DEENGVM_PLUGIN_EXIT_PRE(PDEENGVMExports exports, pcpuinfo currentcpuinfo, void *registers, void *fxsave);
typedef void DEENGVM_PLUGIN_EXIT_POST(PDEENGVMExports exports, pcpuinfo currentcpuinfo, void *registers, void *fxsave, int *DEENGVMResult);

Linux 64-Bit ABI calling convention
}
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
  plugintype: integer;
  virtualAddress: QWORD;
  byteSize: integer;
  reserved: QWORD;
  reserved2: integer;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_REGISTERPLUGIN;
  vmcallinfo.plugintype:=plugintype;
  vmcallinfo.virtualAddress:=qword(pluginaddress);
  vmcallinfo.byteSize:=pluginsize;
  vmcallinfo.reserved:=0;
  vmcallinfo.reserved2:=0;
  result:=vmcall(@vmcallinfo);
end;

procedure deengvm_raisePMI;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_RAISEPMI;
  vmcall(@vmcallinfo);
end;

procedure deengvm_ultimap2_hideRangeUsage;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_ULTIMAP2_HIDERANGEUSAGE;
  vmcall(@vmcallinfo);
end;

var kernelfunctions: Tstringlist;


var ExAllocatePool: function (alloctype: DWORD; size: SIZE_T): pointer; stdcall;

procedure setupKernelFunctionList;
var i,j: integer;
    d: tstringlist;
    base: ptruint;
    hal: tstringlist;
begin
  {$IFDEF windows}
  if kernelfunctions=nil then
  begin
    kernelfunctions:=tstringlist.create;
    peinfo_getExportList(WindowsDir+'\System32\ntoskrnl.exe', kernelfunctions);

    d:=tstringlist.create;
    try

      getDriverList(d);
      base:=ptruint(d.Objects[0]);
      for i:=0 to kernelfunctions.Count-1 do
        kernelfunctions.Objects[i]:=tobject(ptruint(kernelfunctions.objects[i])+base);



      for i:=0 to d.count-1 do
        if pos(' hal.dll',lowercase(d[i]))>0 then
        begin
          base:=ptruint(d.Objects[i]);

          hal:=tstringlist.create;
          try
            peinfo_getExportList(WindowsDir+'\System32\hal.dll', hal);
            for j:=0 to hal.count-1 do
              hal.Objects[i]:=Tobject(ptruint(hal.objects[i])+base);

            kernelfunctions.AddStrings(hal);
          finally
            hal.free;
          end;

          break;
        end;

    finally
      d.free;
    end;


    i:=kernelfunctions.IndexOf('ExAllocatePool');
    if i<>-1 then
    begin
      OutputDebugString('ExAllocatePool at '+inttohex(ptruint(kernelfunctions.Objects[i]),8));
      ExAllocatePool:=pointer(kernelfunctions.Objects[i]);
    end;
  end;
  {$ENDIF}

end;


type TKernelmodeFunction=function (parameters: pointer): ptruint;


procedure deengvm_enterkernelmode(originalstate: POriginalState);
begin
  {$ifdef darwinarm64}
  {$else}
  setupKernelFunctionList;

  deengvm_block_interrupts;

  {$ifdef cpu32}
  asm
    push ebx
    mov ebx, originalstate

    push eax
    pushfd
    pop eax

    mov TOriginalState(ebx).oldflags,eax
    pop eax

    push eax

    mov ax,cs
    mov TOriginalState(ebx).oldcs,ax

    mov ax,ss
    mov TOriginalState(ebx).oldss,ax

    mov ax,ds
    mov TOriginalState(ebx).oldds,ax

    mov ax,es
    mov TOriginalState(ebx).oldes,ax

    mov ax,fs
    mov TOriginalState(ebx).oldfs,ax

    mov ax,gs
    mov TOriginalState(ebx).oldgs,ax
    pop eax

    pop ebx
  end;
  {$endif}

  {$ifdef cpu64}
  asm
    push rbx
    mov rbx, originalstate

    push rax
    pushfq
    pop rax
    mov TOriginalState(rbx).oldflags,eax
    pop rax


    push rax

    mov ax,cs
    mov TOriginalState(rbx).oldcs,ax

    mov ax,ss
    mov TOriginalState(rbx).oldss,ax

    mov ax,ds
    mov TOriginalState(rbx).oldds,ax

    mov ax,es
    mov TOriginalState(rbx).oldes,ax

    mov ax,fs
    mov TOriginalState(rbx).oldfs,ax

    mov ax,gs
    mov TOriginalState(rbx).oldgs,ax
    pop rax

    pop rbx
  end;
  {$endif}

{$ifdef cpu32}

  deengvm_changeselectors($8, $10,originalstate.oldds,originalstate.oldes, originalstate.oldfs, originalstate.oldgs);
{$else}
  deengvm_changeselectors($10, $18,originalstate.oldds,originalstate.oldes, originalstate.oldfs, originalstate.oldgs);
{$endif}


  {$ifdef cpu64}
  asm
    db $0f, $01, $f8
  end;
  {$endif}


  deengvm_restore_interrupts;
  {$endif}
end;

procedure deengvm_returntousermode(originalstate: POriginalState);
begin
   {$ifdef darwinarm64}
   {$else}
  deengvm_block_interrupts;


  {$ifdef cpu64}
  asm
    db $0f, $01, $f8
  end;
  {$endif}




  deengvm_changeselectors(originalstate.oldcs, originalstate.oldss, originalstate.oldds, originalstate.oldes, originalstate.oldfs, originalstate.oldgs);


  {$ifdef cpu32}
  asm
    push ebx
    mov ebx, originalstate

    mov eax,TOriginalState(ebx).oldflags
    push eax
    popfd

    pop ebx
  end;
  {$endif}

  {$ifdef cpu64}
  asm
    push rbx
    mov rbx, originalstate

    xor rax,rax
    mov eax,TOriginalState(rbx).oldflags
    push rax
    popfq

    pop rbx
  end;
  {$endif}

  deengvm_restore_interrupts;

{$endif}

end;


function deengvm_getProcAddress(functionname: string): pointer;
var i: integer;
begin
  result:=nil;
  setupKernelFunctionList;
  i:=kernelfunctions.IndexOf(functionname);
  if i<>-1 then
    result:=kernelfunctions.objects[i];
end;

type
  TCommand=record
    command: dword;
    result: pointer;
    param1: ptruint;
    param2: ptruint;
    param3: ptruint;
    param4: ptruint;
    param5: ptruint;
    param6: ptruint;
    param7: ptruint;
    param8: ptruint;
  end;
  PCommand=^TCommand;

type TDriverEntry=function(DriverObject: pointer; RegistryPath: pointer): integer; stdcall;
type TDispatchIOCTL=function(DriverObject: pointer; dwIoControlCode: DWORD; lpInBuffer: pointer; nInBufferSize:integer; lpOutBuffer: pointer; nOutBufferSize: integer; lpBytesReturned: pdword): BOOL; stdcall;

function executeDispatchIOCTL_fromKernelMode(DispatchIOCTL: TDispatchIOCTL; DriverObject: pointer; dwIoControlCode: DWORD; lpInBuffer: pointer; nInBufferSize:integer; lpOutBuffer: pointer; nOutBufferSize: integer; lpBytesReturned: pdword): BOOL;
begin
  result:=DispatchIOCTL(DriverObject, dwIoControlCode, lpInBuffer, nInBufferSize, lpOutBuffer, nOutBufferSize, lpBytesReturned);
end;

function executeDriverEntry_fromKernelmode(driverentry: TDriverEntry; DriverObject: pointer; RegistryPath: pointer): ptruint;
begin
  result:=driverEntry(driverObject, RegistryPath);
end;

function deengvm_localIntHandler(x: pointer): integer;
var c: PCommand;
begin
  result:=0;

  c:=x;
  case c.command of
    $FFFFFFFF: pinteger(c.result)^:=123;
    0: pptruint(c.result)^:=ptruint(ExAllocatePool(0, c.param1));
    1:
    begin
      CopyMemory(pointer(c.param1), pointer(c.param2), c.param3);

      system.pboolean(c.result)^:=true;
    end;

    2:
      pinteger(c.result)^:=executeDriverEntry_fromKernelmode(TDriverEntry(c.param1), pointer(c.param2), pointer(c.param3));

    3:
      PBOOL(c.result)^:=executeDispatchIOCTL_fromKernelMode(TDispatchIOCTL(c.param1), pointer(c.param2), dword(c.param3), pointer(c.param4), dword(c.param5), pointer(c.param6), dword(c.param7), pointer(c.param8));


  end;
end;

procedure deengvm_localIntHandler_entry; nostackframe; assembler;
{$ifdef darwinarm64}
asm
end;
{$else}
{$ifdef cpu32}

asm
  sub esp,4096

  mov [esp+$00],eax
  mov [esp+$08],ebx
  mov [esp+$10],ecx
  mov [esp+$18],edx
  mov [esp+$20],esi
  mov [esp+$28],edi
  mov [esp+$30],ebp
  mov ax,ds
  mov [esp+$38],ax

  mov ax,es
  mov [esp+$40],ax

  mov ax,fs
  mov [esp+$48],ax

  mov ax,gs
  mov [esp+$50],ax


  mov ecx,[esp+4096]
  sub esp,$30

  sti
  call deengvm_localIntHandler
  cli
  add esp,$30


  mov ax,[esp+$50]
  mov gs,ax

  mov ax,[esp+$48]
  mov fs,ax

  mov ax,[esp+$40]
  mov es,ax

  mov ax,[esp+$38]
  mov ds,ax

  mov ebp,[esp+$30]
  mov edi,[esp+$28]
  mov esi,[esp+$20]
  mov edx,[esp+$18]
  mov ecx,[esp+$10]
  mov ebx,[esp+$08]
  mov eax,[esp+$00]

  add esp,4096

  iretd
end;
{$else}
asm

  sub rsp,4096

  mov [rsp+$00],rax
  mov [rsp+$08],rbx
  mov [rsp+$10],rcx
  mov [rsp+$18],rdx
  mov [rsp+$20],rsi
  mov [rsp+$28],rdi
  mov [rsp+$30],rbp
  mov ax,ds
  mov [rsp+$38],ax

  mov ax,es
  mov [rsp+$40],ax

  mov ax,fs
  mov [rsp+$48],ax

  mov ax,gs
  mov [rsp+$50],ax

  mov [rsp+$58],r8
  mov [rsp+$60],r9
  mov [rsp+$68],r10
  mov [rsp+$70],r11
  mov [rsp+$78],r12
  mov [rsp+$80],r13
  mov [rsp+$88],r14
  mov [rsp+$90],r15


  db $0f, $01, $f8

  mov rcx,[rsp+4096]
  sub rsp,$30

  sti
  call deengvm_localIntHandler
  cli
  add rsp,$30

  db $0f, $01, $f8

  mov r15, [rsp+$90]
  mov r14, [rsp+$88]
  mov r13, [rsp+$80]
  mov r12, [rsp+$78]
  mov r11, [rsp+$70]
  mov r10, [rsp+$68]
  mov r9, [rsp+$60]
  mov r8, [rsp+$58]

  mov ax,[rsp+$50]
  mov gs,ax

  mov ax,[rsp+$48]
  mov fs,ax

  mov ax,[rsp+$40]
  mov es,ax

  mov ax,[rsp+$38]
  mov ds,ax

  mov rbp,[rsp+$30]
  mov rdi,[rsp+$28]
  mov rsi,[rsp+$20]
  mov rdx,[rsp+$18]
  mov rcx,[rsp+$10]
  mov rbx,[rsp+$08]
  mov rax,[rsp+$00]

  add rsp,4096

  add rsp,8
  db $48, $cf
end;
{$endif}
{$endif}

function deengvm_testSwitchToKernelmode: integer;
var command: TCommand;
begin
  setupKernelFunctionList;

  command.command:=$ffffffff;
  command.result:=@result;
  deengvm_switchToKernelMode($10, @deengvm_localIntHandler_entry, @command);
end;



function deengvm_executeDispatchIoctl(DispatchIoctl: pointer; DriverObject: pointer; dwIoControlCode: DWORD; lpInBuffer: pointer; nInBufferSize:integer; lpOutBuffer: pointer; nOutBufferSize: integer; lpBytesReturned: pdword): BOOL;
var command: TCommand;
begin
  command.command:=3;
  command.result:=@result;
  command.param1:=ptruint(DispatchIoctl);
  command.param2:=ptruint(DriverObject);
  command.param3:=ptruint(dwIoControlCode);
  command.param4:=ptruint(lpInBuffer);
  command.param5:=ptruint(nInBufferSize);
  command.param6:=ptruint(lpOutBuffer);
  command.param7:=ptruint(nOutBufferSize);
  command.param8:=ptruint(lpBytesReturned);

  deengvm_switchToKernelMode($10, @deengvm_localIntHandler_entry, @command);
end;


function deengvm_executeDriverEntry(driverentry: pointer; DriverObject: pointer; RegistryPath: pointer): integer;
var command: TCommand;
begin
  setupKernelFunctionList;

  command.command:=2;
  command.result:=@result;
  command.param1:=ptruint(driverentry);
  command.param2:=ptruint(DriverObject);
  command.param3:=ptruint(RegistryPath);

  deengvm_switchToKernelMode($10, @deengvm_localIntHandler_entry, @command);
end;

function deengvm_copyMemory(destination, target: pointer; size: integer): boolean;
var command: TCommand;
begin
  result:=true;

  command.command:=1;
  command.result:=@result;
  command.param1:=ptruint(destination);
  command.param2:=ptruint(target);
  command.param3:=ptruint(size);


  deengvm_switchToKernelMode($10, @deengvm_localIntHandler_entry, @command);
end;

function deengvm_kernelalloc(size: dword): pointer;
{
use deengvm to allocate kernelmode memory
}
var
  command: TCommand;
  r: pointer;
begin
  setupKernelFunctionList;

  r:=nil;

  command.command:=0;
  command.result:=@r;
  command.param1:=size;

  deengvm_switchToKernelMode($10, @deengvm_localIntHandler_entry, @command);

  result:=r;
end;

procedure deengvm_hidephysicalmemory;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_HIDEDEENGVMPHYSICALADDRESSES;
  vmcall(@vmcallinfo);
end;

procedure deengvm_hidephysicalmemoryall;
var vmcallinfo: packed record
  structsize: dword;
  level2pass: dword;
  command: dword;
end;
begin
  vmcallinfo.structsize:=sizeof(vmcallinfo);
  vmcallinfo.level2pass:=vmx_password2;
  vmcallinfo.command:=VMCALL_HIDEDEENGVMPHYSICALADDRESSESALL;
  vmcall(@vmcallinfo);
end;


function getClientIDFromDEENGVMBPShortState(state: TDEENGVMBPShortState; out clientid: TClientID): boolean;

var
  umgsbase: qword;
  br: ptruint;

  pid32: dword;
  tid32: dword;
begin
  {$ifdef windows}
  umgsbase:=min(state.gsbase, state.gsbase_kernel);

  {$ifdef cpu64}
  if umgsbase=0 then exit(false);
  exit(ReadProcessMemoryCR3(state.cr3,pointer(umgsbase+$40),@clientid,16,br));
  {$else}
  if iswow64 then
  begin
    if umgsbase=0 then exit(false);
    exit(ReadProcessMemoryCR3(state.cr3,pointer(umgsbase+$40),@clientid,16,br));
  end
  else
  begin

    result:=ReadProcessMemoryCR3(state.cr3,pointer(state.fsbase+$20),@pid32,4,br);
    if result then
      result:=ReadProcessMemoryCR3(state.cr3,pointer(state.fsbase+$24),@tid32,4,br);

    if result then
    begin
      clientid.UniqueProcess:=pid32;
      clientid.UniqueThread:=tid32;
    end;
  end;
  {$endif}


  {$else}
  exit(false);
  {$endif}

end;

function getClientIDFromDEENGVMBPState(const state: TPageEventExtended; out clientid: TClientID): boolean;

var short: TDEENGVMBPShortState;
begin
  short.watchid:=-1;
  short.status:=0;
  short.cs:=state.basic.cs;
  short.rip:=state.basic.RIP;
  short.cr3:=state.basic.CR3;
  short.fsbase:=state.basic.FSBASE;
  short.gsbase:=state.basic.GSBASE;
  short.gsbase_kernel:=state.basic.GSBASE_KERNEL;
  short.heartbeat:=1;
  exit(getClientIDFromDEENGVMBPShortState(short,clientid));
end;




procedure configure_vmx(userpassword1: qword; userpassword2: dword; userpassword3: qword);
var r: dword;
begin
  {$ifndef NOVMX}

  OutputDebugString(format('configure_vmx(%.16x,%.8x,%.16x)', [userpassword1, userpassword2, userpassword3]));


  if (deengvm_version=0) then
  begin
    vmx_password1:=userpassword1;
    vmx_password2:=userpassword2;
    vmx_password3:=userpassword3;

    if deengvm_version=0 then
    begin
      OutputDebugString('configure_vmx failed. Invalid initial state. Trying default');
      vmx_password1:=$DEB10A7E9C17EA51;
      vmx_password2:=$4D1DB17A;
      vmx_password3:=$7E51DEB1;

      if deengvm_version=0 then
      begin
        vmx_password1:=userpassword1;
        vmx_password2:=userpassword2;
        vmx_password3:=userpassword3;
        exit;
      end;

    end
    else
    begin
      OutputDebugString('New password is correct');
      exit;
    end;
  end
  else
    OutputDebugString('configure_vmx: Old password was correct. Changing it (if needed)');

  r:=deengvm_changepassword(userpassword1,userpassword2, userpassword3);
  OutputDebugString('deengvm_changepassword returned '+inttohex(r,1));

  if r=0 then
    configure_vmx_kernel;
  {$endif}
end;


procedure configure_vmx_kernel;
type TInput=packed record
  Virtualization_Enabled: DWORD;
  Password1: QWORD;
  Password2: DWORD;
  Password3: QWORD;
end;
var cc: dword;
    x: TInput;
begin
  {$IFDEF windows}
  if (deengvm_version>$ce000000) then
  begin
    OutputDebugString('vmx_enabled=TRUE');

    x.Virtualization_Enabled:=1;
    x.Password1:=vmx_password1;
    x.Password2:=vmx_password2;
    x.Password3:=vmx_password3;

    if (hdevice<>INVALID_HANDLE_VALUE) then
    begin
      cc:=IOCTL_CE_VMXCONFIG;
      deviceiocontrol(hdevice,cc,@x,sizeof(x),nil,0,cc,nil);
    end;

    vmx_enabled:=true;
  end else OutputDebugString('vmx_enabled=FALSE');
  {$ENDIF}
end;

initialization
  vmcall:=vmcallUnSupported;
  vmcall2:=vmcall2Unsupported;
  {$ifdef windows}

  {$ifndef NOVMX}
  if isDEENGVMCapable then
  begin
    if isamd then
    begin
      vmcall:=vmcallSupported_amd;
      vmcall2:=vmcallSupported2_amd
    end
    else
    begin
      vmcall:=vmcallSupported_intel;
      vmcall2:=vmcallSupported2_intel;
    end;
  end;


  {$endif}
  {$endif}
  cloakedregionscs:=TCriticalSection.Create;
  breakpointscs:=TCriticalSection.Create;

  deengvm_findCR3_CS:=TCriticalSection.create;
end.
