unit PointerscanNetworkStructures;

{$mode delphi}

interface

uses
  Classes, SysUtils;

type
  t_public_parent_data = record
    connected: boolean;
    Name: string;
    ip: string;
    port: word;
    last_update_sent: qword;
    waitingforreconnect: boolean;
  end;

  t_public_connection_entry = record
    parentconnectedto: boolean;
    ip: string;
    childid: integer;
    port: word;
    queued: boolean;
    queuesize: integer;
    queuepos: integer;

    isidle: boolean;
    disconnected: boolean;
    lasterror: string;
    paths_evaluated: qword;
    trustedconnection: boolean;
    potentialthreadcount: integer;
    actualthreadcount: integer;
    pathquesize: integer;
    totalpathqueuesize: integer;
    results_found: qword;

    uploadingscandata: boolean;
    scan_data_sent: qword;
    scan_data_total_size: qword;
    scan_data_start_time: qword;
    downloading_resuls: boolean;

    last_update_received: qword;
  end;

  t_connection_entry_array = array of t_public_connection_entry;

type
  tps_hello_msg = record
    publicname: string;
    currentscanid: uint32;
    scannerid: uint32;
  end;

type
  tps_update_status_msg = record
    currentscanid: uint32;
    isidle: byte;
    potentialthreadcount: integer;
    actualthreadcount: integer;
    paths_evaluated: qword;
    localpathqueuecount: uint32;
    totalpath_queue_count: uint32;
    queuesize: uint32;
  end;

implementation

end.
