# Debloat Engine

<p align="center">

![PASCAL](https://img.shields.io/badge/PASCAL-8A2BE2?style=for-the-badge)
![LUA](https://img.shields.io/badge/LUA-2C2D72?style=for-the-badge)
![C](https://img.shields.io/badge/C-00599C?style=for-the-badge)
![NASM](https://img.shields.io/badge/NASM-555555?style=for-the-badge)
![LAZARUS](https://img.shields.io/badge/LAZARUS-CC0000?style=for-the-badge)

</p>

```text
       ___           ___           ___           ___       ___           ___           ___     
     /\  \         /\  \         /\  \         /\__\     /\  \         /\  \         /\  \    
    /::\  \       /::\  \       /::\  \       /:/  /    /::\  \       /::\  \        \:\  \   
   /:/\:\  \     /:/\:\  \     /:/\:\  \     /:/  /    /:/\:\  \     /:/\:\  \        \:\  \  
  /:/  \:\__\   /::\~\:\  \   /::\~\:\__\   /:/  /    /:/  \:\  \   /::\~\:\  \       /::\  \ 
 /:/__/ \:|__| /:/\:\ \:\__\ /:/\:\ \:|__| /:/__/    /:/__/ \:\__\ /:/\:\ \:\__\     /:/\:\__\
 \:\  \ /:/  / \:\~\:\ \/__/ \:\~\:\/:/  / \:\  \    \:\  \ /:/  / \/__\:\/:/  /    /:/  \/__/
  \:\  /:/  /   \:\ \:\__\    \:\ \::/  /   \:\  \    \:\  /:/  /       \::/  /    /:/  /     
   \:\/:/  /     \:\ \/__/     \:\/:/  /     \:\  \    \:\/:/  /        /:/  /     \/__/      
    \::/__/       \:\__\        \::/__/       \:\__\    \::/  /        /:/  /                 
     ~~            \/__/         ~~            \/__/     \/__/         \/__/                  
```

---

## About

Debloat Engine is a Cheat Engine fork created by ANormalFreeModel to spoof and hide detections anticheats do.

---

## Project details

- Debloat Engine - PASCAL
- Lua Lib - Lua
- Kernel Driver - C, NASM

---

## Building Guide

First Build the Debloat Engine, open the "Debloat Engine\debloatengine.lpi"  with Lazarus Pascal Compiler.

Download Lazarus from here -> https://sourceforge.net/projects/lazarus .

Then go in Run option, from the dropdown menu select Build option or press Shift + F9 then it will show some warning errors ignore them after a while it will done and the default build folder is dist/

Then for building the Kernel Debugger, Download Visual Studio 2019 or Visual Studio 2026 with Windows Driver Kit.

Visual Studio 2026 -> https://visualstudio.microsoft.com/downloads

Windows Driver Kit -> https://learn.microsoft.com/en-us/windows-hardware/drivers/download-the-wdk

the default build directory is dist/driver

After you done with these two you need to build the Lua too for Debloat Engine to run.

Open the /lua project in Visual Studio then press Build and Build as Release the build directory is dist/

**Note:** lua is Un-edited unlike other files so using Cheat-Engine's Lua dynamic link library in the build folder will still  work.

---

## Detections Removed Doc

- Strings renamed from Cheat Engine to Debloat Engine.
- Strings in DBVM were renamed to DEENGVM.
- Versions were shuffled. 
- Attach image was removed. 
- New Scan , Next Scan , Previous Scan, Memory View etc were renamed. 
- Attach cloaking - no kernel handle was there before.
- AC used Cheat-Engine's PE to detect it.
- Changed Processlist.
- Changed Driver Handle name.
- Scan and stop Address changed in UI.
- ACL lockdown wired.
- Auto-Lock the build (/dist) folder when Debloat-Engine runs so UserMode anticheat cannot access the application hex.

---

## Kernel Debugger Detection Removed

- Stealth process enumeration.
- hypervisor AC bypass hooks.
- VMCALL magic rotation.
- Driver name scrub.
- Rewrote DEENGVM(DBVM) for IOCTL to support KDmapper.
- Made DEENGVM(DBVM) very stable.

---

## Custom Usermode debugger

- Uses Windows Debug API.
- SW breakpoints.
- HW breakpoints.
- Stealth mode, skips DbgUiConnectToDbg so EPROCESS.DebugPort stays null.
- Threads hidden via NtSetInformationThread.

---

## Bugs fixed & Improvements

- Fixed CE's Scan tab bugs in Debloat Engine.
- Fixed Kernel Memory allocate bug which crashed the process. 
- Removed all detected Debuggers like Veh, WinDBG.
- Removed UEFI debugger.
- Converted from Pascal to snake_case.

---

## Packing With UPX Packer

You can pack the Executable with UPX because some Anti-Cheats check hex of the application statically, run the packer.bat in the source directory or the build (/dist) directory.

---

## Future Plans

Basically EAC bypass on Debloat-Engine if this repository gets alot of stars (so please give a star to this repository).

### In Detail

- TSC offsetting in VMCS
- EPT-based driver hiding
- ObRegisterCallbacks on IoFileObjectType

other stuff too !!!!

---

## Credits

**Full Credits to Dark byte (Eric Heijnen)**

Original Cheat Engine repository -> https://github.com/cheat-engine/cheat-engine

**Credits to KD mapper**

KD mapper repository -> https://github.com/TheCruZ/kdmapper

**Credits to UPX Packer**

UPX Packer repository -> https://github.com/upx/upx


If you Encounter any bugs dm me at discord @ANormalFreeModel
