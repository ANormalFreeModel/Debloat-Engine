unit PointerscanStructures;

{$mode delphi}

interface

uses
  {$ifdef darwin}
  macport, Classes, SysUtils, Sockets, CELazySocket, commonTypeDefs;
  {$endif}
  {$ifdef windows}
  windows, Classes, SysUtils, winsock, CELazySocket, commonTypeDefs;
  {$endif}

const
  MAXQUEUESIZE = 64;
  pointerscanfileversion = 2;

type

  t_path_queue_element = record
    tempresults: array of dword;
    valuelist: array of qword;
    valuetofind: qword;
    startlevel: integer;
  end;
  p_path_queue_element = ^t_path_queue_element;

  t_main_path_queue = array [0..MAXQUEUESIZE-1] of t_path_queue_element;

  p_main_path_queue = ^t_main_path_queue;
  t_dyn_path_queue = array of t_path_queue_element;

  t_pointerscan_controller_parent = record
    socket: TSocketstream;
    scanid: dword;
    name: string;

    i_connected_to: boolean;
    connectdata: record
      ip: string;
      port: word;
      password: string;
    end;
    ip: string;
    port: word;

    trustsme: boolean;
    knows_i_am_terminating: boolean;
    connecttime: qword;
  end;

  p_pointerscan_controller_parent = ^t_pointerscan_controller_parent;

  t_pointerscancontrollerchild = record
    socket: TSocketstream;
    missing_since: qword;
    Error: string;

    i_connected_to: boolean;
    connectdata: record
      ip: string;
      port: word;
      password: string;
    end;
    ip: string;
    port: word;
    childid: integer;
    trusted: boolean;
    take_paths_and_disconnect: boolean;
    terminating: boolean;

    idle: boolean;

    total_paths_evaluated: qword;
    pathqueuesize: integer;
    totalpathqueuesize: integer;
    potentialthreadcount: integer;
    actualthreadcount: integer;

    results_found: qword;

    queued: boolean;
    queuepos: dword;
    queuesize: dword;

    trustlevel: integer;
    nontrustedlastpaths: t_dyn_path_queue;
    nontrustedlastpathstime: qword;

    scandatauploader: TThread;
    scan_data_sent: qword;
    scan_data_total_size: qword;
    scan_data_start_time: qword;
    has_received_scandata: boolean;

    last_update_received: qword;

    scanresult_downloader: TThread;
    resultstream: TFilestream;
  end;

  p_pointerscancontrollerchild = ^t_pointerscancontrollerchild;

  t_queue_writer_method = procedure(sender: TObject; path_queue_element: t_path_queue_element) of object;

implementation

end.
