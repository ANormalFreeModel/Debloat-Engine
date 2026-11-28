





























































































#define CS_PROCESSLIST  0

#define CS_OPENPROCESS  2
#define CS_AddAddress  3
#define CS_UpdateList 4
#define CS_SetConfig 5
#define CS_ClearRecordList 6
#define CS_ChangeValueOfAddress 7
#define CS_FreezeAddress 8
#define CS_ReadProcessMemory 9
#define CS_WriteProcessMemory 10
#define CS_FirstScan 11
#define CS_CancelScan 14
#define CS_SetTimerSpeed 16

#define CS_PASSWORD		30
#define CS_KERNELDATA	31
#define CS_TERMINATESERVER 252

#define SC_PROCESSLISTITEM 2
#define SC_ENDPROCESSLIST 3
#define SC_OPENPROCESSSUCCESS 4
#define SC_OPENPROCESSFAILED 5
#define SC_AddressReceived 6
#define SC_ValueList 7
#define SC_ValueListDone 8
#define SC_ReadProcessMemoryResult 11
#define SC_WriteProcessMemoryResult 12
#define SC_ScanResultCount 13
#define SC_ScanResult 14

#define SC_UpdateProgressbar 16

HANDLE TdiHandleTransport;
PFILE_OBJECT FileObjectTransport;
HANDLE TdiHandleConnection;
PFILE_OBJECT FileObjectConnection;
HANDLE ListenThread;
BOOLEAN StopListener,connected;
KEVENT ListenerStopped;

PIRP AcceptIRP;
KEVENT AcceptIRPComplete;
PDEVICE_OBJECT pTdiDevice;
IO_STATUS_BLOCK AcceptIRPIoStatusBlock;
KEVENT TdiListenCompleteEvent;

NTSTATUS TdiFuncs_OpenTransportAddress(PHANDLE pTdiHandle, PFILE_OBJECT *pFileObject);
NTSTATUS TdiFuncs_OpenConnection(PHANDLE pTdiHandle, PFILE_OBJECT *pFileObject);
NTSTATUS TdiFuncs_AssociateTransportAndConnection(HANDLE hTransportAddress, PFILE_OBJECT pfoConnection);
NTSTATUS TdiFuncs_DisAssociateTransportAndConnection(PFILE_OBJECT pfoConnection);
NTSTATUS TdiFuncs_SetEventHandler(PFILE_OBJECT pfoTdiFileObject, LONG InEventType, PVOID InEventHandler, PVOID InEventContext);
NTSTATUS TdiFuncs_Listen(PFILE_OBJECT pfoConnection);
NTSTATUS TdiFuncs_Receive(PFILE_OBJECT pfoConnection, PVOID pBuffer, UINT uiReceiveLength, UINT *pDataReceived);
NTSTATUS TdiFuncs_Send(PFILE_OBJECT pfoConnection, PVOID pData, UINT uiSendLength, UINT *pDataSent);
NTSTATUS TdiFuncs_Disconnect(PFILE_OBJECT pfoConnection);
void InitServer(void);
BOOLEAN Listen();
BOOLEAN Disconnect();
BOOLEAN Send(PVOID Buffer,ULONG size);
BOOLEAN Receive(PVOID Buffer,ULONG size);

HANDLE SendEvent;