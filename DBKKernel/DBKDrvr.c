#pragma warning( disable: 4100 4101 4103 4189)

#include "DBKFunc.h"
#include <ntifs.h>
#include <windef.h>
#include "DBKDrvr.h"
#include "deeng_shared.h"

#include "deepkernel.h"
#include "processlist.h"
#include "memscan.h"
#include "threads.h"
#include "vmxhelper.h"
#include "debugger.h"
#include "vmxoffload.h"

#include "IOPLDispatcher.h"
#include "interruptHook.h"
#include "ultimap.h"
#include "ultimap2.h"
#include "noexceptions.h"

#include "ultimap2\apic.h"


#if (AMD64 && TOBESIGNED)
#include "sigcheck.h"
#endif


#ifdef CETC
	#include "cetc.h"
#endif


void UnloadDriver(PDRIVER_OBJECT DriverObject);

NTSTATUS DispatchCreate(IN PDEVICE_OBJECT DeviceObject, IN PIRP Irp);
NTSTATUS DispatchClose(IN PDEVICE_OBJECT DeviceObject, IN PIRP Irp);


#ifndef AMD64



typedef ULONG (NTUSERSETWINDOWSHOOKEX)(
    IN HANDLE hmod,
    IN PUNICODE_STRING pstrLib OPTIONAL,
    IN DWORD idThread,
    IN int nFilterType,
    IN PVOID pfnFilterProc,
    IN DWORD dwFlags
);
NTUSERSETWINDOWSHOOKEX OldNtUserSetWindowsHookEx;
ULONG NtUserSetWindowsHookEx_callnumber;



typedef NTSTATUS (*ZWSUSPENDPROCESS)
(
    IN ULONG ProcessHandle
);
ZWSUSPENDPROCESS ZwSuspendProcess;

NTSTATUS ZwCreateThread(
	OUT PHANDLE  ThreadHandle,
	IN ACCESS_MASK  DesiredAccess,
	IN POBJECT_ATTRIBUTES  ObjectAttributes,
	IN HANDLE  ProcessHandle,
	OUT PCLIENT_ID  ClientId,
	IN PCONTEXT  ThreadContext,
	IN PVOID  UserStack,
	IN BOOLEAN  CreateSuspended);


#endif





typedef NTSTATUS(*PSRCTNR)(__in PCREATE_THREAD_NOTIFY_ROUTINE NotifyRoutine);
PSRCTNR PsRemoveCreateThreadNotifyRoutine2;

typedef NTSTATUS(*PSRLINR)(__in PLOAD_IMAGE_NOTIFY_ROUTINE NotifyRoutine);
PSRLINR PsRemoveLoadImageNotifyRoutine2;

UNICODE_STRING  uszDeviceString;
PVOID BufDeviceString=NULL;


BOOLEAN manually_mapped = FALSE;
PDRIVER_OBJECT g_driver_object = NULL;
PDEVICE_OBJECT g_manual_device_object = NULL;
PDRIVER_DISPATCH g_major_function[IRP_MJ_MAXIMUM_FUNCTION + 1];
volatile LONG g_device_name_counter = 0;
WCHAR g_random_device_name[64];
WCHAR g_random_symlink_name[64];

#define DEENG_MANUAL_MAGIC 0x45454E47

#pragma pack(push, 1)
typedef struct _deeng_manual_request {
    ULONG magic;
    ULONG ioctl_code;
    ULONG in_size;
    ULONG out_size;
    NTSTATUS status;
    ULONG bytes_returned;
    UCHAR data[1];
} deeng_manual_request, *p_deeng_manual_request;
#pragma pack(pop)

NTSTATUS DispatchIoctl(IN PDEVICE_OBJECT DeviceObject, IN PIRP Irp);
NTSTATUS DispatchCreate(IN PDEVICE_OBJECT DeviceObject, IN PIRP Irp);
NTSTATUS DispatchClose(IN PDEVICE_OBJECT DeviceObject, IN PIRP Irp);






NTSTATUS NTAPI IoCreateDriver(PUNICODE_STRING DriverName, PDRIVER_INITIALIZE InitializationFunction);





NTSTATUS DeengManualInit(IN PDRIVER_OBJECT DriverObject, IN PUNICODE_STRING RegistryPath)
{
    static const WCHAR dev_name[]  = L"\\Device\\deeng_mapped";
    static const WCHAR link_name[] = L"\\DosDevices\\deeng_mapped";
    UNICODE_STRING uDev, uLink;
    PDEVICE_OBJECT devObj = NULL;
    NTSTATUS status;

    UNREFERENCED_PARAMETER(RegistryPath);

    RtlInitUnicodeString(&uDev,  dev_name);
    RtlInitUnicodeString(&uLink, link_name);

    status = IoCreateDevice(DriverObject, 0, &uDev, FILE_DEVICE_UNKNOWN,
                            0, FALSE, &devObj);
    if (!NT_SUCCESS(status))
        return status;

    status = IoCreateSymbolicLink(&uLink, &uDev);
    if (!NT_SUCCESS(status))
    {
        IoDeleteDevice(devObj);
        return status;
    }

    DriverObject->MajorFunction[IRP_MJ_CREATE]         = DispatchCreate;
    DriverObject->MajorFunction[IRP_MJ_CLOSE]          = DispatchClose;
    DriverObject->MajorFunction[IRP_MJ_DEVICE_CONTROL] = DispatchIoctl;



    g_driver_object        = DriverObject;
    g_manual_device_object = devObj;
    return STATUS_SUCCESS;
}

static ULONG deeng_next_name_id(void)
{
    LARGE_INTEGER tsc;
    ULONG mix;
    KeQueryTickCount(&tsc);
    mix = (ULONG)tsc.QuadPart ^ (ULONG)(tsc.QuadPart >> 32);
    return ((ULONG)InterlockedIncrement(&g_device_name_counter) * 2654435761u) ^ mix;
}

static void deeng_build_random_names(PUNICODE_STRING device_name, PUNICODE_STRING symlink_name)
{




    static const WCHAR dev_fixed[] = L"\\Device\\deeng_mapped";
    static const WCHAR sym_fixed[] = L"\\DosDevices\\deeng_mapped";
    SIZE_T dev_len = sizeof(dev_fixed) / sizeof(WCHAR) - 1;
    SIZE_T sym_len = sizeof(sym_fixed) / sizeof(WCHAR) - 1;

    (void)deeng_next_name_id();

    RtlCopyMemory(g_random_device_name, dev_fixed, (dev_len + 1) * sizeof(WCHAR));
    RtlCopyMemory(g_random_symlink_name, sym_fixed, (sym_len + 1) * sizeof(WCHAR));

    device_name->Buffer = g_random_device_name;
    device_name->Length = (USHORT)(dev_len * sizeof(WCHAR));
    device_name->MaximumLength = device_name->Length + sizeof(WCHAR);

    symlink_name->Buffer = g_random_symlink_name;
    symlink_name->Length = (USHORT)(sym_len * sizeof(WCHAR));
    symlink_name->MaximumLength = symlink_name->Length + sizeof(WCHAR);
}

static PDRIVER_OBJECT deeng_allocate_stub_driver(void)
{
    PDRIVER_OBJECT stub = (PDRIVER_OBJECT)ExAllocatePoolWithTag(NonPagedPool, sizeof(DRIVER_OBJECT), 'gnEd');
    if (stub == NULL)
        return NULL;
    RtlZeroMemory(stub, sizeof(DRIVER_OBJECT));
    stub->Type = IO_TYPE_DRIVER;
    stub->Size = sizeof(DRIVER_OBJECT);
    return stub;
}

NTSTATUS deeng_dispatch_fake(ULONG ioctl_code, PVOID in_buffer, ULONG in_size, PVOID out_buffer, ULONG out_size, PULONG bytes_returned)
{
    IRP fake_irp;
    IO_STACK_LOCATION fake_stack;
    PVOID scratch;
    NTSTATUS status;
    ULONG max_size = in_size > out_size ? in_size : out_size;

    if (max_size == 0)
        max_size = 1;

    scratch = ExAllocatePoolWithTag(NonPagedPool, max_size, 'gnEd');
    if (scratch == NULL)
        return STATUS_INSUFFICIENT_RESOURCES;

    RtlZeroMemory(&fake_irp, sizeof(fake_irp));
    RtlZeroMemory(&fake_stack, sizeof(fake_stack));

    if (in_buffer != NULL && in_size > 0)
        RtlCopyMemory(scratch, in_buffer, in_size);

    fake_irp.AssociatedIrp.SystemBuffer = scratch;
    fake_irp.UserBuffer = scratch;
    fake_irp.Flags = ioctl_code;
    fake_irp.Tail.Overlay.CurrentStackLocation = &fake_stack;

    fake_stack.MajorFunction = IRP_MJ_DEVICE_CONTROL;
    fake_stack.Parameters.DeviceIoControl.IoControlCode = ioctl_code;
    fake_stack.Parameters.DeviceIoControl.InputBufferLength = in_size;
    fake_stack.Parameters.DeviceIoControl.OutputBufferLength = out_size;
    fake_stack.Parameters.DeviceIoControl.Type3InputBuffer = scratch;

    if (g_major_function[IRP_MJ_DEVICE_CONTROL] != NULL)
        status = g_major_function[IRP_MJ_DEVICE_CONTROL](g_manual_device_object, &fake_irp);
    else
        status = DispatchIoctl(g_manual_device_object, &fake_irp);

    if (out_buffer != NULL && out_size > 0)
        RtlCopyMemory(out_buffer, scratch, out_size);

    if (bytes_returned != NULL)
        *bytes_returned = (ULONG)fake_irp.IoStatus.Information;

    ExFreePoolWithTag(scratch, 'gnEd');
    return status;
}

__declspec(dllexport) NTSTATUS deeng_manual_entry(PVOID shared_region, ULONG size)
{
    p_deeng_manual_request req;

    if (shared_region == NULL || size < sizeof(deeng_manual_request))
        return STATUS_INVALID_PARAMETER;

    req = (p_deeng_manual_request)shared_region;

    if (req->magic != DEENG_MANUAL_MAGIC)
        return STATUS_INVALID_SIGNATURE;

    if ((ULONGLONG)req->in_size + (ULONGLONG)sizeof(deeng_manual_request) > size)
        return STATUS_BUFFER_TOO_SMALL;

    if ((ULONGLONG)req->out_size + (ULONGLONG)sizeof(deeng_manual_request) > size)
        return STATUS_BUFFER_TOO_SMALL;

    req->status = deeng_dispatch_fake(
        req->ioctl_code,
        req->data,
        req->in_size,
        req->data,
        req->out_size,
        &req->bytes_returned);

    return req->status;
}



void hideme(PDRIVER_OBJECT DriverObject)
{
#ifndef AMD64

	typedef struct _MODULE_ENTRY {
	LIST_ENTRY le_mod;
	DWORD  unknown[4];
	DWORD  base;
	DWORD  driver_start;
	DWORD  unk1;
	UNICODE_STRING driver_Path;
	UNICODE_STRING driver_Name;
} MODULE_ENTRY, *PMODULE_ENTRY;

	PMODULE_ENTRY pm_current;

	pm_current =  *((PMODULE_ENTRY*)((DWORD)DriverObject + 0x14));

	*((PDWORD)pm_current->le_mod.Blink)        = (DWORD) pm_current->le_mod.Flink;
	pm_current->le_mod.Flink->Blink            = pm_current->le_mod.Blink;
	HiddenDriver=TRUE;

#endif
}


int testfunction(int p1,int p2)
{
	DbgPrint("Hello\nParam1=%d\nParam2=%d\n",p1,p2);



	return 0x666;
}


void* functionlist[1];
char  paramsizes[1];
int registered=0;

#ifdef DEBUG1
VOID TestPassive(UINT_PTR param)
{
	DbgPrint("passive cpu call for cpu %d\n", KeGetCurrentProcessorNumber());
}


VOID TestDPC(IN struct _KDPC *Dpc, IN PVOID  DeferredContext, IN PVOID  SystemArgument1, IN PVOID  SystemArgument2)
{
	EFLAGS e=getEflags();

    DbgPrint("Defered cpu call for cpu %d (Dpc=%p  IF=%d IRQL=%d)\n", KeGetCurrentProcessorNumber(), Dpc, e.IF, KeGetCurrentIrql());
}
#endif


NTSTATUS DriverEntry(IN PDRIVER_OBJECT DriverObject,
	IN PUNICODE_STRING RegistryPath)
















{


	NTSTATUS        ntStatus;
	PVOID           BufDriverString = NULL, BufProcessEventString = NULL, BufThreadEventString = NULL;
	UNICODE_STRING  uszDriverString;

	UNICODE_STRING  uszProcessEventString;
	UNICODE_STRING	uszThreadEventString;
	PDEVICE_OBJECT  pDeviceObject;
	HANDLE reg = 0;
	OBJECT_ATTRIBUTES oa;

	UNICODE_STRING temp;
	char wbuf[100];
	WORD this_cs, this_ss, this_ds, this_es, this_fs, this_gs;
	ULONG cr4reg;



	criticalSection csTest;

	HANDLE Ultimap2Handle;


	KernelCodeStepping = 0;
	KernelWritesIgnoreWP = 0;

	if (DriverObject == NULL || RegistryPath == NULL || RegistryPath->Buffer == NULL || RegistryPath->Length == 0)
	{
		manually_mapped = TRUE;
	}



	this_cs = getCS();
	this_ss = getSS();
	this_ds = getDS();
	this_es = getES();
	this_fs = getFS();
	this_gs = getGS();

	temp.Buffer = (PWCH)wbuf;
	temp.Length = 0;
	temp.MaximumLength = 100;


	if (RegistryPath && !manually_mapped)
	{


		InitializeObjectAttributes(&oa, RegistryPath, OBJ_KERNEL_HANDLE, NULL, NULL);
		ntStatus = ZwOpenKey(&reg, KEY_QUERY_VALUE, &oa);
		if (ntStatus == STATUS_SUCCESS)
		{
			UNICODE_STRING A, B, C, D;
			PKEY_VALUE_PARTIAL_INFORMATION bufA, bufB, bufC, bufD;
			ULONG ActualSize;



			BufDriverString = ExAllocatePool(PagedPool, sizeof(KEY_VALUE_PARTIAL_INFORMATION) + 100);
			BufDeviceString = ExAllocatePool(PagedPool, sizeof(KEY_VALUE_PARTIAL_INFORMATION) + 100);
			BufProcessEventString = ExAllocatePool(PagedPool, sizeof(KEY_VALUE_PARTIAL_INFORMATION) + 100);
			BufThreadEventString = ExAllocatePool(PagedPool, sizeof(KEY_VALUE_PARTIAL_INFORMATION) + 100);

			bufA = BufDriverString;
			bufB = BufDeviceString;
			bufC = BufProcessEventString;
			bufD = BufThreadEventString;

			RtlInitUnicodeString(&A, L"A");
			RtlInitUnicodeString(&B, L"B");
			RtlInitUnicodeString(&C, L"C");
			RtlInitUnicodeString(&D, L"D");

			if (ntStatus == STATUS_SUCCESS)
				ntStatus = ZwQueryValueKey(reg, &A, KeyValuePartialInformation, bufA, sizeof(KEY_VALUE_PARTIAL_INFORMATION) + 100, &ActualSize);
			if (ntStatus == STATUS_SUCCESS)
				ntStatus = ZwQueryValueKey(reg, &B, KeyValuePartialInformation, bufB, sizeof(KEY_VALUE_PARTIAL_INFORMATION) + 100, &ActualSize);
			if (ntStatus == STATUS_SUCCESS)
				ntStatus = ZwQueryValueKey(reg, &C, KeyValuePartialInformation, bufC, sizeof(KEY_VALUE_PARTIAL_INFORMATION) + 100, &ActualSize);
			if (ntStatus == STATUS_SUCCESS)
				ntStatus = ZwQueryValueKey(reg, &D, KeyValuePartialInformation, bufD, sizeof(KEY_VALUE_PARTIAL_INFORMATION) + 100, &ActualSize);

			if (ntStatus == STATUS_SUCCESS)
			{

				RtlInitUnicodeString(&uszDriverString, (PCWSTR)bufA->Data);
				RtlInitUnicodeString(&uszDeviceString, (PCWSTR)bufB->Data);
				RtlInitUnicodeString(&uszProcessEventString, (PCWSTR)bufC->Data);
				RtlInitUnicodeString(&uszThreadEventString, (PCWSTR)bufD->Data);





			}
			else
			{
				ExFreePool(bufA);
				ExFreePool(bufB);
				ExFreePool(bufC);
				ExFreePool(bufD);


				ZwClose(reg);
				return STATUS_UNSUCCESSFUL;;
			}

		}
		else
		{

			return STATUS_UNSUCCESSFUL;;
		}
	}
	else if (!manually_mapped)
		loadedbydeengvm = TRUE;

	ntStatus = STATUS_SUCCESS;

	if (manually_mapped)
	{












		(void)IoCreateDriver(NULL, DeengManualInit);

		(void)deeng_shared_init();

		ntStatus = STATUS_SUCCESS;
		deeng_build_random_names(&uszDriverString, &uszDeviceString);
	}



	if (!loadedbydeengvm && !manually_mapped)
	{


#ifndef CETC



		ntStatus = IoCreateDevice(DriverObject,
			0,
			&uszDriverString,
			FILE_DEVICE_UNKNOWN,
			0,
			FALSE,
			&pDeviceObject);

		if (ntStatus != STATUS_SUCCESS)
		{

			ExFreePool(BufDriverString);
			ExFreePool(BufDeviceString);
			ExFreePool(BufProcessEventString);
			ExFreePool(BufThreadEventString);


			if (reg)
				ZwClose(reg);

			return ntStatus;
		}




		ntStatus = IoCreateSymbolicLink(&uszDeviceString, &uszDriverString);

		if (ntStatus != STATUS_SUCCESS)
		{


			IoDeleteDevice(pDeviceObject);

			ExFreePool(BufDriverString);
			ExFreePool(BufDeviceString);
			ExFreePool(BufProcessEventString);
			ExFreePool(BufThreadEventString);


			if (reg)
				ZwClose(reg);

			return ntStatus;
		}

#endif
	}







	g_major_function[IRP_MJ_CREATE] = DispatchCreate;
	g_major_function[IRP_MJ_CLOSE] = DispatchClose;
	g_major_function[IRP_MJ_DEVICE_CONTROL] = loadedbydeengvm ? (PDRIVER_DISPATCH)DispatchIoctlDEENGVM : DispatchIoctl;

	if (DriverObject != NULL)
	{
		if (!manually_mapped)
			DriverObject->DriverUnload = UnloadDriver;
		DriverObject->MajorFunction[IRP_MJ_CREATE] = DispatchCreate;
		DriverObject->MajorFunction[IRP_MJ_CLOSE] = DispatchClose;

		if (loadedbydeengvm)
			DriverObject->MajorFunction[IRP_MJ_DEVICE_CONTROL] = (PDRIVER_DISPATCH)DispatchIoctlDEENGVM;
		else
			DriverObject->MajorFunction[IRP_MJ_DEVICE_CONTROL] = DispatchIoctl;
	}

	if (g_driver_object == NULL)
		g_driver_object = DriverObject;






	if (manually_mapped && g_driver_object != NULL)
	{
		g_driver_object->MajorFunction[IRP_MJ_CREATE]         = DispatchCreate;
		g_driver_object->MajorFunction[IRP_MJ_CLOSE]          = DispatchClose;
		g_driver_object->MajorFunction[IRP_MJ_DEVICE_CONTROL] = DispatchIoctl;
	}




#ifndef CETC
	ProcessEventCount = 0;
	ExInitializeResourceLite(&ProcesslistR);
#endif

	CreateProcessNotifyRoutineEnabled = FALSE;


	ThreadEventCount = 0;

	processlist = NULL;

#ifndef AMD64

	cr4reg=(ULONG)getCR4();

	if ((cr4reg & 0x20)==0x20)
	{
		PTESize=8;
		PAGE_SIZE_LARGE=0x200000;
		MAX_PDE_POS=0xC0604000;
		MAX_PTE_POS=0xC07FFFF8;


	}
	else
	{
		PTESize=4;
		PAGE_SIZE_LARGE=0x400000;
		MAX_PDE_POS=0xC0301000;
		MAX_PTE_POS=0xC03FFFFC;
	}
#else
	PTESize = 8;
	PAGE_SIZE_LARGE = 0x200000;



	MAX_PTE_POS = 0xFFFFF6FFFFFFFFF8ULL;
	MAX_PDE_POS = 0xFFFFF6FB7FFFFFF8ULL;
#endif



#ifdef CETC
	DbgPrint("Going to initialice CETC\n");
	InitializeCETC();
#endif




	DbgPrint("Initializing debugger\n");
	debugger_initialize();



	DbgPrint("Cleaning up initialization buffers\n");
	if (BufDriverString)
	{
		ExFreePool(BufDriverString);
		BufDriverString = NULL;
	}

	if (BufProcessEventString)
	{
		ExFreePool(BufProcessEventString);
		BufProcessEventString = NULL;
	}

	if (BufThreadEventString)
	{
		ExFreePool(BufThreadEventString);
		BufThreadEventString = NULL;
	}

	if (reg)
	{
		ZwClose(reg);
		reg = 0;
	}








	if (!manually_mapped)

	{
		DWORD r[4];
		DWORD a;

		__cpuid(r, 0);
		DbgPrint("cpuid.0: r[1]=%x", r[1]);
		if (r[1] == 0x756e6547)
		{

			__cpuid(r, 1);

			a = r[0];

			cpu_stepping = a & 0xf;
			cpu_model = (a >> 4) & 0xf;
			cpu_familyID = (a >> 8) & 0xf;
			cpu_type = (a >> 12) & 0x3;
			cpu_ext_modelID = (a >> 16) & 0xf;
			cpu_ext_familyID = (a >> 20) & 0xff;

			cpu_model = cpu_model + (cpu_ext_modelID << 4);
			cpu_familyID = cpu_familyID + (cpu_ext_familyID << 4);

			vmx_init_dovmcall(1);
			setup_APIC_BASE();

		}
		else
		{
			DbgPrint("Not an intel cpu");
			if (r[1] == 0x68747541)
			{
				DbgPrint("This is an AMD\n");
				vmx_init_dovmcall(0);
			}

		}



	}

#ifdef DEBUG1
	{
		APIC y;

		DebugStackState x;
		DbgPrint("offset of LBR_Count=%d\n", (UINT_PTR)&x.LBR_Count - (UINT_PTR)&x);


		DbgPrint("Testing forEachCpu(...)\n");
		forEachCpu(TestDPC, NULL, NULL, NULL, NULL);

		DbgPrint("Testing forEachCpuAsync(...)\n");
		forEachCpuAsync(TestDPC, NULL, NULL, NULL, NULL);

		DbgPrint("Testing forEachCpuPassive(...)\n");
		forEachCpuPassive(TestPassive, 0);

		DbgPrint("LVT_Performance_Monitor=%x\n", (UINT_PTR)&y.LVT_Performance_Monitor - (UINT_PTR)&y);
	}
#endif

#ifdef DEBUG2
	DbgPrint("No exceptions test:");
	if (NoExceptions_Enter())
	{
		int o = 45678;
		int x = 0, r = 0;


		r = NoExceptions_CopyMemory(&x, (PVOID)0, sizeof(x));

		DbgPrint("o=%d x=%d r=%d", o, x, r);


		DbgPrint("Leaving NoExceptions mode");
		NoExceptions_Leave();
	}
#endif


	RtlInitUnicodeString(&temp, L"PsSuspendProcess");
	PsSuspendProcess = (PSSUSPENDPROCESS)MmGetSystemRoutineAddress(&temp);

	RtlInitUnicodeString(&temp, L"PsResumeProcess");
	PsResumeProcess = (PSSUSPENDPROCESS)MmGetSystemRoutineAddress(&temp);


    return STATUS_SUCCESS;
}


NTSTATUS DispatchCreate(IN PDEVICE_OBJECT DeviceObject,
                       IN PIRP Irp)
{


	LUID sedebugprivUID;
	sedebugprivUID.LowPart=SE_DEBUG_PRIVILEGE;
	sedebugprivUID.HighPart=0;

	Irp->IoStatus.Status = STATUS_UNSUCCESSFUL;



	if (SeSinglePrivilegeCheck(sedebugprivUID, UserMode))
	{
		Irp->IoStatus.Status = STATUS_SUCCESS;
#ifdef AMD64
#ifdef TOBESIGNED
		{
			NTSTATUS s=SecurityCheck();
			Irp->IoStatus.Status = s;
		}

#endif
#endif


	}
	else
	{
		DbgPrint("A process without SeDebugPrivilege tried to open the dbk driver\n");
		Irp->IoStatus.Status = STATUS_UNSUCCESSFUL;
	}

    Irp->IoStatus.Information=0;

    IoCompleteRequest(Irp, IO_NO_INCREMENT);
    return Irp->IoStatus.Status;
}


NTSTATUS DispatchClose(IN PDEVICE_OBJECT DeviceObject,
                       IN PIRP Irp)
{
    Irp->IoStatus.Status = STATUS_SUCCESS;
    Irp->IoStatus.Information=0;

    IoCompleteRequest(Irp, IO_NO_INCREMENT);
    return Irp->IoStatus.Status;
}





void UnloadDriver(PDRIVER_OBJECT DriverObject)
{
	cleanupDEENGVM();

	if (!debugger_stopDebugging())
	{
		DbgPrint("Can not unload the driver because of debugger\n");
		return;
	}

	debugger_shutdown();

	ultimap_disable();
	DisableUltimap2();
	UnregisterUltimapPMI();

	clean_APIC_BASE();

	NoExceptions_Cleanup();

	if ((CreateProcessNotifyRoutineEnabled) || (ImageNotifyRoutineLoaded))
	{
		PVOID x;
		UNICODE_STRING temp;

		RtlInitUnicodeString(&temp, L"PsRemoveCreateThreadNotifyRoutine");
		PsRemoveCreateThreadNotifyRoutine2 = (PSRCTNR)MmGetSystemRoutineAddress(&temp);

		RtlInitUnicodeString(&temp, L"PsRemoveCreateThreadNotifyRoutine");
		PsRemoveLoadImageNotifyRoutine2 = (PSRLINR)MmGetSystemRoutineAddress(&temp);

		RtlInitUnicodeString(&temp, L"ObOpenObjectByName");
		x=MmGetSystemRoutineAddress(&temp);

		DbgPrint("ObOpenObjectByName=%p\n",x);


		if ((PsRemoveCreateThreadNotifyRoutine2) && (PsRemoveLoadImageNotifyRoutine2))
		{
			DbgPrint("Stopping processwatch\n");

			if (CreateProcessNotifyRoutineEnabled)
			{
				DbgPrint("Removing process watch");
#if (NTDDI_VERSION >= NTDDI_VISTASP1)
				PsSetCreateProcessNotifyRoutineEx(CreateProcessNotifyRoutineEx,TRUE);
#else
				PsSetCreateProcessNotifyRoutine(CreateProcessNotifyRoutine,TRUE);
#endif


				DbgPrint("Removing thread watch");
				PsRemoveCreateThreadNotifyRoutine2(CreateThreadNotifyRoutine);
			}

			if (ImageNotifyRoutineLoaded)
				PsRemoveLoadImageNotifyRoutine2(LoadImageNotifyRoutine);
		}
		else return;
	}


	DbgPrint("Driver unloading\n");

    IoDeleteDevice(DriverObject->DeviceObject);

#ifdef CETC
#ifndef CETC_RELEASE
	UnloadCETC();
#endif
#endif

#ifndef CETC_RELEASE
	DbgPrint("DeviceString=%S\n",uszDeviceString.Buffer);
	{
		NTSTATUS r = IoDeleteSymbolicLink(&uszDeviceString);
		DbgPrint("IoDeleteSymbolicLink: %x\n", r);
	}
	ExFreePool(BufDeviceString);
#endif

	CleanProcessList();

	ExDeleteResourceLite(&ProcesslistR);

	RtlZeroMemory(&ProcesslistR, sizeof(ProcesslistR));

#if (NTDDI_VERSION >= NTDDI_VISTA)
	if (DRMHandle)
	{
		DbgPrint("Unregistering DRM handle");
		ObUnRegisterCallbacks(DRMHandle);
		DRMHandle = NULL;
	}
#endif
}
