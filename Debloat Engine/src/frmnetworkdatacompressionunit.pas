unit frmNetworkDataCompressionUnit;

{$mode delphi}

interface

uses
  Classes, SysUtils, FileUtil, Forms, Controls, Graphics, Dialogs, StdCtrls,
  ComCtrls, betterControls;

type

  tfrm_network_data_compression = class(TForm)
    Label1: TLabel;
    lbl_max_compression: TLabel;
    lbl_none: TLabel;
    tb_compression_level: TTrackBar;
    procedure FormShow(Sender: TObject);
    procedure tb_compression_level_change(Sender: TObject);
  private
  public
  end;

var
  frm_network_data_compression: tfrm_network_data_compression;

implementation

{$R *.lfm}

uses networkConfig;

procedure tfrm_network_data_compression.tb_compression_level_change(Sender: TObject);
begin
  networkcompression := tb_compression_level.Position;
end;

procedure tfrm_network_data_compression.FormShow(Sender: TObject);
begin
  Width := (screen.PixelsPerInch div 96) * 320;
  Height := (screen.PixelsPerInch div 96) * 200;
end;

end.
