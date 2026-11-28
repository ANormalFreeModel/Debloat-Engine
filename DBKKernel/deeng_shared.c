#include "deeng_shared.h"

extern NTSTATUS deeng_dispatch_fake(
    ULONG ioctl_code,
    PVOID in_buffer, ULONG in_size,
    PVOID out_buffer, ULONG out_size,
    PULONG bytes_returned);






NTSTATUS NTAPI MmMapViewInSystemSpace(PVOID Section, PVOID *MappedBase, PSIZE_T ViewSize);
NTSTATUS NTAPI MmUnmapViewInSystemSpace(PVOID MappedBase);
extern POBJECT_TYPE *MmSectionObjectType;

static HANDLE  g_section = NULL;
static PVOID   g_section_object = NULL;
static PVOID   g_mapped_view = NULL;
static SIZE_T  g_mapped_size = 0;
static deeng_shared_request* g_shared = NULL;
static HANDLE  g_worker_handle = NULL;
static PETHREAD g_worker_thread = NULL;
static volatile LONG g_worker_stop = 0;
static volatile LONG g_init_done = 0;

static VOID deeng_shared_worker(PVOID ctx)
{
    LONG64 last_seen_seq = 0;
    LARGE_INTEGER sleep_quantum;
    ULONG local_bytes_returned = 0;

    UNREFERENCED_PARAMETER(ctx);




    sleep_quantum.QuadPart = -5000;

    while (InterlockedCompareExchange(&g_worker_stop, 0, 0) == 0)
    {
        if (g_shared != NULL &&
            g_shared->magic == DEENG_SHARED_MAGIC &&
            g_shared->protocol_version == DEENG_SHARED_PROTOCOL_VERSION)
        {
            LONG64 cur_seq = g_shared->request_seq;
            if (cur_seq != last_seen_seq && cur_seq != g_shared->response_seq)
            {
                ULONG in_sz = g_shared->in_size;
                ULONG out_cap = g_shared->out_size_cap;
                ULONG data_cap = (ULONG)sizeof(g_shared->data);



                if (in_sz > data_cap)  in_sz = data_cap;
                if (out_cap > data_cap) out_cap = data_cap;

                local_bytes_returned = 0;
                g_shared->status = deeng_dispatch_fake(
                    g_shared->ioctl_code,
                    g_shared->data, in_sz,
                    g_shared->data, out_cap,
                    &local_bytes_returned);
                g_shared->out_size_actual = local_bytes_returned;



                KeMemoryBarrier();

                g_shared->response_seq = cur_seq;
                last_seen_seq = cur_seq;
            }
        }

        KeDelayExecutionThread(KernelMode, FALSE, &sleep_quantum);
    }

    PsTerminateSystemThread(STATUS_SUCCESS);
}

NTSTATUS deeng_shared_init(void)
{
    UNICODE_STRING name;
    OBJECT_ATTRIBUTES oa;
    LARGE_INTEGER sect_size;
    NTSTATUS status;
    PVOID kernel_base = NULL;
    SIZE_T view_sz = DEENG_SHARED_SECTION_SIZE;
    OBJECT_ATTRIBUTES thread_oa;



    if (InterlockedCompareExchange(&g_init_done, 1, 0) != 0)
        return STATUS_SUCCESS;

    RtlInitUnicodeString(&name, DEENG_SHARED_SECTION_NAME);






    InitializeObjectAttributes(&oa, &name,
        OBJ_KERNEL_HANDLE | OBJ_CASE_INSENSITIVE,
        NULL, NULL);

    sect_size.QuadPart = DEENG_SHARED_SECTION_SIZE;

    status = ZwCreateSection(&g_section,
        SECTION_ALL_ACCESS,
        &oa,
        &sect_size,
        PAGE_READWRITE,
        SEC_COMMIT,
        NULL);

    if (!NT_SUCCESS(status))
    {
        g_section = NULL;
        g_init_done = 0;
        return status;
    }






    status = ObReferenceObjectByHandle(g_section, 0, NULL, KernelMode,
        &g_section_object, NULL);

    if (!NT_SUCCESS(status))
    {
        ZwClose(g_section);
        g_section = NULL;
        g_init_done = 0;
        return status;
    }

    status = MmMapViewInSystemSpace(g_section_object, &kernel_base, &view_sz);
    if (!NT_SUCCESS(status))
    {
        ObDereferenceObject(g_section_object);
        g_section_object = NULL;
        ZwClose(g_section);
        g_section = NULL;
        g_init_done = 0;
        return status;
    }

    g_mapped_view = kernel_base;
    g_mapped_size = view_sz;
    g_shared = (deeng_shared_request*)kernel_base;
    RtlZeroMemory(g_shared, sizeof(deeng_shared_request));
    g_shared->magic = DEENG_SHARED_MAGIC;
    g_shared->protocol_version = DEENG_SHARED_PROTOCOL_VERSION;

    InitializeObjectAttributes(&thread_oa, NULL, OBJ_KERNEL_HANDLE, NULL, NULL);
    InterlockedExchange(&g_worker_stop, 0);

    status = PsCreateSystemThread(&g_worker_handle,
        THREAD_ALL_ACCESS,
        &thread_oa,
        NULL,
        NULL,
        deeng_shared_worker,
        NULL);

    if (!NT_SUCCESS(status))
    {
        MmUnmapViewInSystemSpace(g_mapped_view);
        ObDereferenceObject(g_section_object);
        ZwClose(g_section);
        g_section = NULL;
        g_section_object = NULL;
        g_mapped_view = NULL;
        g_shared = NULL;
        g_init_done = 0;
        return status;
    }







    return STATUS_SUCCESS;
}

VOID deeng_shared_shutdown(void)
{



    if (g_worker_handle != NULL)
    {
        InterlockedExchange(&g_worker_stop, 1);
        ZwClose(g_worker_handle);
        g_worker_handle = NULL;
    }

    if (g_mapped_view != NULL)
    {
        MmUnmapViewInSystemSpace(g_mapped_view);
        g_mapped_view = NULL;
        g_mapped_size = 0;
        g_shared = NULL;
    }

    if (g_section_object != NULL)
    {
        ObDereferenceObject(g_section_object);
        g_section_object = NULL;
    }

    if (g_section != NULL)
    {
        ZwClose(g_section);
        g_section = NULL;
    }

    InterlockedExchange(&g_init_done, 0);
}
