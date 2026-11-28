unit BreakpointTypeDef;

{$mode delphi}

interface

uses
  Classes, SysUtils, {$ifdef windows}windows,{$endif} FoundCodeUnit, formchangedaddresses, frmTracerUnit,
  commonTypeDefs, debuggertypedefinitions;

type

  PBreakpoint = ^TBreakPoint;

  t_breakpoint_event = function(bp: pointer; on_breakpoint_context: pointer): boolean of object;

  TBreakpoint = record
    active: boolean;

    markedfordeletion: boolean;
    deletetickcount: dword;
    deletecountdown: integer;
    referencecount: integer;

    owner: PBreakpoint;

    address: ptruint;
    size: integer;
    originalbyte: byte;

    originalaccessrights: t_access_rights;

    breakpoint_method: t_breakpoint_method;
    breakpoint_action: t_break_option;
    breakpoint_trigger: t_breakpoint_trigger;
    debug_register: integer;

    debuggerinterfacewatchid: integer;

    found_code_dialog: t_found_code_dialog;

    frm_changed_addresses: tfrm_changed_addresses;
    frm_tracer: tfrm_tracer;
    tracecount: integer;
    traceendcondition: pchar;
    trace_step_over: boolean;
    trace_step_over_rep: boolean;
    trace_no_system: boolean;
    trace_stay_inside_module: boolean;
    trace_startmodulebase: ptruint;
    trace_startmodulesize: dword;

    is_tracer_step_over: boolean;

    ThreadID: DWORD;

    one_time_only: boolean;
    step_over_bp: boolean;

    changereg: t_register_modification_bp;
    changereg_ex: t_register_modification_bp_ex;

    conditonalbreakpoint: record
      script: pchar;
      easymode: boolean;
      end;

    OnBreakpoint: t_breakpoint_event;
    on_breakpoint_context: pointer;
  end;

  t_breakpoint_split = record
    address: ptruint;
    size: integer;
  end;
  t_breakpoint_split_array = array of t_breakpoint_split;

implementation

end.
