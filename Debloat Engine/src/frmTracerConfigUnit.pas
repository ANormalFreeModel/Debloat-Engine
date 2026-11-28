unit frmTracerConfigUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, LResources, Forms, Controls, Graphics, Dialogs,
  StdCtrls, ExtCtrls, debuggertypedefinitions, betterControls;

type

  tfrm_tracer_config = class(TForm)
    btnCancel: TButton;
    btnOK: TButton;
    cb_dereference_addresses: TCheckBox;
    cb_save_stack: TCheckBox;
    cb_step_over: TCheckBox;
    cb_skip_system_modules: TCheckBox;
    cb_deengvm_break_and_trace: TCheckBox;
    cb_deengvm_trigger_cow: TCheckBox;
    cb_stay_inside_initial_module: TCheckBox;
    cb_step_over_rep: TCheckBox;
    edt_start_condition: TEdit;
    edt_max_trace: TEdit;
    edt_stop_condition: TEdit;
    GroupBox1: TGroupBox;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Panel1: TPanel;
    rb_bp_hardware: TRadioButton;
    rb_bp_software: TRadioButton;
    rb_bp_exception: TRadioButton;
    rb_bpdeengvm: TRadioButton;
    rb_break_on_access: TRadioButton;
    rb_break_on_write: TRadioButton;
    procedure cb_deengvm_break_and_trace_change(Sender: TObject);
    procedure cb_step_over_change(Sender: TObject);
    procedure form_constrained_resize(Sender: TObject;
      var MinWidth, MinHeight, MaxWidth, MaxHeight: TConstraintSize);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    f_data_trace: boolean;
    procedure set_data_trace(state: boolean);
    function get_breakpointmethod: t_breakpoint_method;
    procedure set_break_point_method(m: t_breakpoint_method);
  public
    property data_trace: boolean read f_data_trace write set_data_trace;
    property breakpoint_method: t_breakpoint_method read get_breakpointmethod
      write set_break_point_method;
  end;

var
  frm_tracer_config: tfrm_tracer_config;

implementation

uses NewKernelHandler, DebugHelper, debuggerinterface, DebuggerInterfaceAPIWrapper,
  formsettingsunit, DEENGVMDebuggerInterface, GDBServerDebuggerInterface;

function tfrm_tracer_config.get_breakpointmethod: t_breakpoint_method;
begin
  if (current_debugger_interface <> nil) and (current_debugger_interface is
    tdeengvm_debug_interface) then
    exit(bpm_deengvm_native);

  Result := bpm_debug_register;

  if rb_bp_hardware.Checked then
    Result := bpm_debug_register
  else
  if rb_bp_software.Checked then
  begin
    if not data_trace then
      Result := bpm_int3
    else
      Result := bpm_debug_register;
  end
  else
  if rb_bp_exception.Checked then
    Result := bpm_exception
  else
  if rb_bpdeengvm.Checked then
    Result := bpm_deengvm;
end;

procedure tfrm_tracer_config.set_break_point_method(m: t_breakpoint_method);
begin
  case m of
    bpm_debug_register: rb_bp_hardware.Checked := True;
    bpm_int3: rb_bp_software.Checked := True;
    bpm_exception: rb_bp_exception.Checked := True;
    bpm_deengvm: rb_bpdeengvm.Checked := True;
  end;
end;

procedure tfrm_tracer_config.FormCreate(Sender: TObject);
begin
  if not has_ept_support then
    rb_bpdeengvm.Visible := False;

  rb_bp_hardware.Enabled := ((current_debugger_interface <> nil) and
    current_debugger_interface.uses_debug_registers) or
    (not form_settings.cb_use_deengvm_debugger.Checked);
  rb_bp_software.Enabled := ((current_debugger_interface <> nil) and
    (dbc_software_breakpoint in current_debugger_interface.debugger_capabilities)) and (not False);
  rb_bp_exception.Enabled := ((current_debugger_interface <> nil) and
    (dbc_exception_breakpoint in current_debugger_interface.debugger_capabilities)) and (not False);
  rb_bpdeengvm.Enabled := ((current_debugger_interface <> nil) and
    (dbc_deengvm_breakpoint in current_debugger_interface.debugger_capabilities)) or (False);

  cb_deengvm_break_and_trace.Visible := isDEENGVMCapable;
  cb_deengvm_break_and_trace.Enabled := isDEENGVMCapable;

  if (current_debugger_interface = nil) and isRunningDEENGVM then
    cb_deengvm_break_and_trace.Checked := True;

  if ((current_debugger_interface <> nil) and ((current_debugger_interface is
    tdeengvm_debug_interface) or (current_debugger_interface is tgdb_server_debugger_interface))) or
    (form_settings.cb_use_deengvm_debugger.Checked) then
    groupbox1.Visible := False;
end;

procedure tfrm_tracer_config.FormShow(Sender: TObject);
begin

end;

procedure tfrm_tracer_config.cb_deengvm_break_and_trace_change(Sender: TObject);
begin

  if cb_deengvm_break_and_trace.Checked then
  begin
    cb_stay_inside_initial_module.Checked := False;
    cb_stay_inside_initial_module.Enabled := False;
    cb_deengvm_trigger_cow.Visible := True;
    cb_dereference_addresses.Enabled := False;
    cb_step_over.Enabled := False;
    cb_skip_system_modules.Enabled := False;
    groupbox1.Enabled := False;
    rb_bp_hardware.Enabled := False;

    rb_bp_software.Enabled := False;
    rb_bp_exception.Enabled := False;
    rb_bpdeengvm.Enabled := False;
    Label3.Enabled := False;
    edt_start_condition.Enabled := False;

    Label2.Enabled := False;
    edt_stop_condition.Enabled := False;
  end
  else
  begin
    cb_deengvm_trigger_cow.Visible := form_settings.cb_use_deengvm_debugger.Checked;
    cb_dereference_addresses.Enabled := True;
    cb_step_over.Enabled := True;
    cb_skip_system_modules.Enabled := True;
    groupbox1.Enabled := True;
    rb_bp_hardware.Enabled := True;

    rb_bp_software.Enabled := ((current_debugger_interface <> nil) and
      (dbc_software_breakpoint in current_debugger_interface.debugger_capabilities)) or (not False);
    rb_bp_exception.Enabled := ((current_debugger_interface <> nil) and
      (dbc_exception_breakpoint in current_debugger_interface.debugger_capabilities)) or (not False);
    rb_bpdeengvm.Enabled := ((current_debugger_interface <> nil) and
      (dbc_deengvm_breakpoint in current_debugger_interface.debugger_capabilities)) or (False);
    label3.Enabled := True;
    edt_start_condition.Enabled := True;

    label2.Enabled := True;
    edt_stop_condition.Enabled := True;

    cb_stay_inside_initial_module.Enabled := True;
  end;

end;

procedure tfrm_tracer_config.cb_step_over_change(Sender: TObject);
begin
  if cb_step_over.Checked then
  begin
    cb_step_over_rep.Enabled := False;
    cb_step_over_rep.Checked := True;
  end
  else
  begin
    cb_step_over_rep.Enabled := True;
  end;
end;

procedure tfrm_tracer_config.form_constrained_resize(Sender: TObject;
  var MinWidth, MinHeight, MaxWidth, MaxHeight: TConstraintSize);
begin
  MaxHeight := panel1.top + panel1.Height + 8;
  MinHeight := MaxHeight;
end;

procedure tfrm_tracer_config.set_data_trace(state: boolean);
begin
  rb_break_on_access.Visible := state;
  rb_break_on_write.Visible := state;

  if state then
  begin
    btnOk.top := rb_break_on_access.top + rb_break_on_access.Height + 5;
    cb_deengvm_break_and_trace.Visible := False;
    cb_deengvm_break_and_trace.Checked := False;
  end
  else
    btnOk.top := cb_skip_system_modules.top + cb_skip_system_modules.Height + 5;

  btnCancel.top := btnOk.top;
  ClientHeight := btnOK.top + btnOK.Height + 3;

  rb_bp_software.Enabled := (not state) and ((current_debugger_interface = nil) or
    (dbc_software_breakpoint in current_debugger_interface.debugger_capabilities));

  if state and rb_bp_software.Checked then
    rb_bp_hardware.Checked := True;

  f_data_trace := state;

end;

initialization
  {$I frmTracerConfigUnit.lrs}

end.
