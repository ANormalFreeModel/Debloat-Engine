# deeng_shared — driver/user-mode comm channel

Replaces the old `\\.\deeng_mapped` device path (which EAC/Byfron-class
AC detects via `ObRegisterCallbacks` + handle-enumeration on the game
process). The driver and CE now talk via a shared `SEC_COMMIT` section
with no device object and no `DeviceIoControl` traffic the AC can
enumerate on the game process.

## Shared section identity

- **Name:** `\BaseNamedObjects\Global.D3DCompile.StateCache.v1`
  - Chosen to look like a D3D shader-cache artifact — innocuous label,
    unlikely to match any AC blacklist. If your target AC is known to
    enumerate `\BaseNamedObjects\*` and blacklist unknown names, rotate
    this string and rebuild (one `#define` in `deeng_shared.h`).
- **Size:** 0x1000 (one page). Enough for any CE IOCTL payload.
- **Access:** `PAGE_READWRITE`. ACL inherits from `OBJ_PERMANENT`
  default — any medium-IL process can open it. If you're worried about
  a non-CE process poking the channel, add a DACL with the specific
  CE-process SID at create time.

## Request / response layout

```c
struct deeng_shared_request {
    ULONG   magic;            // 0x45454E47 ('EENG')
    ULONG   protocol_version; // DEENG_SHARED_PROTOCOL_VERSION == 1
    LONG64  request_seq;      // user-mode increments every submit
    LONG64  response_seq;     // driver copies request_seq on completion
    ULONG   ioctl_code;       // the DBK IOCTL to dispatch
    ULONG   in_size;          // bytes valid in `data` before dispatch
    ULONG   out_size_cap;     // max bytes driver may write into `data`
    ULONG   out_size_actual;  // actual bytes written (set by driver)
    NTSTATUS status;          // dispatch result
    ULONG   reserved;
    UCHAR   data[0x1000 - 48];// request buffer (overlapped in/out)
};
```

## User-mode handshake (CE side — to implement next session)

```pascal
// Boot-time, once per attach:
hSection := NtOpenSection(SECTION_ALL_ACCESS, &ObjectAttributes,
              '\BaseNamedObjects\Global.D3DCompile.StateCache.v1');
base := nil;
NtMapViewOfSection(hSection, CurrentProcess, @base, 0, 0x1000,
                   nil, @viewSize, ViewShare, 0, PAGE_READWRITE);
shared := Pointer(base);  // cast to the struct above

// Verify handshake:
if (shared^.magic <> $45454E47) or (shared^.protocol_version <> 1) then
  // driver not resident or wrong version — fall back to stealth-only
  Exit;

// Per-request:
shared^.ioctl_code := IOCTL_IO_RPM;         // e.g. kernel-mode RPM
shared^.in_size := SizeOf(TRpmRequest);
shared^.out_size_cap := SizeOf(TRpmResponse);
Move(req, shared^.data, SizeOf(TRpmRequest));

submitSeq := InterlockedIncrement64(@shared^.request_seq);
// Spin with 100us sleeps until response_seq catches up
while shared^.response_seq < submitSeq do
  Sleep(0); // or NtDelayExecution with 100us

status := shared^.status;
Move(shared^.data, resp, shared^.out_size_actual);
```

## Driver worker loop

`deeng_shared_worker` (in `deeng_shared.c`) spins at 500us polling the
shared struct. When `request_seq` moves past the last-seen value, it
dispatches through `deeng_dispatch_fake` (the same path
`deeng_manual_entry` already used) so every DBK IOCTL that works via
the existing synthetic-IRP route also works here, no handler
duplication.

A full `KeMemoryBarrier` sits between writing status/data and bumping
`response_seq` — user-mode's spin loop can trust that when it sees
`response_seq >= submitSeq`, everything below is coherent.

## Teardown

`deeng_shared_shutdown()` signals the worker to stop, waits on its
`ETHREAD`, unmaps the view, and closes the section. Called from
`UnloadDriver` only — manually-mapped drivers never see unload, so the
channel just stays resident until reboot. That's intentional and fine;
section objects outliving all handles is normal for `OBJ_PERMANENT`.

## Why this beats the old `\\.\deeng_mapped` path under EAC

- EAC enumerates handles on the game process. Our old path required
  CE to hold a `\\.\deeng_mapped` handle → instant detection.
- With the shared section, CE holds a handle to a
  `\BaseNamedObjects\Global.*` section — the game process doesn't
  touch it, so EAC's per-game-process handle sweep sees nothing.
- No `DeviceIoControl` IRPs flow through the kernel's I/O manager;
  pure memory read/write between two already-mapped views.
- No `IoCreateDevice`, no `IoCreateSymbolicLink` — removes two more
  detection surfaces that Win11 24H2 was already bugchecking us on
  via `DriverSection` validation.
