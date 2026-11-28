#pragma once

#include <ntifs.h>




#define DEENG_SHARED_PROTOCOL_VERSION 1






#define DEENG_SHARED_SECTION_NAME L"\\BaseNamedObjects\\Global.D3DCompile.StateCache.v1"



#define DEENG_SHARED_SECTION_SIZE 0x1000



#define DEENG_SHARED_MAGIC 0x45454E47



#pragma pack(push, 1)
typedef struct _deeng_shared_request {
    volatile ULONG       magic;
    volatile ULONG       protocol_version;
    volatile LONG64      request_seq;
    volatile LONG64      response_seq;
    volatile ULONG       ioctl_code;
    volatile ULONG       in_size;
    volatile ULONG       out_size_cap;
    volatile ULONG       out_size_actual;
    volatile NTSTATUS    status;
    volatile ULONG       reserved;
    UCHAR                data[DEENG_SHARED_SECTION_SIZE - 48];
} deeng_shared_request;
#pragma pack(pop)

C_ASSERT(sizeof(deeng_shared_request) == DEENG_SHARED_SECTION_SIZE);





NTSTATUS deeng_shared_init(void);




VOID deeng_shared_shutdown(void);
