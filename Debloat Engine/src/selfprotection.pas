unit selfprotection;

{$MODE Delphi}

interface

{$ifdef windows}
uses
  Windows, SysUtils, Classes;

procedure install_self_protection;
procedure uninstall_self_protection;
{$else}
interface
procedure install_self_protection;
procedure uninstall_self_protection;
implementation
procedure install_self_protection; begin end;
procedure uninstall_self_protection; begin end;
{$endif}

{$ifdef windows}
implementation

const
  advapi32 = 'advapi32.dll';
  kernel32mod = 'kernel32.dll';

  OWNER_SECURITY_INFORMATION = $00000001;
  DACL_SECURITY_INFORMATION = $00000004;
  PROTECTED_DACL_SECURITY_INFORMATION = $80000000;
  SE_FILE_OBJECT = 1;

  TRUSTEE_IS_SID = 0;
  TRUSTEE_IS_USER = 1;
  TRUSTEE_IS_GROUP = 2;
  TRUSTEE_IS_WELL_KNOWN_GROUP = 5;

  NO_MULTIPLE_TRUSTEE = 0;

  SET_ACCESS = 2;
  DENY_ACCESS = 3;

  SUB_CONTAINERS_AND_OBJECTS_INHERIT = 3;

  FILE_ALL_ACCESS = $001F01FF;
  FILE_LIST_DIRECTORY = $00000001;
  FILE_READ_DATA = $00000001;
  FILE_READ_ATTRIBUTES = $00000080;
  FILE_READ_EA = $00000008;
  SYNCHRONIZE = $00100000;
  READ_CONTROL = $00020000;
  STANDARD_RIGHTS_READ = READ_CONTROL;

  WinBuiltinUsersSid = 27;
  WinBuiltinAdministratorsSid = 26;
  WinLocalSystemSid = 22;

  process_strict_handle_check_policy = 11;

type
  SE_OBJECT_TYPE = DWORD;
  TRUSTEE_FORM = DWORD;
  TRUSTEE_TYPE = DWORD;
  MULTIPLE_TRUSTEE_OPERATION = DWORD;
  ACCESS_MODE = DWORD;
  WELL_KNOWN_SID_TYPE = DWORD;
  PPSID = ^PSID;

  PTRUSTEE_W = ^TRUSTEE_W;
  TRUSTEE_W = record
    pMultipleTrustee: PTRUSTEE_W;
    MultipleTrusteeOperation: MULTIPLE_TRUSTEE_OPERATION;
    TrusteeForm: TRUSTEE_FORM;
    TrusteeType: TRUSTEE_TYPE;
    ptstrName: LPWSTR;
  end;

  PEXPLICIT_ACCESS_W = ^EXPLICIT_ACCESS_W;
  EXPLICIT_ACCESS_W = record
    grfAccessPermissions: DWORD;
    grfAccessMode: ACCESS_MODE;
    grfInheritance: DWORD;
    Trustee: TRUSTEE_W;
  end;

  t_process_mitigation_strict_handle_check_policy = record
    Flags: DWORD;
  end;

var
  original_dir_sd: PSECURITY_DESCRIPTOR = nil;
  original_exe_sd: PSECURITY_DESCRIPTOR = nil;
  install_dir: WideString;
  exe_path: WideString;
  protection_active: Boolean = False;

function GetNamedSecurityInfoW(pObjectName: LPCWSTR; ObjectType: SE_OBJECT_TYPE;
  SecurityInfo: DWORD; ppsidOwner: Pointer; ppsidGroup: Pointer; ppDacl: Pointer;
  ppSacl: Pointer; ppSecurityDescriptor: Pointer): DWORD; stdcall;
  external advapi32 name 'GetNamedSecurityInfoW';

function SetNamedSecurityInfoW(pObjectName: LPWSTR; ObjectType: SE_OBJECT_TYPE;
  SecurityInfo: DWORD; psidOwner: PSID; psidGroup: PSID; pDacl: PACL;
  pSacl: PACL): DWORD; stdcall;
  external advapi32 name 'SetNamedSecurityInfoW';

function SetEntriesInAclW(cCountOfExplicitEntries: ULONG;
  pListOfExplicitEntries: Pointer; OldAcl: PACL; var NewAcl: PACL): DWORD; stdcall;
  external advapi32 name 'SetEntriesInAclW';

function CreateWellKnownSid(WellKnownSidType: WELL_KNOWN_SID_TYPE; DomainSid: PSID;
  pSid: PSID; var cbSid: DWORD): BOOL; stdcall;
  external advapi32 name 'CreateWellKnownSid';

function SetProcessMitigationPolicy(mitigation_policy: DWORD; lpBuffer: Pointer;
  dwLength: SIZE_T): BOOL; stdcall;
  external kernel32mod name 'SetProcessMitigationPolicy';

function build_sid(sid_type: DWORD): PSID;
var
  size: DWORD;
begin
  Result := nil;
  size := 0;
  CreateWellKnownSid(sid_type, nil, nil, size);
  if size = 0 then Exit;
  Result := PSID(LocalAlloc(LMEM_FIXED, size));
  if Result = nil then Exit;
  if not CreateWellKnownSid(sid_type, nil, Result, size) then
  begin
    LocalFree(HLOCAL(Result));
    Result := nil;
  end;
end;

function get_install_directory: WideString;
var
  buf: array[0..MAX_PATH] of WideChar;
  n, i: Integer;
begin
  Result := '';
  n := GetModuleFileNameW(0, @buf[0], MAX_PATH);
  if n <= 0 then Exit;
  Result := WideString(buf);
  i := Length(Result);
  while (i > 0) and (Result[i] <> '\') do Dec(i);
  if i > 0 then
    Result := Copy(Result, 1, i - 1);
end;

function get_exe_path: WideString;
var
  buf: array[0..MAX_PATH] of WideChar;
begin
  Result := '';
  if GetModuleFileNameW(0, @buf[0], MAX_PATH) > 0 then
    Result := WideString(buf);
end;

function backup_dacl(const path: WideString; var saved_sd: PSECURITY_DESCRIPTOR): Boolean;
var
  dacl: PACL;
  owner: PSID;
  group: PSID;
begin
  Result := False;
  saved_sd := nil;
  dacl := nil;
  owner := nil;
  group := nil;
  if GetNamedSecurityInfoW(PWideChar(path), SE_FILE_OBJECT,
       OWNER_SECURITY_INFORMATION or DACL_SECURITY_INFORMATION,
       @owner, @group, @dacl, nil, @saved_sd) = ERROR_SUCCESS then
    Result := True;
end;

function apply_locked_dacl(const path: WideString): Boolean;
var
  admins, system_sid, users_sid: PSID;
  ea: array[0..2] of EXPLICIT_ACCESS_W;
  new_acl: PACL;
  r: DWORD;
begin
  Result := False;
  admins := build_sid(WinBuiltinAdministratorsSid);
  system_sid := build_sid(WinLocalSystemSid);
  users_sid := build_sid(WinBuiltinUsersSid);
  if (admins = nil) or (system_sid = nil) or (users_sid = nil) then
  begin
    if admins <> nil then LocalFree(HLOCAL(admins));
    if system_sid <> nil then LocalFree(HLOCAL(system_sid));
    if users_sid <> nil then LocalFree(HLOCAL(users_sid));
    Exit;
  end;

  FillChar(ea, SizeOf(ea), 0);

  ea[0].grfAccessPermissions := FILE_ALL_ACCESS;
  ea[0].grfAccessMode := SET_ACCESS;
  ea[0].grfInheritance := SUB_CONTAINERS_AND_OBJECTS_INHERIT;
  ea[0].Trustee.TrusteeForm := TRUSTEE_IS_SID;
  ea[0].Trustee.TrusteeType := TRUSTEE_IS_GROUP;
  ea[0].Trustee.ptstrName := LPWSTR(admins);

  ea[1].grfAccessPermissions := FILE_ALL_ACCESS;
  ea[1].grfAccessMode := SET_ACCESS;
  ea[1].grfInheritance := SUB_CONTAINERS_AND_OBJECTS_INHERIT;
  ea[1].Trustee.TrusteeForm := TRUSTEE_IS_SID;
  ea[1].Trustee.TrusteeType := TRUSTEE_IS_USER;
  ea[1].Trustee.ptstrName := LPWSTR(system_sid);

  ea[2].grfAccessPermissions := FILE_LIST_DIRECTORY or FILE_READ_DATA or FILE_READ_ATTRIBUTES or FILE_READ_EA;
  ea[2].grfAccessMode := DENY_ACCESS;
  ea[2].grfInheritance := SUB_CONTAINERS_AND_OBJECTS_INHERIT;
  ea[2].Trustee.TrusteeForm := TRUSTEE_IS_SID;
  ea[2].Trustee.TrusteeType := TRUSTEE_IS_GROUP;
  ea[2].Trustee.ptstrName := LPWSTR(users_sid);

  FillChar(new_acl, SizeOf(new_acl), 0);
  if SetEntriesInAclW(3, @ea[0], nil, new_acl) = ERROR_SUCCESS then
  begin
    r := SetNamedSecurityInfoW(PWideChar(path), SE_FILE_OBJECT,
           DACL_SECURITY_INFORMATION or PROTECTED_DACL_SECURITY_INFORMATION,
           nil, nil, new_acl, nil);
    Result := r = ERROR_SUCCESS;
    LocalFree(HLOCAL(new_acl));
  end;

  LocalFree(HLOCAL(admins));
  LocalFree(HLOCAL(system_sid));
  LocalFree(HLOCAL(users_sid));
end;

function restore_dacl(const path: WideString; sd: PSECURITY_DESCRIPTOR): Boolean;
var
  dacl: PACL;
  present, defaulted: LongBool;
begin
  Result := False;
  if sd = nil then Exit;
  dacl := nil;
  present := False;
  defaulted := False;
  if GetSecurityDescriptorDacl(sd, @present, dacl, @defaulted) then
  begin
    if SetNamedSecurityInfoW(PWideChar(path), SE_FILE_OBJECT,
         DACL_SECURITY_INFORMATION, nil, nil, dacl, nil) = ERROR_SUCCESS then
      Result := True;
  end;
end;

procedure apply_strict_handle_policy;
var
  p: t_process_mitigation_strict_handle_check_policy;
begin
  p.Flags := 1 or 2;
  SetProcessMitigationPolicy(process_strict_handle_check_policy, @p, SizeOf(p));
end;

procedure install_self_protection;
begin
  if protection_active then Exit;
  install_dir := get_install_directory;
  exe_path := get_exe_path;
  if install_dir = '' then Exit;

  backup_dacl(install_dir, original_dir_sd);
  backup_dacl(exe_path, original_exe_sd);

  apply_locked_dacl(install_dir);
  apply_locked_dacl(exe_path);

  apply_strict_handle_policy;

  protection_active := True;
end;

procedure uninstall_self_protection;
begin
  if not protection_active then Exit;
  if (install_dir <> '') and (original_dir_sd <> nil) then
    restore_dacl(install_dir, original_dir_sd);
  if (exe_path <> '') and (original_exe_sd <> nil) then
    restore_dacl(exe_path, original_exe_sd);
  if original_dir_sd <> nil then
  begin
    LocalFree(HLOCAL(original_dir_sd));
    original_dir_sd := nil;
  end;
  if original_exe_sd <> nil then
  begin
    LocalFree(HLOCAL(original_exe_sd));
    original_exe_sd := nil;
  end;
  protection_active := False;
end;

initialization

finalization
  if protection_active then
    uninstall_self_protection;

{$endif}

end.
