unit frmProcesswatcherExtraUnit;

{$MODE Delphi}

interface

uses
  LCLIntf, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Dialogs, StdCtrls, LResources, betterControls;

type
  tfrm_process_watcher_extra = class(TForm)
    Data: TMemo;
  private
  public
  end;

var
  frm_process_watcher_extra: tfrm_process_watcher_extra;

implementation

initialization
  {$i frmProcesswatcherExtraUnit.lrs}

end.
