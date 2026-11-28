unit formAddToCodeList;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, ExtCtrls, cefuncproc, newkernelhandler, betterControls;

type

  tfrm_add_to_code_list = class(TForm)
    Label1: TLabel;
    Edit1: TEdit;
    Button1: TButton;
    Button2: TButton;
    Edit2: TEdit;
    Label2: TLabel;
    procedure FormClose(Sender: TObject; var Action: TCloseAction);
    procedure FormCreate(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure Button1Click(Sender: TObject);
  private
  public
    from_address, to_address: ptrUint;
    add_to_code_list: boolean;
  end;

var
  frm_add_to_code_list: tfrm_add_to_code_list;

implementation

uses AdvancedOptionsUnit, Parsers;

resourcestring
  rs_region_to_add = 'Region to add';
  rs_region = 'Region';
  rs_please_fill_in_a_valid_from_address = 'Please fill in a valid ''From'' address';
  rs_please_fill_in_a_valid_to_address = 'Please fill in a valid ''To'' address';

procedure tfrm_add_to_code_list.FormClose(Sender: TObject; var Action: TCloseAction);
begin
  if add_to_code_list then action := cafree;
end;

procedure tfrm_add_to_code_list.FormCreate(Sender: TObject);
begin

end;

procedure tfrm_add_to_code_list.FormShow(Sender: TObject);
begin

  edit1.Text := IntToHex(from_address, 8);
  edit2.Text := IntToHex(to_address, 8);

  if add_to_code_list then Caption := rs_region_to_add
  else
    Caption := rs_region;
end;

procedure tfrm_add_to_code_list.Button1Click(Sender: TObject);
begin
  try
    from_address := str_to_q_word_ex('$' + edit1.Text);
  except
    raise Exception.Create(rs_please_fill_in_a_valid_from_address);
  end;

  try
    to_address := str_to_q_word_ex('$' + edit2.Text);
  except
    raise Exception.Create(rs_please_fill_in_a_valid_to_address);
  end;

  if add_to_code_list then
    advanced_options.add_to_code_list(from_address, 1 + to_address - from_address, False);

  modalresult := mrOk;
end;

initialization
  {$i formAddToCodeList.lrs}

end.
