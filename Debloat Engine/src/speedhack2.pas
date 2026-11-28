unit speedhack2;

{$MODE Delphi}

interface

uses Classes, LCLIntf, SysUtils, NewKernelHandler, CEFuncProc, symbolhandler,
  symbolhandlerstructs, lua, lauxlib, lualib,
  autoassembler, Dialogs, Clipbrd, commonTypeDefs,
  Controls{$ifdef darwin},macport, FileUtil{$endif};

type
  t_speed_hack_set_speed_event = function(speed: single; out r: boolean;
    out error: string): boolean of object;
  t_speed_hack_activate_event = function(out r: boolean; out error: string): boolean of object;

  t_speedhack = class
  private
    fProcessId: dword;
    initaddress: ptrUint;
    last_speed: single;
  public
    procedure setSpeed(speed: single);
    function getSpeed: single;
    property processid: dword read fProcessId;
    constructor Create;
    destructor Destroy; override;
  end;

var
  speedhack: t_speedhack;

function register_speedhack_callbacks(OnActivate: t_speed_hack_activate_event;
  on_set_speed: t_speed_hack_set_speed_event): integer;
procedure unregister_speedhack_callbacks(id: integer);

implementation

uses frmAutoInjectUnit, networkInterface, networkInterfaceApi, ProcessHandlerUnit,
  Globals, luahandler, luacaller;

resourcestring
  rs_failure_enabling_speedhack_dll_injection_failed =
    'Failure enabling speedhack. (DLL injection failed)';
  rs_failure_configuring_speedhack_part = 'Failure configuring speedhack part';
  rs_failure_setting_speed = 'Failure setting speed';

type
  t_speedhack_callback = record
    OnActivate: t_speed_hack_activate_event;
    on_set_speed: t_speed_hack_set_speed_event;
  end;

var
  speedhack_callbacks: array of t_speedhack_callback;

function register_speedhack_callbacks(OnActivate: t_speed_hack_activate_event;
  on_set_speed: t_speed_hack_set_speed_event): integer;
var
  i: integer;
begin
  for i := 0 to length(speedhack_callbacks) - 1 do
  begin
    if not (assigned(speedhack_callbacks[i].OnActivate) or
      assigned(speedhack_callbacks[i].on_set_speed)) then
    begin
      speedhack_callbacks[i].OnActivate := OnActivate;
      speedhack_callbacks[i].on_set_speed := on_set_speed;
      exit(i);
    end;
  end;

  Result := length(speedhack_callbacks);
  setlength(speedhack_callbacks, Result + 1);

  speedhack_callbacks[Result].OnActivate := OnActivate;
  speedhack_callbacks[Result].on_set_speed := on_set_speed;
end;

procedure unregister_speedhack_callbacks(id: integer);
begin
  if id < length(speedhack_callbacks) then
  begin
    cleanup_lua_call(TMethod(speedhack_callbacks[id].OnActivate));
    cleanup_lua_call(TMethod(speedhack_callbacks[id].on_set_speed));
    speedhack_callbacks[id].OnActivate := nil;
    speedhack_callbacks[id].on_set_speed := nil;
  end;
end;

constructor t_speedhack.Create;
var
  i: integer;
  script: TStringList;

  disableinfo: t_disable_info;
  x: ptrUint;

  a, b: ptrUint;
  c: tce_connection;
  e: boolean;

  fname: string;
  err: boolean;

  path: string;

  qpc_address: ptruint;
  mi: TModuleInfo;
  mat: qword;
  machmodulebase: qword;
  machmodulesize: qword;

  hook_mach_absolute_time: boolean;

  nokernelbase: boolean = False;
  no_get_tick_count: boolean = False;
  no_qpc: boolean = False;
  no_get_tick_count64: boolean = False;

  r: boolean;
  error: string;
begin
  for i := 0 to length(speedhack_callbacks) - 1 do
  begin
    if assigned(speedhack_callbacks[i].OnActivate) then
    begin
      if speedhack_callbacks[i].OnActivate(r, error) then
      begin

        if not r then
          raise Exception.Create(error);

        fprocessid := processhandlerunit.processid;
        exit;
      end;
    end;
  end;

  initaddress := 0;

  if processhandler.is_network then
  begin
    c := getconnection;
    c.loadExtension(processhandle);

    symhandler.reinitialize;
    symhandler.waitforsymbolsloaded(True);
  end
  else
  begin
    try
      {$ifdef darwin}
      if not FileExists('/usr/local/lib/libspeedhack.dylib') then
      begin
        ForceDirectories('/usr/local/lib/');

        path:=debloat_engine_dir+'libspeedhack.dylib';
        if not CopyFile(path, '/usr/local/lib/libspeedhack.dylib', true) then
        begin
          raise exception.create('Failure copying libspeedhack.dylib to /usr/local/lib');
        end;
      end;

      if not symhandler.getmodulebyname('libspeedhack.dylib', mi) then
      begin
        inject_dll('/usr/local/lib/libspeedhack.dylib','');
        symhandler.reinitialize;
      end;

      {$endif}

      {$ifdef windows}
      if processhandler.is64bit then
        fname:='speedhack-x86_64.dll'
      else
        fname:='speedhack-i386.dll';

      symhandler.waitforsymbolsloaded(true, 'kernel32.dll');

      OutputDebugString('Speedhack: calling waitForExports');
      symhandler.wait_for_exports;
      OutputDebugString('Speedhack: waitForExports returned');
      symhandler.get_address_from_name('speedhackversion_GetTickCount',false,e);
      if e then
      begin
        OutputDebugString('Speedhack: speedhackversion_GetTickCount not found. Injecting DLL');
        inject_dll(debloat_engine_dir+fname);

        OutputDebugString('Speedhack: after dll injection. Waiting for symbols reinitialized');
        symhandler.reinitialize;
        symhandler.waitforsymbolsloaded(true);
        OutputDebugString('Speedhack: after waitforsymbolsloaded. Calling symhandler.waitForExports');
        symhandler.wait_for_exports;
      end;
      {$endif}

    except
      on e: Exception do
      begin
        raise Exception.Create(rs_failure_enabling_speedhack_dll_injection_failed + ': ' + e.message);
      end;
    end;
  end;

  script := TStringList.Create;
  try
    if processhandler.is_network then
    begin
      OutputDebugString('Speedhack: networked');

      if symhandler.get_address_from_name('vdso.gettimeofday', True, err) > 0 then
        fname := 'vdso.gettimeofday'
      else
      if symhandler.get_address_from_name('libc.gettimeofday', True, err) > 0 then
        fname := 'libc.gettimeofday'
      else
      if symhandler.get_address_from_name('gettimeofday', True, err) > 0 then
        fname := 'gettimeofday'
      else
        fname := '';

      if fname <> '' then
      begin

        a := symhandler.get_address_from_name('real_gettimeofday');
        b := 0;

        readprocessmemory(processhandle, pointer(a), @b, processhandler.pointersize, x);
        if b = 0 then
        begin
          generate_api_hook_script(script, fname, 'new_gettimeofday', 'real_gettimeofday');

          try

            auto_assemble(script, False);
          except
          end;
        end;
      end;

      script.Clear;

      if symhandler.get_address_from_name('vdso.clock_gettime', True, err) > 0 then
        fname := 'vdso.clock_gettime'
      else
      if symhandler.get_address_from_name('libc.clock_gettime', True, err) > 0 then
        fname := 'libc.clock_gettime'
      else
      if symhandler.get_address_from_name('librt.clock_gettime', True, err) > 0 then
        fname := 'librt.clock_gettime'
      else
      if symhandler.get_address_from_name('clock_gettime', True, err) > 0 then
        fname := 'clock_gettime'
      else
        fname := '';

      if fname <> '' then
      begin

        a := symhandler.get_address_from_name('real_clock_gettime');
        b := 0;

        readprocessmemory(processhandle, pointer(a), @b, processhandler.pointersize, x);
        if b = 0 then
        begin
          generate_api_hook_script(script, fname, 'new_clock_gettime', 'real_clock_gettime');

          try

            auto_assemble(script, False);
          except
          end;
        end;
      end;

    end
    else
    begin

      OutputDebugString('Speedhack: local');

      {$ifdef darwin}
      OutputDebugString('Speedhack: mac');
      hook_mach_absolute_time:=false;
      if speedhack_hook_mach_absolute_time then
      begin

        mat:=symhandler.get_address_from_name('mach_absolute_time', false, err);
        if symhandler.get_module_by_address(mat,mi) then
        begin
          machmodulebase:=mi.baseaddress;
          machmodulesize:=mi.basesize;

          if processhandler.is64Bit then
          begin
            script.add('machmodulebase:');
            script.add('dq '+inttohex(machmodulebase,8));

            script.Add('machmodulesize:');
            script.Add('dq '+inttohex(machmodulesize,8));
          end
          else
          begin
            script.add('machmodulebase:');
            script.add('dd '+inttohex(machmodulebase,8));

            script.add('machmodulesize:');
            script.add('dd '+inttohex(machmodulesize,8));
          end;

          hook_mach_absolute_time:=true;
        end;

      end;

      a:=symhandler.get_address_from_name('realGetTimeOfDay');
      b:=0;
      readprocessmemory(processhandle,pointer(a),@b,processhandler.pointersize,x);
      if b<>0 then
      begin
        generate_api_hook_script(script, 'gettimeofday', 'speedhackversion_GetTimeOfDay','','1');
        if hook_mach_absolute_time then
          generate_api_hook_script(script, 'mach_absolute_time', 'speedhackversion_MachAbsoluteTime','','2');
      end
      else
      begin
        generate_api_hook_script(script, 'gettimeofday', 'speedhackversion_GetTimeOfDay', 'realGetTimeOfDay','1');
        if hook_mach_absolute_time then
          generate_api_hook_script(script, 'mach_absolute_time', 'speedhackversion_MachAbsoluteTime','realMachAbsoluteTime','2');
      end;

      {$endif}

      {$ifdef windows}
      OutputDebugString('Speedhack: windows');
      noKernelBase:=false;

      fname:='kernelbase.GetTickCount';
      a:=symhandler.get_address_from_name(fname, true,e);
      if e then
      begin
        noKernelBase:=true;
        OutputDebugString('No kernelbase.GetTickCount');

        fname:='kernel32.GetTickCount';
        a:=symhandler.get_address_from_name(fname, true,e);

        if e then
        begin
          outputdebugstring('No kernel32.GetTickCount');
          fname:='GetTickCount';
          a:=symhandler.get_address_from_name(fname, true,e);

          if e then
          begin
            no_get_tick_count:=true;
            outputdebugstring('No GetTickCount');
          end;
        end;
      end;

      if processhandler.is64bit then
        script.Add('alloc(init,512,'+fname+')')
      else
        script.Add('alloc(init,512)');

      if not no_get_tick_count then
      begin
        OutputDebugString('Speedhack: hooking '+fname);
        a:=symhandler.get_address_from_name('realgettickcount', true);
        b:=0;
        readprocessmemory(processhandle,pointer(a),@b,processhandler.pointersize,x);
        if b<>0 then
          generate_api_hook_script(script, fname, 'speedhackversion_GetTickCount')
        else
          generate_api_hook_script(script, fname, 'speedhackversion_GetTickCount', 'realgettickcount');
      end;
      {$endif}

      try
        disableinfo := t_disable_info.Create;
        try
          OutputDebugString('Speedhack: init1');
          if not auto_assemble(script, False, True, False, False, disableinfo) then
            OutputDebugString('Speedhack: Error assembling speedhack init 1');

          for i := 0 to length(disableinfo.allocs) - 1 do
            if disableinfo.allocs[i].varname = 'init' then
            begin
              initaddress := disableinfo.allocs[i].address;
              break;
            end;
        finally
          disableinfo.Free;
        end;

      except
        on e: Exception do
        begin
          clipboard.AsText := script.Text;
          raise Exception.Create(rs_failure_configuring_speedhack_part + ' 1: ' + e.message);
        end;
      end;
      {$ifdef windows}

      if (not no_get_tick_count) and (not nokernelbase) then
      begin
        if symhandler.get_address_from_name('kernel32.GetTickCount',true,err)>0 then
        begin
          OutputDebugString('Speedhack: hooking kernel32.GetTickCount');
          script.Clear;
          script.Add('kernel32.GetTickCount:');
          script.Add('jmp speedhackversion_GetTickCount');
          try
            auto_assemble(script,false);
          except
            on e: exception do
            begin
              OutputDebugString('Speedhack: Error hooking kernelbase.GetTickCount: '+e.message);
            end;
          end;
        end;
      end;

      if symhandler.get_address_from_name('timeGetTime',true,err)>0 then
      begin
        OutputDebugString('Speedhack: hooking timeGetTime');
        script.Clear;
        script.Add('timeGetTime:');
        script.Add('jmp speedhackversion_GetTickCount');
        try
          auto_assemble(script,false);
        except
          on e:exception do
          begin
            OutputDebugString('Speedhack: Error hooking timeGetTime: '+e.message);
          end;
        end;
      end;

      fname:='ntdll.RtlQueryPerformanceCounter';
      qpc_address:=symhandler.get_address_from_name(fname,true, err);
      if err then
      begin
        fname:='kernel32.QueryPerformanceCounter';
        qpc_address:=symhandler.get_address_from_name(fname,true, err);

        if err then
        begin
          fname:='';
          no_qpc:=true;
        end;
      end;

      if not no_qpc then
      begin
        OutputDebugString('Speedhack: hooking '+fname);
        script.clear;
        a:=symhandler.get_address_from_name('realQueryPerformanceCounter');
        b:=0;
        readprocessmemory(processhandle,pointer(a),@b,processhandler.pointersize,x);

        if b<>0 then
          generate_api_hook_script(script, inttohex(qpc_address,8), 'speedhackversion_QueryPerformanceCounter')
        else
          generate_api_hook_script(script, inttohex(qpc_address,8), 'speedhackversion_QueryPerformanceCounter', 'realQueryPerformanceCounter');

        try
          auto_assemble(script,false);
        except
          on e:exception do
          begin
            OutputDebugString('Speedhack: Error hooking '+fname+' : '+e.message);
            raise exception.Create(rs_failure_configuring_speedhack_part+' 2');
          end;
        end;
      end;

      fname:='kernelbase.GetTickCount64';
      a:=symhandler.get_address_from_name(fname,true,err);
      if err then
      begin
        nokernelbase:=true;
        fname:='kernel32.GetTickCount64';
        a:=symhandler.get_address_from_name(fname,true,err);
        if err then
        begin
          fname:='GetTickCount64';
          a:=symhandler.get_address_from_name(fname,true,err);
          if err then
            no_get_tick_count64:=true;
        end;
      end;

      if not no_get_tick_count64 then
      begin
        script.clear;
        a:=symhandler.get_address_from_name('realGetTickCount64');
        b:=0;
        readprocessmemory(processhandle,pointer(a),@b,processhandler.pointersize,x);
        if b<>0 then
          generate_api_hook_script(script, fname, 'speedhackversion_GetTickCount64')
        else
          generate_api_hook_script(script, fname, 'speedhackversion_GetTickCount64', 'realGetTickCount64');

        try
          auto_assemble(script,false);
        except
          on e:exception do
          begin
            OutputDebugString('Speedhack: Error hooking '+fname+' : '+e.message);
            raise exception.Create(rs_failure_configuring_speedhack_part+' 3');
          end;
        end;

        if not nokernelbase then
        begin
          if symhandler.get_address_from_name('kernel32.GetTickCount64',true,err)>0 then
          begin
            script.Clear;
            script.Add('kernel32.GetTickCount64:');
            script.Add('jmp speedhackversion_GetTickCount64');
            try
              auto_assemble(script,false);
            except
              on e:exception do
                OutputDebugString('Speedhack: Error hooking kernel32.GetTickCount64 : '+e.message);
            end;
          end;
        end;

      end;
      {$endif}

    end;

  finally
    script.Free;
  end;

  setspeed(1);
  fprocessid := processhandlerunit.processid;

end;

destructor t_speedhack.Destroy;
var
  script: TStringList;
  i: integer;
  x: dword;
begin
  if fprocessid = processhandlerunit.ProcessID then
  begin
    try
      setSpeed(1);
    except
    end;
  end;

  inherited Destroy;
end;

function t_speedhack.getSpeed: single;
begin
  if self = nil then
    Result := 1
  else
    Result := last_speed;
end;

procedure t_speedhack.setSpeed(speed: single);
var
  x: single;
  script: TStringList;
  i: integer;
  r: boolean;
  error: string;
begin
  for i := 0 to length(speedhack_callbacks) - 1 do
  begin
    if assigned(speedhack_callbacks[i].on_set_speed) then
    begin
      if speedhack_callbacks[i].on_set_speed(speed, r, error) then
      begin
        if not r then raise Exception.Create(error);
        last_speed := speed;
        exit;
      end;
    end;
  end;

  if processhandler.is_network then
  begin
    getConnection.speedhack_set_speed(processhandle, speed);
    last_speed := speed;
  end
  else
  begin
    x := speed;
    script := TStringList.Create;
    try
      script.add('CreateThread(' + inttohex(initaddress, 8) + ')');
      script.add('label(newspeed)');
      script.add(inttohex(initaddress, 8) + ':');
      if processhandler.is64Bit then
      begin
        script.add('sub rsp,#40');
        script.add('movss xmm0,[newspeed]');
      end
      else
        script.add('push [newspeed]');

      script.add('call InitializeSpeedhack');

      if processhandler.is64Bit then
      begin
        script.add('add rsp,#40');
        script.add('ret');
      end
      else
      begin
        script.add('ret 4');
      end;

      script.add('newspeed:');
      script.add('dd ' + inttohex(pdword(@x)^, 8));

      try
        auto_assemble(script, False);
      except
        raise Exception.Create(rs_failure_setting_speed);
      end;

      last_speed := speed;
    finally
      script.Free;
    end;

  end;

end;

end.
