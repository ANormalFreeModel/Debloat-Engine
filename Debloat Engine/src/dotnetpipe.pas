unit DotNetPipe;

{$mode objfpc}{$H+}

interface

{$ifdef jni}

uses unixporthelper, Unix, Classes, SysUtils, syncobjs, NewKernelHandler, Globals;

{$else}

uses
  {$ifdef darwin}
  macport, mactypes,
  {$endif}
  {$ifdef windows}
  jwawindows, windows,
  {$endif}
  Classes, SysUtils, CEFuncProc, syncobjs, guisafecriticalsection, NewKernelHandler, Globals, maps;
  {$endif}

type
  t_dot_net_domain = record
    h_domain: uint64;
    Name: widestring;
  end;
  t_dot_net_domain_array = array of t_dot_net_domain;

  t_dot_net_module = record
    hModule: uint64;
    baseaddress: uint64;
    Name: widestring;
  end;
  t_dot_net_module_array = array of t_dot_net_module;

  t_dot_net_type_def = record
    token: dword;
    Name: widestring;
    flags: dword;
    extends: dword;
  end;
  t_dot_net_type_def_array = array of t_dot_net_type_def;

  t_native_code = record
    address: uint64;
    size: dword;
  end;

  t_dot_net_method = record
    token: dword;
    Name: widestring;

    attributes: dword;
    implflags: dword;

    ilc_ode: uint64;
    native_code: uint64;
    secondary_native_code: array of t_native_code;
  end;

  t_dot_net_method_array = array of t_dot_net_method;

  t_dot_net_method_parameter = record
    Name: widestring;
    ctype: dword;
    sequencenr: dword;
  end;

  t_dot_net_method_parameters = array of t_dot_net_method_parameter;

  t_type_def_info = record
    token: dword;
    module: uint64;
  end;

  TFieldInfo = record
    token: dword;
    offset: dword;
    fieldtype: dword;
    Name: widestring;
    field_type_class_name: widestring;
    attribs: dword;
    isStatic: boolean;
  end;

  TTypeData = record
    objecttype: dword;
    elementtype: dword;
    countoffset, elementsize, firstelementoffset: ulong32;

    ClassName: widestring;
    fields: array of TFieldInfo;
  end;
  PTypeData = ^TTypeData;

  t_address_data = record
    startaddress: ptruint;
    typedata: TTypeData;
  end;

type
  COR_TYPEID = record
    token1: QWORD;
    token2: QWORD;
  end;

  t_dot_net_object = record
    startaddress: qword;
    size: dword;
    typeid: COR_TYPEID;
    ClassName: pwidechar;
  end;
  p_dot_net_object = ^t_dot_net_object;

  tdotnet_object_list = tmap;

  t_dot_net_pipe = class
  private
    pipe: THandle;
    fConnected: boolean;
    fAttached: boolean;
    f_supports_dot_net4_5: boolean;

    pHandle: THandle;
    pipecs: t_gui_safe_critical_section;
    procedure Read(var o; size: integer);
    procedure Write(const o; size: integer);
    procedure read_type_data(var typedata: TTypeData);
  public
    constructor Create;
    destructor Destroy; override;

    function Connect(processid: dword; is64bit: boolean; timeout: dword = 10000): boolean;
    procedure disconnect;

    procedure release_object(hObject: uint64);
    procedure enum_domains(var domains: t_dot_net_domain_array);
    procedure enum_module_list(h_domain: uint64; var Modules: t_dot_net_module_array);
    procedure enum_type_defs(hModule: uint64; var type_defs: t_dot_net_type_def_array);
    procedure get_method_parameters(hModule: uint64; methoddef: DWORD;
      var method_parameters: t_dot_net_method_parameters);
    procedure get_type_def_methods(hModule: uint64; typedef: DWORD;
      var Methods: t_dot_net_method_array);
    procedure get_type_def_data(hModule: uint64; typedef: DWORD; var fielddata: TTypeData);
    procedure get_type_def_parent(hModule: uint64; typedef: DWORD;
      var parentinfo: t_type_def_info);
    procedure get_address_data(address: uint64; var addressdata: t_address_data);
    function enum_all_objects: tdotnet_object_list;
    procedure enum_all_objects_of_type(hModule: uint64; typedef: DWORD; list: TList);
    procedure free_net_object_list(list: tdotnet_object_list);
  published
    property Connected: boolean read fConnected;
    property Attached: boolean read fAttached;
    property supports_dot_net4_5: boolean read f_supports_dot_net4_5;
  end;

implementation

uses DotNetTypes, networkInterfaceApi;

const
  CMD_TARGETPROCESS = 0;
  CMD_CLOSEPROCESSANDQUIT = 1;
  CMD_RELEASEOBJECTHANDLE = 2;
  CMD_ENUMDOMAINS = 3;
  CMD_ENUMMODULELIST = 4;
  CMD_ENUMTYPEDEFS = 5;
  CMD_GETTYPEDEFMETHODS = 6;
  CMD_GETADDRESSDATA = 7;
  CMD_GETALLOBJECTS = 8;
  CMD_GETTYPEDEFFIELDS = 9;
  CMD_GETMETHODPARAMETERS = 10;
  CMD_GETTYPEDEFPARENT = 11;
  CMD_GETALLOBJECTSOFTYPE = 12;

procedure t_dot_net_pipe.free_net_object_list(list: tdotnet_object_list);
var
  i: TMapIterator;
  o: p_dot_net_object;
begin
  i := TMapIterator.Create(list);
  i.First;
  while not i.EOM do
  begin
    o := i.DataPtr;
    if o^.ClassName <> nil then
    begin
      FreeMemAndNil(o^.ClassName);

    end;

    i.Next;
  end;

  FreeAndNil(i);
  FreeAndNil(list);
end;

function t_dot_net_pipe.enum_all_objects: tdotnet_object_list;
var
  msg: byte;
  r: tdotnet_object_list;

  done: boolean = False;

  o: t_dot_net_object;
  stringlength: DWORD;
begin
  if not fconnected then exit(nil);

  msg := CMD_GETALLOBJECTS;

  r := tdotnet_object_list.Create(itu8, sizeof(t_dot_net_object));

  pipecs.enter;
  try
    Write(msg, sizeof(msg));

    while not done do
    begin

      Read(o.startaddress, sizeof(o.startaddress));
      Read(o.size, sizeof(o.size));
      Read(o.typeid, sizeof(o.typeid));
      Read(stringlength, sizeof(stringlength));
      getmem(o.ClassName, stringlength + 4);
      Read(o.ClassName^, stringlength);
      o.ClassName[stringlength div 2] := #0;

      if (o.startaddress = 0) and (o.size = 0) and (o.typeid.token1 = 0) and
        (o.typeid.token2 = 0) and (stringlength = 0) then
      begin
        break;
      end;

      r.Add(o.startaddress, o);
    end;

  finally
    pipecs.Leave;
  end;

  Result := r;
end;

procedure t_dot_net_pipe.enum_all_objects_of_type(hModule: uint64; typedef: DWORD; list: TList);
var
  msg: packed record
    command: byte;
    hModule: uint64;
    typedef: uint32;
    end;
  msgsize: integer;

  a: qword;
begin
  list.Clear;
  if not fConnected then
    exit;

  msg.command := CMD_GETALLOBJECTSOFTYPE;
  msg.hModule := hModule;
  msg.typedef := typedef;

  pipecs.enter;
  try
    msgsize := sizeof(msg);
    Write(msg, msgsize);

    repeat
      Read(a, 8);
      if a <> 0 then
        list.Add(pointer(a));
    until a = 0;
  finally
    pipecs.leave;
  end;

end;

procedure t_dot_net_pipe.read_type_data(var typedata: TTypeData);
var
  classnamesize: dword;
  cname: pwidechar;

  fieldnamesize: dword;
  fieldname: pwidechar;

  fieldcount: ulong32;
  i, j, k: integer;

  fi: TFieldInfo;
  inserted: boolean;
begin
  Read(typedata.objecttype, sizeof(typedata.objecttype));

  if typedata.objecttype = $ffffffff then exit;

  if (typedata.objecttype = ELEMENT_TYPE_ARRAY) or (typedata.objecttype = ELEMENT_TYPE_SZARRAY) then
  begin
    typedata.ClassName := 'Array';
    Read(typedata.elementtype, sizeof(typedata.elementtype));
    Read(typedata.countoffset, sizeof(typedata.countoffset));
    Read(typedata.elementsize, sizeof(typedata.elementsize));
    Read(typedata.firstelementoffset, sizeof(typedata.firstelementoffset));
    if typedata.elementtype = $FFFFFFFF then
    begin
      typedata.elementtype := ELEMENT_TYPE_VOID;
      typedata.elementsize := 0;
    end;
  end
  else
  begin
    Read(classnamesize, sizeof(classnamesize));
    if classnamesize > 0 then
    begin
      getmem(cname, classnamesize + 4);
      Read(cname[0], classnamesize);
      cname[classnamesize div 2] := #0;
      typedata.ClassName := cname;

      FreeMemAndNil(cname);
    end;

    Read(fieldcount, sizeof(fieldcount));
    setlength(typedata.fields, fieldcount);

    for i := 0 to fieldcount - 1 do
    begin
      Read(fi.token, sizeof(dword));
      Read(fi.offset, sizeof(dword));
      Read(fi.fieldtype, sizeof(dword));

      Read(fi.attribs, sizeof(dword));

      fi.isStatic := (fi.attribs and fd_static) = fd_static;

      Read(fieldnamesize, sizeof(fieldnamesize));
      getmem(fieldname, fieldnamesize + 4);
      Read(fieldname[0], fieldnamesize);
      fieldname[fieldnamesize div 2] := #0;
      fi.Name := fieldname;
      FreeMemAndNil(fieldname);

      Read(classnamesize, sizeof(classnamesize));
      getmem(cname, classnamesize + 4);
      Read(cname[0], classnamesize);
      cname[classnamesize div 2] := #0;
      fi.field_type_class_name := cname;
      FreeMemAndNil(cname);

      inserted := False;
      for j := 0 to i - 1 do
      begin
        if fi.offset < typedata.fields[j].offset then
        begin

          for k := i - 1 downto j do
            typedata.fields[k + 1] := typedata.fields[k];

          typedata.fields[j] := fi;
          inserted := True;
          break;
        end;
      end;
      if not inserted then
        typedata.fields[i] := fi;

    end;
  end;
end;

procedure t_dot_net_pipe.get_type_def_parent(hModule: uint64; typedef: DWORD;
  var parentinfo: t_type_def_info);
var
  msg: packed record
    command: byte;
    hModule: uint64;
    typedef: uint32;
    end;
  msgsize: integer;
begin
  if not fConnected then
  begin
    parentinfo.module := 0;
    parentinfo.token := 0;
    exit;
  end;

  msg.command := CMD_GETTYPEDEFPARENT;
  msg.hModule := hModule;
  msg.typedef := typedef;
  pipecs.enter;
  try
    msgsize := sizeof(msg);
    Write(msg, msgsize);
    Read(parentinfo.module, 8);
    Read(parentinfo.token, 8);
  finally
    pipecs.leave;
  end;

end;

procedure t_dot_net_pipe.get_type_def_data(hModule: uint64; typedef: DWORD;
  var fielddata: TTypeData);
var
  msg: packed record
    command: byte;
    hModule: uint64;
    typedef: uint32;
    end;
  msgsize: integer;
begin
  if not fConnected then
  begin
    fielddata.ClassName := '';
    setlength(fielddata.fields, 0);
    exit;
  end;

  msg.command := CMD_GETTYPEDEFFIELDS;
  msg.hModule := hModule;
  msg.typedef := typedef;

  pipecs.enter;
  try
    msgsize := sizeof(msg);
    Write(msg, msgsize);
    read_type_data(fielddata);
  finally
    pipecs.leave;
  end;

end;

procedure t_dot_net_pipe.get_address_data(address: uint64; var addressdata: t_address_data);
var
  msg: packed record
    command: byte;
    address: uint64;
    end;
begin
  if not fConnected then
  begin
    addressdata.startaddress := 0;
    addressdata.typedata.ClassName := '';
    setlength(addressdata.typedata.fields, 0);
    exit;
  end;

  msg.command := CMD_GETADDRESSDATA;
  msg.address := address;

  pipecs.enter;
  try
    Write(msg, sizeof(msg));

    Read(addressdata.startaddress, sizeof(addressdata.startaddress));
    if addressdata.startaddress <> 0 then
      read_type_data(addressdata.typedata);

  finally
    pipecs.leave;
  end;
end;

procedure t_dot_net_pipe.get_method_parameters(hModule: uint64; methoddef: DWORD;
  var method_parameters: t_dot_net_method_parameters);
var
  msg: packed record
    command: byte;
    hModule: uint64;
    methoddef: dword;
    end;
  msgsize: integer;

  Count: dword;
  paramnamesize: dword;
  paramname: pwidechar;

  fieldtype: dword;
  sequencenr: dword;
  i, j, k: integer;
  temp: t_dot_net_method_parameter;
begin
  msg.command := CMD_GETMETHODPARAMETERS;
  msg.hModule := hmodule;
  msg.methoddef := methoddef;
  pipecs.enter;
  try
    msgsize := sizeof(msg);
    Write(msg, msgsize);

    Read(Count, sizeof(Count));
    setlength(method_parameters, Count);

    for i := 0 to Count - 1 do
    begin

      Read(paramnamesize, sizeof(paramnamesize));
      getmem(paramname, paramnamesize + 4);
      try
        Read(paramname[0], paramnamesize);
        paramname[paramnamesize div 2] := #0;
        temp.Name := paramname;
      finally
        FreeMemAndNil(paramname);
      end;

      Read(temp.ctype, sizeof(temp.ctype));
      Read(temp.sequencenr, sizeof(temp.sequencenr));

      if (paramnamesize = 0) and (temp.sequencenr = $ffffffff) then continue;

      for j := 0 to i - 1 do
      begin
        if temp.sequencenr < method_parameters[j].sequencenr then
        begin

          for k := i downto j + 1 do
            method_parameters[k] := method_parameters[k - 1];

          method_parameters[j] := temp;
          temp.ctype := $FFFFFFFF;
          break;
        end;
      end;

      if temp.ctype <> $FFFFFFFF then
        method_parameters[i] := temp;
    end;
  finally
    pipecs.leave;
  end;

end;

procedure t_dot_net_pipe.get_type_def_methods(hModule: uint64; typedef: DWORD;
  var Methods: t_dot_net_method_array);
var
  msg: packed record
    command: byte;
    hModule: uint64;
    typedef: dword;
    end;

  numberofmethods: ULONG;
  i, j: integer;

  mname: pwidechar;
  methodnamesize: dword;

  secondary_code_blocks: ULONG32;
  msgsize: integer;
begin
  if not fConnected then
  begin
    setlength(Methods, 0);
    exit;
  end;

  msg.command := CMD_GETTYPEDEFMETHODS;
  msg.hModule := hModule;
  msg.typedef := typedef;

  pipecs.enter;
  try
    msgsize := sizeof(msg);
    Write(msg, msgsize);

    Read(numberofmethods, sizeof(numberofmethods));
    setlength(methods, numberofmethods);
    for i := 0 to numberofmethods - 1 do
    begin
      Read(methods[i].token, sizeof(methods[i].token));

      Read(methodnamesize, sizeof(methodnamesize));
      getmem(mname, methodnamesize + 4);
      try
        Read(mname[0], methodnamesize);
        mname[methodnamesize div 2] := #0;
        methods[i].Name := mname;
      finally
        FreeMemAndNil(mname);
      end;

      Read(methods[i].attributes, sizeof(methods[i].attributes));
      Read(methods[i].implflags, sizeof(methods[i].implflags));

      Read(methods[i].ilc_ode, sizeof(methods[i].ilc_ode));
      Read(methods[i].native_code, sizeof(methods[i].native_code));
      Read(secondary_code_blocks, sizeof(secondary_code_blocks));
      setlength(methods[i].secondary_native_code, secondary_code_blocks);
      for j := 0 to secondary_code_blocks - 1 do
        Read(methods[i].secondary_native_code[j], sizeof(t_native_code));
    end;

  finally
    pipecs.leave;
  end;
end;

procedure t_dot_net_pipe.enum_type_defs(hModule: uint64; var type_defs: t_dot_net_type_def_array);
var
  msg: packed record
    command: byte;
    hModule: uint64;
    end;

  number_of_type_defs: DWORD;
  i: integer;
  typedefnamesize: dword;
  typedefname: pwidechar;
begin
  if not fConnected then
  begin
    setlength(type_defs, 0);
    exit;
  end;

  msg.command := CMD_ENUMTYPEDEFS;
  msg.hModule := hModule;

  pipecs.enter;
  try
    Write(msg, sizeof(msg));

    Read(number_of_type_defs, sizeof(number_of_type_defs));

    setlength(type_defs, number_of_type_defs);

    for i := 0 to number_of_type_defs - 1 do
    begin
      Read(type_defs[i].token, sizeof(ULONG32));
      Read(typedefnamesize, sizeof(typedefnamesize));
      getmem(typedefname, typedefnamesize + 4);

      try
        Read(typedefname[0], typedefnamesize);
        typedefname[typedefnamesize div 2] := #0;

        type_defs[i].Name := typedefname;
        Read(type_defs[i].flags, sizeof(type_defs[i].flags));
        Read(type_defs[i].extends, sizeof(type_defs[i].extends));
      finally
        FreeMemAndNil(typedefname);
      end;
    end;

  finally
    pipecs.leave;
  end;
end;

procedure t_dot_net_pipe.enum_module_list(h_domain: uint64; var Modules: t_dot_net_module_array);
var
  msg: packed record
    command: byte;
    h_domain: uint64;
    end;

  NumberOfModules: DWORD;

  Name: pwidechar;
  namelength: ULONG32;
  i, j: integer;
  temp: t_dot_net_module;

  _windir: pchar;
  windir: string;
begin
  {$ifdef windows}
  if not fconnected then
  begin
    setlength(modules,0);
    exit;
  end;

  msg.command:=CMD_ENUMMODULELIST;
  msg.h_domain:=h_domain;
  pipecs.enter;
  try
    write(msg, sizeof(msg));

    read(NumberOfModules, sizeof(NumberOfModules));
    setlength(modules, NumberOfModules);
    for i:=0 to NumberOfModules-1 do
    begin
      read(Modules[i].hModule, sizeof(UINT64));
      read(Modules[i].baseaddress, sizeof(UINT64));
      read(namelength, sizeof(namelength));
      getmem(name, namelength+4);
      try
        Read(name[0], namelength);
        name[namelength div 2]:=#0;
        Modules[i].name:=name;
      finally
        FreeMemAndNil(name);
      end;

    end;

  finally
    pipecs.leave;
  end;

  getmem(_windir,256);
  GetWindowsDirectory(_windir, 255);
  windir:=lowercase(_windir);
  FreeMemAndNil(_windir);

  for i:=0 to length(modules)-1 do
  begin
    if pos(windir, lowercase(modules[i].name))=0 then
    begin

      temp:=modules[i];
      for j:=i downto 1 do
        modules[j]:=modules[j-1];

      modules[0]:=temp;
    end;
  end;

  for i:=0 to length(modules)-1 do
  begin
    if ExtractFileExt(lowercase(modules[i].name))='.exe' then
    begin

      temp:=modules[i];
      for j:=i downto 1 do
        modules[j]:=modules[j-1];

      modules[0]:=temp;
    end;
  end;
  {$endif}

end;

procedure t_dot_net_pipe.enum_domains(var domains: t_dot_net_domain_array);
var
  msg: packed record
    command: byte;
    end;

  number_of_domains: uint32;
  i: integer;

  namelength: ULONG32;
  Name: pwidechar;
begin
  if not fConnected then
  begin
    setlength(domains, 0);
    exit;
  end;

  msg.command := CMD_ENUMDOMAINS;

  pipecs.enter;
  try
    Write(msg, sizeof(msg));
    Read(number_of_domains, sizeof(number_of_domains));

    setlength(domains, number_of_domains);

    for i := 0 to number_of_domains - 1 do
    begin
      Read(domains[i].h_domain, sizeof(uint64));
      Read(namelength, sizeof(namelength));

      getmem(Name, namelength + 4);
      try
        Read(Name[0], namelength);
        Name[namelength div 2] := #0;

        domains[i].Name := Name;
      finally
        FreeMemAndNil(Name);
      end;
    end;
  finally
    pipecs.leave;
  end;
end;

procedure t_dot_net_pipe.release_object(hObject: uint64);
var
  msg: packed record
    command: byte;
    hobject: uint64;
    end;
begin
  msg.command := CMD_RELEASEOBJECTHANDLE;
  msg.hobject := hobject;

  pipecs.enter;
  try
    Write(msg, sizeof(msg));
  finally
    pipecs.leave;
  end;
end;

procedure t_dot_net_pipe.Read(var o; size: integer);
var
  br: dword;
begin
  if (size = 0) then exit;
  {$ifdef unix}
  fconnected:=false;
  {$else}
  fconnected := fconnected and readfile(pipe, o, size, br, nil);
  {$endif}
end;

procedure t_dot_net_pipe.Write(const o; size: integer);
var
  bw: dword;
begin
  if size = 0 then exit;
  {$ifdef unix}
  fconnected:=false;
  {$else}
  fconnected := fconnected and writefile(pipe, o, size, bw, nil);
  {$endif}
end;

function t_dot_net_pipe.Connect(processid: dword; is64bit: boolean; timeout: dword = 10000): boolean;
  {$ifdef windows}
var
  starttime: qword;

  msg: packed record
    command: byte;
    pid: dword;
  end;
  r: BOOL;

  pipename: string;

  si: TStartupInfo;
  pi: TProcessInformation;
  bitstring: string;

  ths: THandle;
  me32: TModuleEntry32;
  {$endif}
begin
  {$IFDEF windows}
  if getConnection<>nil then exit(false);

  if fConnected then
    disconnect;

  result:=false;

  ths:=CreateToolhelp32Snapshot(TH32CS_SNAPMODULE or TH32CS_SNAPMODULE32, processid);
  if ths<>INVALID_HANDLE_VALUE then
  begin
    me32.dwSize:=sizeof(MODULEENTRY32);
    if Module32First(ths, me32) then
    repeat
      if (uppercase(copy(extractfilename(me32.szExePath),1,5))='MSCOR') or
         (uppercase(copy(extractfilename(me32.szExePath),1,4))='CLR.') or
         (uppercase(copy(extractfilename(me32.szExePath),1,7))='CLRJIT.') or
         (uppercase(copy(extractfilename(me32.szExePath),1,10))='SYSTEM.NI.')
 then
      begin
        result:=true;
        break;
      end;
    until not Module32Next(ths,me32);

    closehandle(ths);
  end;

  if not result then exit;

  result:=false;

  pipename:='cedotnetpipe'+inttostr(ProcessID)+'_'+inttostr(GetTickCount64);

  ZeroMemory(@si, sizeof(si));
  ZeroMemory(@pi, sizeof(pi));
  if is64bit then
    bitstring:='64'
  else
    bitstring:='32';

  if not CreateProcess(nil, pchar('"'+debloat_engine_dir+'DotNetDataCollector'+bitstring+'.exe" '+pipename), nil, nil, false, 0, nil, nil, si, pi) then exit;

  closehandle(pi.hThread);
  pHandle:=pi.hProcess;

  starttime:=gettickcount64;
  repeat
    pipe:=CreateFile(pchar('\\.\pipe\'+pipename), GENERIC_READ or GENERIC_WRITE, FILE_SHARE_READ or FILE_SHARE_WRITE, nil, OPEN_EXISTING, 0, 0);
    if (pipe<>INVALID_HANDLE_VALUE) then
    begin
      fConnected:=true;
      break;
    end;

    sleep(10);
  until gettickcount64>starttime+timeout;

  if fConnected then
  begin
    msg.command:=CMD_TARGETPROCESS;
    msg.pid:=processid;
    write(msg, sizeof(msg));
    read(r, sizeof(r));

    fAttached:=r;

    if fAttached then
    begin
      read(r, sizeof(r));
      f_supports_dot_net4_5:=r;
    end;

  end;

  result:=fAttached;

  if not result then
    disconnect;
  {$ENDIF}
end;

procedure t_dot_net_pipe.disconnect;
var
  msg: packed record
    command: byte;
    end;
  x: dword;
begin
  {$IFDEF windows}
  if fConnected then
  begin
    msg.command:=CMD_CLOSEPROCESSANDQUIT;
    writefile(pipe, msg, sizeof(msg), x,nil);
  end
  else
  begin

    if pHandle<>0 then
      TerminateProcess(pHandle, UINT(-1));
  end;

  if (pipe<>INVALID_HANDLE_VALUE) then
  begin
    FlushFileBuffers(pipe);
    DisconnectNamedPipe(pipe);
    closehandle(pipe);
    pipe:=0;
  end;
  {$ENDIF}

  if pHandle <> 0 then
    pHandle := 0;

  fConnected := False;
  fAttached := False;
end;

constructor t_dot_net_pipe.Create;
begin
  pipecs := t_gui_safe_critical_section.Create;
  inherited Create;
end;

destructor t_dot_net_pipe.Destroy;
begin
  disconnect;
  pipecs.Free;
  inherited Destroy;
end;

end.
