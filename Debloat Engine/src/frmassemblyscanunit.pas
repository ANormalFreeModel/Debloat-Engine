unit frmAssemblyScanUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ExtCtrls, CEFuncProc, Parsers, symbolhandler, ProcessHandlerUnit, betterControls;

type

  tfrm_assembly_scan = class(TForm)
    btnOk: TButton;
    edt_from: TEdit;
    edt_to: TEdit;
    lbl_input_assembly_code: TLabel;
    lbl_from: TLabel;
    lbl_to: TLabel;
    m_assembler_search: TMemo;
    Panel1: TPanel;
    Panel2: TPanel;
    procedure btnOkClick(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
  public
    startaddress: ptruint;
    stop_address: ptruint;
  end;

var
  frm_assembly_scan: tfrm_assembly_scan;

implementation

uses LCLType, LCLIntf;

  {$R *.lfm}

procedure tfrm_assembly_scan.btnOkClick(Sender: TObject);
begin
  try
    startaddress := str_to_q_word_ex('$' + edt_from.Text);
  except
    startaddress := symhandler.get_address_from_name(edt_from.Text);
  end;

  try
    stop_address := str_to_q_word_ex('$' + edt_to.Text);
  except
    stop_address := symhandler.get_address_from_name(edt_to.Text);
  end;

  if startaddress > stop_address then
  begin
    startaddress := startaddress xor stop_address;
    stop_address := stop_address xor startaddress;
    startaddress := startaddress xor stop_address;
  end;

  modalresult := mrOk;
end;

procedure tfrm_assembly_scan.FormShow(Sender: TObject);
var
  DC: hDC;
  rect: TRect;
begin
  if processhandler.is64bit then
  begin

    if (edt_to.Text = '') or (edt_from.Text = '') then
    begin
      edt_to.Text := '7FFFFFFFFFFFFFFF';
      edt_from.Text := '0000000000000000';
    end;
  end
  else
  begin

    if (edt_to.Text = '') or (edt_from.Text = '') then
    begin
      edt_to.Text := '7FFFFFFF';
      edt_from.Text := '00000000';
    end;
  end;

  edt_from.Constraints.MinWidth := canvas.GetTextWidth('XXXXXXXXXXXXXXXX');
  edt_to.Constraints.MinWidth := edt_from.Constraints.MinWidth;

  DC := lbl_input_assembly_code.canvas.GetUpdatedHandle([csFontValid]);
  rect := TRect.Create(0, 0, 0, 0);
  DrawText(DC, PChar(lbl_input_assembly_code.Caption), Length(lbl_input_assembly_code.Caption),
    rect, DT_CALCRECT);

  constraints.minwidth := rect.Width + edt_from.Width + 8;
  constraints.MinHeight := btnOk.top + btnok.Height;

  doautosize;
  panel1.autosize := False;
  panel2.autosize := False;

end;

end.
