library allochook;

uses
  SysUtils,
  Classes,
  hookedfunctions in 'hookedfunctions.pas';

  {$R *.res}

exports NtAllocateVirtualMemoryOrig;
exports NtFreeVirtualMemoryOrig;
exports RtlAllocateHeapOrig;
exports RtlFreeHeapOrig;
exports RtlDestroyHeapOrig;

exports CeAllocateVirtualMemory;
exports CeFreeVirtualMemory;
exports CeRtlAllocateHeap;
exports CeRtlFreeHeap;
exports CeRtlDestroyHeap;

exports HasSetupDataEvent;
exports CEHasHandledItEvent;
exports CEInitializationFinished;
exports HookEventData;

exports CeInitializeAllocHook;

begin
end.
