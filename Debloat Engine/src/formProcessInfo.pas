unit formProcessInfo;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, CEFuncProc, NewKernelHandler, LResources, ExtCtrls,
  memorybrowserformunit, betterControls;

type

  tfrm_process_info = class(TForm)
    Button1: TButton;
    Button2: TButton;
    Label1: TLabel;
    Label2: TLabel;
    Label3: TLabel;
    Label4: TLabel;
    Label5: TLabel;
    Label6: TLabel;
    Label7: TLabel;
    Label8: TLabel;
    Label9: TLabel;
    lbidt: TListBox;
    lblcr0: TLabel;
    lbl_cr3: TLabel;
    lblcr4: TLabel;
    lbl_gdt: TLabel;
    lblisvalid: TLabel;
    lbl_peprocess: TLabel;
    lbl_sdt: TLabel;
    lbl_ssdt: TLabel;
    Panel2: TPanel;
    procedure FormCreate(Sender: TObject);
    procedure Button1Click(Sender: TObject);
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure lblclick(Sender: TObject);
    procedure lbidt_dbl_click(Sender: TObject);
    procedure button2_click(Sender: TObject);
    procedure lbl_peprocess_click(Sender: TObject);
  private
  public
  end;

var
  frm_process_info: tfrm_process_info;

implementation

uses {$ifdef windows}threadlistexfrm, dbk32functions,{$endif} ProcessHandlerUnit, parsers;

procedure tfrm_process_info.FormCreate(Sender: TObject);
var
  cr3: QWORD;
  idt: array [0..31] of qword;
  i, j: integer;
  limit: word;
begin

  {$ifdef windows}
  lbl_peprocess.caption:=inttohex(GetPEProcess(processid),8);
  lblisvalid.caption:=booltostr(isvalidhandle(processhandle),true);

  if getcr3(processhandle,cr3) then
    lbl_cr3.caption:=inttohex(cr3,8)
  else
    lbl_cr3.Caption:='---';

  lblcr0.caption:=inttohex(getcr0(),8);
  lblcr4.caption:=inttohex(getcr4(),8);
  i:=getidts(@idt[0],32);
  for j:=0 to i-1 do
    lbidt.Items.Add(inttohex(idt[j],8));

  lbl_sdt.caption:=inttohex(getsdt(),8);
  lbl_ssdt.caption:=inttohex(GetSDTShadow(),8);

  lbl_gdt.Caption:=inttohex(GetGDT(@limit),8);

  {$endif}

end;

procedure tfrm_process_info.Button1Click(Sender: TObject);
begin
  Close;
end;

procedure tfrm_process_info.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  {$ifdef windows}
  action:=cafree;
  if frm_threadlist_ex<>nil then
    frm_threadlist_ex.close;
  frm_threadlist_ex:=nil;
  {$endif}
end;

procedure tfrm_process_info.lblclick(Sender: TObject);
begin

  memory_browser.memoryaddress := StrToInt64('$' + tlabel(Sender).Caption);

  if not memory_browser.Visible then
    memory_browser.Show;

end;

procedure tfrm_process_info.lbidt_dbl_click(Sender: TObject);
begin

  if lbidt.ItemIndex <> -1 then
  begin
    memory_browser.memoryaddress := str_to_q_word_ex('$' + lbidt.Items[lbidt.ItemIndex]);

    if not memory_browser.Visible then
      memory_browser.Show;
  end;
end;

procedure tfrm_process_info.button2_click(Sender: TObject);
begin

  {$ifdef windows}
  if frm_threadlist_ex=nil then
  begin
    frm_threadlist_ex:=tfrm_threadlist_ex.create(self);
    frm_threadlist_ex.left:=left+width;
    frm_threadlist_ex.Top:=top;
    frm_threadlist_ex.show;
  end;

  frm_threadlist_ex.updatelist;
  {$endif}
end;

procedure tfrm_process_info.lbl_peprocess_click(Sender: TObject);
begin

end;

initialization
  {$i formProcessInfo.lrs}

end.
