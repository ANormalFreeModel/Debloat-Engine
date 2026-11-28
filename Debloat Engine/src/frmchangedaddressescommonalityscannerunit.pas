unit frmChangedAddressesCommonalityScannerUnit;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport,
  {$endif}
  {$ifdef windows}
  windows,
  {$endif}
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs,
  ComCtrls, StdCtrls, ExtCtrls, formChangedAddresses, betterControls;

type

  tfrm_changed_addresses_commonality_scanner = class(TForm)
    lv_registers: TListView;
    procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure lv_registers_dbl_click(Sender: TObject);
  private

    group: array [1..2] of array of t_address_entry;
  public

    procedure setGroup(groupnr: integer; const grouplist: array of t_address_entry);
    procedure initlist;
  end;

implementation

{$R *.lfm}

uses cefuncproc, ProcessHandlerUnit, frmstructurecompareunit, NewKernelHandler;

resourcestring
  rs_dbl_click_launch_comp = 'Doubleclick to launch structure compare';
  rs_show_results = 'Doubleclick to show scanner/results';
  rs_base_address = 'Base Address';

type
  t_register_info = class
  private
    owner: tfrm_changed_addresses_commonality_scanner;
    regnr: integer;

    g1same, g2same: boolean;
    validaddress: boolean;
  public
    running: boolean;
    done: boolean;
    scanner: tfrm_structure_compare;

    values: array [1..2] of array of ptruint;

    oldscannerdestroy: TNotifyEvent;

    procedure scannerdestroy(Sender: TObject);

    constructor Create(o: tfrm_changed_addresses_commonality_scanner; r: integer);
    destructor Destroy; override;
  end;

procedure t_register_info.scannerdestroy(Sender: TObject);
begin
  if self = nil then exit;
  scanner := nil;
  oldscannerdestroy(Sender);
end;

destructor t_register_info.Destroy;
begin
  if scanner <> nil then
    scanner.OnDestroy := oldscannerdestroy;

  inherited Destroy;
end;

constructor t_register_info.Create(o: tfrm_changed_addresses_commonality_scanner; r: integer);
var
  x: TContext;
  v: ptruint;
  i, j: integer;
  context_offset: dword;

  c: TCONTEXT;
begin
  owner := o;
  regnr := r;

  if processhandler.system_architecture = arch_x86 then
  begin

    case regnr of
      0: context_offset := ptruint(@PContext(nil)^.
          {$ifdef cpu64}
Rax
          {$else}
          eax
          {$endif}
          );
      1: context_offset := ptruint(@PContext(nil)^.
          {$ifdef cpu64}
Rbx
          {$else}
          ebx
          {$endif}
          );
      2: context_offset := ptruint(@PContext(nil)^.
          {$ifdef cpu64}
Rcx
          {$else}
          ecx
          {$endif}
          );
      3: context_offset := ptruint(@PContext(nil)^.
          {$ifdef cpu64}
Rdx
          {$else}
          edx
          {$endif}
          );
      4: context_offset := ptruint(@PContext(nil)^.
          {$ifdef cpu64}
Rsi
          {$else}
          esi
          {$endif}
          );
      5: context_offset := ptruint(@PContext(nil)^.
          {$ifdef cpu64}
Rdi
          {$else}
          edi
          {$endif}
          );
      6: context_offset := ptruint(@PContext(nil)^.
          {$ifdef cpu64}
Rbp
          {$else}
          ebp
          {$endif}
          );
      7: context_offset := ptruint(@PContext(nil)^.
          {$ifdef cpu64}
Rsp
          {$else}
          esp
          {$endif}
          );
        {$ifdef cpu64}
      8: context_offset:=ptruint(@PContext(nil)^.r8);
      9: context_offset:=ptruint(@PContext(nil)^.r9);
      10: context_offset:=ptruint(@PContext(nil)^.r10);
      11: context_offset:=ptruint(@PContext(nil)^.r11);
      12: context_offset:=ptruint(@PContext(nil)^.r12);
      13: context_offset:=ptruint(@PContext(nil)^.r13);
      14: context_offset:=ptruint(@PContext(nil)^.r14);
      15: context_offset:=ptruint(@PContext(nil)^.r15);
        {$endif}
      else
        context_offset := 0;
    end;

    g1same := True;
    g2same := True;
    for i := 1 to 2 do
    begin
      setlength(values[i], length(owner.group[i]));
      for j := 0 to length(values[i]) - 1 do
      begin
        c := pcontext(owner.group[i][j].context)^;
        if regnr = 16 then
          values[i][j] := owner.group[i][j].base
        else
          values[i][j] := pptruint(ptruint(@c) + context_offset)^;

        if (j > 0) and (values[i][j] <> values[i][0]) then
          if i = 1 then g1same := False
          else
            g2same := False;
      end;
    end;

    g1same := g1same and (length(values[1]) > 1);
    g2same := g2same and (length(values[2]) > 1);

    if g1same and g2same and (values[1][0] = values[2][0]) then
    begin

      g1same := False;
      g2same := False;
    end;

  end;
end;

procedure tfrm_changed_addresses_commonality_scanner.FormDestroy(Sender: TObject);
var
  i, j: integer;
  r: t_register_info;
begin
  saveformposition(self);

  for i := 0 to lv_registers.items.Count - 1 do
  begin
    r := lv_registers.items[i].Data;
    if (r <> nil) and (r.scanner <> nil) then
    begin
      if (r.scanner.Visible) then
        r.scanner.donotfreeonclose := False
      else
        FreeAndNil(r.scanner);
    end;

    FreeAndNil(r);
    lv_registers.items[i].Data := nil;
  end;

  lv_registers.Clear;

  for i := 1 to 2 do
    for j := 0 to length(group[i]) - 1 do
    begin
      if group[i][j] <> nil then
        FreeAndNil(group[i][j]);
    end;
end;

procedure tfrm_changed_addresses_commonality_scanner.FormClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  closeaction := cafree;
end;

procedure tfrm_changed_addresses_commonality_scanner.FormCreate(Sender: TObject);
begin
  load_form_position(self);
end;

procedure tfrm_changed_addresses_commonality_scanner.lv_registers_dbl_click(Sender: TObject);
var
  r: t_register_info;

  i, j: integer;
  address: ptruint;
  shadow: ptruint;
  shadowsize: integer;

  a: pointer;
  x: ptruint;
begin
  if lv_registers.Selected <> nil then
  begin
    r := t_register_info(lv_registers.Selected.Data);

    if r.scanner = nil then
    begin

      r.scanner := tfrm_structure_compare.Create(application);
      r.scanner.donotfreeonclose := True;
      r.oldscannerdestroy := r.scanner.OnDestroy;
      r.scanner.OnDestroy := r.scannerdestroy;

      r.scanner.SaveDialog1.FileName := 'reg' + lv_registers.Selected.Caption + '.sptr';
      r.scanner.Caption := r.scanner.Caption + ' : ' + lv_registers.Selected.Caption;

      for i := 1 to 2 do
      begin
        for j := 0 to length(group[i]) - 1 do
        begin
          shadow := 0;
          shadowsize := 0;
          address := r.values[i][j];

          if r.regnr = 7 then
          begin

            if group[i][j].stack.stack <> nil then
            begin
              a := VirtualAllocEx(processhandle, nil, group[i][j].stack.savedsize,
                MEM_COMMIT or MEM_RESERVE, PAGE_READWRITE);
              if a <> nil then
              begin
                if writeprocessmemory(processhandle, a, group[i][j].stack.stack,
                  group[i][j].stack.savedsize, x) then
                begin
                  shadow := ptruint(a);
                  shadowsize := group[i][j].stack.savedsize;
                end;
              end;
            end;
          end;
          r.scanner.addAddress(address, shadow, shadowsize, i - 1);
        end;
      end;
    end;

    r.scanner.Show;
  end;
end;

procedure tfrm_changed_addresses_commonality_scanner.setGroup(groupnr: integer;
  const grouplist: array of t_address_entry);
var
  i: integer;
begin

  if (groupnr < 1) or (groupnr > 2) then raise Exception.Create('invalid parameter');

  setlength(group[groupnr], length(grouplist));

  for i := 0 to length(grouplist) - 1 do
  begin
    group[groupnr][i] := t_address_entry.Create(nil);
    group[groupnr][i].address := grouplist[i].address;
    group[groupnr][i].base := grouplist[i].base;
    group[groupnr][i].context := grouplist[i].context;
    if grouplist[i].stack.stack <> nil then
    begin
      getmem(group[groupnr][i].stack.stack, grouplist[i].stack.savedsize);
      CopyMemory(group[groupnr][i].stack.stack, grouplist[i].stack.stack,
        grouplist[i].stack.savedsize);
      group[groupnr][i].stack.savedsize := grouplist[i].stack.savedsize;
    end;
  end;
end;

procedure tfrm_changed_addresses_commonality_scanner.initlist;
var
  registers: record
    RAX: boolean;
    RBX: boolean;
    RCX: boolean;
    RDX: boolean;
    RSI: boolean;
    RDI: boolean;
    RBP: boolean;
    R8: boolean;
    R9: boolean;
    R10: boolean;
    R11: boolean;
    R12: boolean;
    R13: boolean;
    R14: boolean;
    R15: boolean;
    base: boolean;
    end;

  li: TListItem;
  ri: t_register_info;
  i, j, k: integer;

  s: string;
  allreadable: boolean;
  b: byte;
  x: ptruint;
begin

  if processhandler.system_architecture = arch_x86 then
  begin
    ZeroMemory(@registers, sizeof(registers));

    for i := 0 to length(group[1]) - 1 do
    begin
      for j := 0 to length(group[2]) - 1 do
      begin
        if (pcontext(group[1][i].context)^.
          {$ifdef cpu64}
RAX
          {$else}
          EAX
          {$endif}
          = pcontext(group[2][j].context)^.
          {$ifdef cpu64}
RAX
          {$else}
          EAX
          {$endif}
          ) then registers.rax := True;
        if (pcontext(group[1][i].context)^.
          {$ifdef cpu64}
RBX
          {$else}
          EBX
          {$endif}
          = pcontext(group[2][j].context)^.
          {$ifdef cpu64}
RBX
          {$else}
          EBX
          {$endif}
          ) then registers.rbx := True;
        if (pcontext(group[1][i].context)^.
          {$ifdef cpu64}
RCX
          {$else}
          Ecx
          {$endif}
          = pcontext(group[2][j].context)^.
          {$ifdef cpu64}
RCX
          {$else}
          Ecx
          {$endif}
          ) then registers.rcx := True;
        if (pcontext(group[1][i].context)^.
          {$ifdef cpu64}
RDX
          {$else}
          Edx
          {$endif}
          = pcontext(group[2][j].context)^.
          {$ifdef cpu64}
RDX
          {$else}
          Edx
          {$endif}
          ) then registers.rdx := True;
        if (pcontext(group[1][i].context)^.
          {$ifdef cpu64}
RSI
          {$else}
          Esi
          {$endif}
          = pcontext(group[2][j].context)^.
          {$ifdef cpu64}
RSI
          {$else}
          Esi
          {$endif}
          ) then registers.rsi := True;
        if (pcontext(group[1][i].context)^.
          {$ifdef cpu64}
RDI
          {$else}
          Edi
          {$endif}
          = pcontext(group[2][j].context)^.
          {$ifdef cpu64}
RDI
          {$else}
          Edi
          {$endif}
          ) then registers.rdi := True;
        if (pcontext(group[1][i].context)^.
          {$ifdef cpu64}
RBP
          {$else}
          Ebp
          {$endif}
          = pcontext(group[2][j].context)^.
          {$ifdef cpu64}
RBP
          {$else}
          Ebp
          {$endif}
          ) then registers.rbp := True;
        {$ifdef cpu64}
        if (pcontext(group[1][i].context)^.R8=pcontext(group[2][j].context)^.r8) then registers.r8:=true;
        if (pcontext(group[1][i].context)^.R9=pcontext(group[2][j].context)^.r9) then registers.r9:=true;
        if (pcontext(group[1][i].context)^.R10=pcontext(group[2][j].context)^.r10) then registers.r10:=true;
        if (pcontext(group[1][i].context)^.R11=pcontext(group[2][j].context)^.r11) then registers.r11:=true;
        if (pcontext(group[1][i].context)^.R12=pcontext(group[2][j].context)^.r12) then registers.r12:=true;
        if (pcontext(group[1][i].context)^.R13=pcontext(group[2][j].context)^.r13) then registers.r13:=true;
        if (pcontext(group[1][i].context)^.R14=pcontext(group[2][j].context)^.r14) then registers.r14:=true;
        if (pcontext(group[1][i].context)^.R15=pcontext(group[2][j].context)^.r15) then registers.r15:=true;
        {$endif}
        if group[1][i].base = group[2][j].base then registers.base := True;
      end;
    end;

    if not registers.rax then
    begin
      li := lv_registers.Items.Add;
      if processhandler.is64Bit then li.Caption := 'RAX'
      else
        li.Caption := 'EAX';
      li.Data := pointer(t_register_info.Create(self, 0));
    end;

    if not registers.rbx then
    begin
      li := lv_registers.Items.Add;
      if processhandler.is64Bit then li.Caption := 'RBX'
      else
        li.Caption := 'EBX';
      li.Data := pointer(t_register_info.Create(self, 1));
    end;

    if not registers.rcx then
    begin
      li := lv_registers.Items.Add;
      if processhandler.is64Bit then li.Caption := 'RCX'
      else
        li.Caption := 'ECX';
      li.Data := pointer(t_register_info.Create(self, 2));
    end;

    if not registers.rdx then
    begin
      li := lv_registers.Items.Add;
      if processhandler.is64Bit then li.Caption := 'RDX'
      else
        li.Caption := 'EDX';
      li.Data := pointer(t_register_info.Create(self, 3));
    end;

    if not registers.rsi then
    begin
      li := lv_registers.Items.Add;
      if processhandler.is64Bit then li.Caption := 'RSI'
      else
        li.Caption := 'ESI';
      li.Data := pointer(t_register_info.Create(self, 4));
    end;

    if not registers.rdi then
    begin
      li := lv_registers.Items.Add;
      if processhandler.is64Bit then li.Caption := 'RDI'
      else
        li.Caption := 'EDI';
      li.Data := pointer(t_register_info.Create(self, 5));
    end;

    if not registers.rbp then
    begin
      li := lv_registers.Items.Add;
      if processhandler.is64Bit then li.Caption := 'RBP'
      else
        li.Caption := 'EBP';
      li.Data := pointer(t_register_info.Create(self, 6));
    end;

    li := lv_registers.Items.Add;
    if processhandler.is64Bit then li.Caption := 'RSP (Snapshot)'
    else
      li.Caption := 'RSP (Snapshot)';
    li.Data := pointer(t_register_info.Create(self, 7));

    if processhandler.is64bit then
    begin
      if not registers.r8 then
      begin
        li := lv_registers.Items.Add;
        li.Caption := 'R8';
        li.Data := pointer(t_register_info.Create(self, 8));
      end;

      if not registers.r9 then
      begin
        li := lv_registers.Items.Add;
        li.Caption := 'R9';
        li.Data := pointer(t_register_info.Create(self, 9));
      end;

      if not registers.r10 then
      begin
        li := lv_registers.Items.Add;
        li.Caption := 'R10';
        li.Data := pointer(t_register_info.Create(self, 10));
      end;

      if not registers.r11 then
      begin
        li := lv_registers.Items.Add;
        li.Caption := 'R11';
        li.Data := pointer(t_register_info.Create(self, 11));
      end;

      if not registers.r12 then
      begin
        li := lv_registers.Items.Add;
        li.Caption := 'R12';
        li.Data := pointer(t_register_info.Create(self, 12));
      end;

      if not registers.r13 then
      begin
        li := lv_registers.Items.Add;
        li.Caption := 'R13';
        li.Data := pointer(t_register_info.Create(self, 13));
      end;

      if not registers.r14 then
      begin
        li := lv_registers.Items.Add;
        li.Caption := 'R14';
        li.Data := pointer(t_register_info.Create(self, 14));
      end;

      if not registers.r15 then
      begin
        li := lv_registers.Items.Add;
        li.Caption := 'R15';
        li.Data := pointer(t_register_info.Create(self, 15));
      end;
    end;

    if not registers.base then
    begin
      li := lv_registers.Items.Add;
      li.Caption := rs_base_address;
      li.Data := pointer(t_register_info.Create(self, 16));
    end;

    i := 0;
    while i < lv_registers.items.Count do
    begin
      ri := t_register_info(lv_registers.Items[i].Data);
      s := '';
      if ri.g1same then
        s := '"Group 1" has common value 0x' + inttohex(ri.values[1][0], 1);

      if ri.g2same then
      begin
        if s <> '' then
          s := s + ' and ';
        s := s + '"Group 2" has common value 0x' + inttohex(ri.values[2][0], 1);
      end;

      allreadable := True;
      for j := 1 to 2 do
      begin
        for k := 0 to length(ri.values[j]) - 1 do
          if not readprocessmemory(processhandle, pointer(ri.values[j][k]), @b, 1, x) then
          begin
            allreadable := False;
            break;
          end;

        if not allreadable then break;
      end;

      if allreadable then
      begin
        if s <> '' then
          s := s + ' or ';

        s := s + rs_dbl_click_launch_comp;

        ri.validaddress := True;
      end;

      if s <> '' then
      begin
        lv_registers.Items[i].SubItems.add(s);
        Inc(i);
      end
      else
      begin

        lv_registers.items[i].Delete;
        ri.Free;
      end;
    end;
  end;
end;

end.
