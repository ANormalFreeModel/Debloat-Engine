unit frmMergePointerscanResultSettingsUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, ExtCtrls,
  StdCtrls, betterControls;

type

  tfrm_merge_pointerscan_result_settings = class(TForm)
    Button1: TButton;
    Button2: TButton;
    GroupBox1: TGroupBox;
    lblDescription: TLabel;
    Panel1: TPanel;
    Panel2: TPanel;
    rg_group_method: TRadioGroup;
    procedure FormCreate(Sender: TObject);
    procedure rg_group_method_selection_changed(Sender: TObject);
  private
  public
  end;

var
  frm_merge_pointerscan_result_settings: tfrm_merge_pointerscan_result_settings;

implementation

{$R *.lfm}

resourcestring
  rs_copies_the_source_ptr_files_to_the_working_folder =
    'Copies the source .ptr.# files to the working folder of the main PTR';
  rs_moves_the_source_ptr_files_to_the_working_folder =
    'Moves the source .ptr.# files to the working folder of the main PTR'#13#10'Note: This destroys the source';
  rs_links_directly_to_the_paths_of_the_source_ptr_files =
    'Links directly to the paths of the source .ptr.# files.'#13#10'Note: The result will be unusable by other systems that do not have the same path layout, until you generate new results';

const
  group_description: array [-1..2] of
    string = ('WTF', rs_copies_the_source_ptr_files_to_the_working_folder,
    rs_moves_the_source_ptr_files_to_the_working_folder,
    rs_links_directly_to_the_paths_of_the_source_ptr_files);

procedure tfrm_merge_pointerscan_result_settings.rg_group_method_selection_changed(
  Sender: TObject);
begin
  lbldescription.Caption := group_description[rg_group_method.ItemIndex];
end;

procedure tfrm_merge_pointerscan_result_settings.FormCreate(Sender: TObject);
begin
  rg_group_method_selection_changed(rg_group_method);
end;

end.
