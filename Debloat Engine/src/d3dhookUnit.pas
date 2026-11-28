unit d3dhookUnit;

{$mode delphi}

{$warn 5044 off}

interface

{$ifdef windows}

uses
  windows, Classes, SysUtils, sharedMemory, forms, graphics, cefuncproc,
  newkernelhandler, controls, Clipbrd, strutils, LuaHandler, RemoteMemoryManager,
  math, syncobjs;

type
  tce_message=packed record
    uMsg: DWORD;
    wParam: UINT64;
    lParam: UINT64;
    character: DWORD;
  end;

  t_texture_entry=packed record
    address_of_texture: UINT64;
    address_of_fontmap: UINT64;
    size: integer;
    has_been_updated: integer;
  end;

  t_texture_entry_array=Array [0..1000] of t_texture_entry;
  p_texture_entry_array=^t_texture_entry_array;

  type t_render_command_enum=(rc_end_of_commandlist=0,
  			   rc_ignored=1,
  			   rc_draw_sprite=2,
  			   rc_draw_font=3);

  t_sprite_command=packed record
    width: integer;
    height: integer;
    textureid: integer;
  end;

  t_font_command=packed record
    address_of_text: UINT64;
    fontid: integer;
  end;

  t_render_command=packed record
    command: integer;
    x: single;
    y: single;
    alphablend: single;

    centerX: single;
    centerY: single;
    rotation: single;

    case t_render_command_enum of
      rc_draw_sprite: (Sprite: t_sprite_command);
      rc_draw_font: (Font: t_font_command);
  end;
  p_render_command=^t_render_command;

  t_render_commandarray=array [0..100] of t_render_command;
  p_render_command_array=^t_render_commandarray;

  td3d_hook_shared=packed record
    debloat_engine_dir: array [0..255] of char;
    snapshotdir: array [0..255] of char;
    dxgi_present: UINT64;
    dxgi_resizebuffers: UINT64;
    d3d9_present: UINT64;
    d3d9_reset: UINT64;

    d3d9_drawprimitive: UINT64;
    d3d9_drawindexedprimitive: UINT64;
    d3d9_drawprimitiveup: UINT64;
    d3d9_drawindexedprimitiveup: UINT64;
    d3d9_drawrectpatch: UINT64;
    d3d9_drawtripatch: UINT64;

    d3d10_drawindexed: UINT64;
    d3d10_draw: UINT64;
    d3d10_drawindexedinstanced: UINT64;
    d3d10_drawinstanced: UINT64;
    d3d10_drawauto: UINT64;

    d3d11_drawindexed: UINT64;
    d3d11_draw: UINT64;
    d3d11_drawindexedinstanced: UINT64;
    d3d11_drawinstanced: UINT64;
    d3d11_drawauto: UINT64;

    dxgi_newpresent: UINT64;
    dxgi_newresizebuffers: UINT64;
    d3d9_newpresent: UINT64;
    d3d9_newreset: UINT64;

    d3d9_newdrawprimitive: UINT64;
    d3d9_newdrawindexedprimitive: UINT64;
    d3d9_newdrawprimitiveup: UINT64;
    d3d9_newdrawindexedprimitiveup: UINT64;
    d3d9_newdrawrectpatch: UINT64;
    d3d9_newdrawtripatch: UINT64;

    d3d10_newdrawindexed: UINT64;
    d3d10_newdraw: UINT64;
    d3d10_newdrawindexedinstanced: UINT64;
    d3d10_newdrawinstanced: UINT64;
    d3d10_newdrawauto: UINT64;

    d3d11_newdrawindexed: UINT64;
    d3d11_newdraw: UINT64;
    d3d11_newdrawindexedinstanced: UINT64;
    d3d11_newdrawinstanced: UINT64;
    d3d11_newdrawauto: UINT64;

    dxgi_originalpresent: UINT64;
    dxgi_originalresizebuffers: UINT64;
    d3d9_originalpresent: UINT64;
    d3d9_originalreset: UINT64;

    d3d9_originaldrawprimitive: UINT64;
    d3d9_originaldrawindexedprimitive: UINT64;
    d3d9_originaldrawprimitiveup: UINT64;
    d3d9_originaldrawindexedprimitiveup: UINT64;
    d3d9_originaldrawrectpatch: UINT64;
    d3d9_originaldrawtripatch: UINT64;

    d3d10_originaldrawindexed: UINT64;
    d3d10_originaldraw: UINT64;
    d3d10_originaldrawindexedinstanced: UINT64;
    d3d10_originaldrawinstanced: UINT64;
    d3d10_originaldrawauto: UINT64;

    d3d11_originaldrawindexed: UINT64;
    d3d11_originaldraw: UINT64;
    d3d11_originaldrawindexedinstanced: UINT64;
    d3d11_originaldrawinstanced: UINT64;
    d3d11_originaldrawauto: UINT64;

    wireframe: integer;
    disabled_z_buffer: integer;

    hookwnd: integer;
    clipmouseinwindow: integer;

    clickedoverlay: integer;
    clickedx: integer;
    clickedy: integer;

    console: packed record
      hasconsole: integer;
      consolevisible: integer;
      consolekey: dword;
      overlayid: integer;
      cursorid: integer;
      lastmessage: tce_message;

    end;

    last_hwnd: DWORD;
    texturelist_has_update: integer;
    texture_count: integer;
    texturelist: UINT64;
    texture_lock: UINT64;
    command_list_lock: UINT64;
    use_command_list_lock: integer;

    has_on_key: integer;

    snapshot_key: DWORD;
    small_snapshot_key: DWORD;
    snapshot_done: UINT64;
    snapshot_image_format: integer;
    snapshotcount: integer;
    progressive_snapshot: integer;
    also_clear_depth_buffer: integer;
    save_png_seperate_as_well: integer;
    can_do_snapshot: integer;
    initialized: DWORD;

  end;
  pd3d_hook_shared=^td3d_hook_shared;

type
  td3d_hook_render_object=class;
  td3d_click_event=procedure(renderobject: TObject; x,y: integer) of object;
  td3d_key_down_event=function(VirtualKey: dword; char: pchar): boolean of object;

  td3d_hook=class;
  td3d_hook_texture=class;
  td3d_hook_sprite=class;
  td3d_hook_fontmap=class;
  td3d_hook_text_container=class;

  td3d_message_handler=class(tthread)
  private
    owner: td3d_hook;
    rendercommandid, x,y: integer;

    lastmessage: tce_message;

    console: record
      log: Tstringlist;
      cursorpos: integer;

      backgroundtexture: td3d_hook_texture;
      background: td3d_hook_sprite;
      cursortexture: td3d_hook_texture;
      cursor: td3d_hook_sprite;
      seperator: td3d_hook_sprite;
      fontmap: td3d_hook_fontmap;
      output: td3d_hook_text_container;
      commandline: td3d_hook_text_container;
    end;
    procedure set_console_cursor_pos;

    procedure doclick;
    procedure dokeyboard;
    procedure handle_snapshot;
  public
    procedure execute; override;
  end;

  td3d_hook_texture=class(TObject)
  private
    resource: ptruint;
  protected
    id: integer;
    owner: td3d_hook;
    fheight: integer;
    fwidth: integer;
  public
    function getID: integer;

    procedure load_texture_by_picture(picture: TPicture);
    constructor Create(owner: td3d_hook; picture: TPicture);
    constructor Create(owner: td3d_hook);
    destructor destroy; override;
  published
    property Height: integer read fheight;
    property Width: integer read fwidth;
  end;

  td3d_hook_fontmap=class(td3d_hook_texture)
  private
    fontmapdata: ptruint;
    localfontmapcopy: TMemorystream;
  public
    function calculate_font_width(s:string): integer;
    procedure ChangeFont(font: TFont);
    constructor Create(owner: td3d_hook; font: TFont);
    destructor destroy; override;
  end;

  td3d_hook_render_object=class(TObject)
  private
    fx: single;
    fy: single;
    fcenterX: single;
    fcenterY: single;
    fRotation: single;
    falphablend: single;
    fvisible: boolean;
    procedure setRotation(v: single);
    procedure set_center_x(v: single);
    procedure set_center_y(v: single);
    procedure setX(v: single);
    procedure setY(v: single);
    procedure setAlphaBlend(v: single);
    procedure setVisible(state: boolean);
    procedure setZOrder(newpos: integer);
  protected
    owner: td3d_hook;
    updatecount: integer;
  public
    function getIndex: integer;
    procedure beginUpdate;
    procedure endUpdate;
    procedure update_render_command; virtual; abstract;

    destructor destroy; override;
    constructor create(owner: td3d_hook);

  published
    property ZOrder: integer read getIndex write setZOrder;
    property Alphablend: single read falphablend write setAlphablend;
    property X: single read fx write setX;
    property Y: single read fy write setY;
    property CenterX: single read fcenterx write set_center_x;
    property CenterY: single read fcentery write set_center_y;
    property Rotation: single read frotation write setRotation;
    property Visible: boolean read fVisible write setVisible;
  end;

  td3d_hook_text_container=class(td3d_hook_render_object)
  private
    maxTextLength: integer;
    address_of_text: QWORD;
    f_font_map: td3d_hook_fontmap;
    fText: string;

    address_changed_this_update: boolean;
    old_address_of_text: QWORD;
  private
    procedure setFontMap(fm: td3d_hook_fontmap);
    procedure setText(s: string);
  public
    procedure update_render_command; override;

    destructor destroy; override;
    constructor create(owner: td3d_hook; fontmap: td3d_hook_fontmap; x,y: single; text: string; minsize: integer=0);
  published
    property FontMap: td3d_hook_fontmap read f_font_map write setFontMap;
    property Text: String read fText write setText;
  end;

  td3d_hook_sprite=class(td3d_hook_render_object)
  private
    ftexture: td3d_hook_texture;
    fwidth: integer;
    fheight: integer;

    procedure setTexture(s: td3d_hook_texture);

    procedure setWidth(v: integer);
    procedure setHeight(v: integer);

  public

    procedure update_render_command; override;

    constructor create(owner: td3d_hook; texture: td3d_hook_texture);
  published
    property Width: integer read fWidth write setWidth;
    property Height: integer read fHeight write setHeight;
    property Texture: td3d_hook_texture read ftexture write setTexture;
  end;

  td3d_hook=class(TObject)
  private
    hooked: boolean;
    fonKeyDown: td3d_key_down_event;
    fonclick: td3d_click_event;
    sharename: string;
    shared: pd3d_hook_shared;

    tea: p_texture_entry_array;

    fmhandle: THandle;

    textures: TList;
    commandlist: TList;
    render_command_list: p_render_command_array;

    isupdating: integer;
    isupdating_cl: integer;

    maxsize: integer;
    fprocessid: dword;

    hasclickevent: THandle;
    hashandledclickevent: THandle;

    haskeyboardevent: THandle;
    hashandledkeyboardevent: THandle;

    snapshot_done: THandle;
    texture_lock: THandle;
    command_list_lock: THandle;

    messagehandler: td3d_message_handler;

    memman: t_remote_memory_manager;

    commandlist_cs: TCriticalSection;

    procedure setOnKeyDown(s: td3d_key_down_event);
  public

    procedure begin_texture_update;
    procedure end_texture_update;

    procedure begin_command_list_update;
    procedure end_command_list_update;

    function createTexture(f: string): td3d_hook_texture; overload;
    function createTexture(p: TPicture): td3d_hook_texture; overload;
    function create_sprite(texture: td3d_hook_texture): td3d_hook_sprite;

    function create_font_map(f: TFont): td3d_hook_fontmap;
    function create_text_container(fontmap: td3d_hook_fontmap; x,y: single; text: string): td3d_hook_text_container;

    function get_disabled_z_buffer: boolean;
    procedure set_disabled_z_buffer(state: boolean);
    function get_wireframe_mode: boolean;
    procedure set_wireframe_mode(state: boolean);
    function get_mouse_clip: boolean;
    procedure set_mouse_clip(state: boolean);

    function getWidth: integer;
    function getHeight: integer;

    procedure set_command_list_lock_feature(state: boolean);

    procedure enable_console(virtualkey: DWORD);

    procedure set_snapshot_options(path: string; full, small: dword; Progressive: boolean; cleardepthbuffer: boolean; savepng: boolean; picture_format: integer);

    constructor create(size: integer; hookhwnd: boolean=true);
    destructor destroy; override;
  published
    property Width: integer read getWidth;
    property Height: integer read getHeight;
    property disabled_z_buffer: boolean read get_disabled_z_buffer write set_disabled_z_buffer;
    property wireframe_mode: boolean read get_wireframe_mode write set_wireframe_mode;
    property mouse_clip: boolean read get_mouse_clip write set_mouse_clip;
    property Processid: dword read fprocessid;
    property OnKeyDown: td3d_key_down_event read fonKeyDown write setOnKeyDown;
    property OnClick: td3d_click_event read fonclick write fonclick;
  end;

var d3d_hook: td3d_hook;

function safed3dhook(size: integer=16*1024*1024; hookwindow: boolean=true): td3d_hook;
procedure fix_alpha(a_png: TPortableNetworkGraphic);

{$endif}

implementation

{$ifdef windows}
uses frmautoinjectunit, autoassembler, MainUnit, frmSaveSnapshotsUnit,
  frmsnapshothandlerUnit, symbolhandler, ProcessHandlerUnit, Globals;

resourcestring
  rs_the_d3dhook_object_has_not_been_created_yet = 'The d3dhook object has not been created yet';
  rs_d3d_hook_failure_to_open_the_shared_memory_object = 'D3DHook: Failure to open the shared memory object';
  rs_d3d_hook_failure_to_map_the_shared_memory_object = 'D3DHook: Failure to map the shared memory object';

procedure td3d_message_handler.handle_snapshot;
begin
  if frm_save_snapshots=nil then
    frm_save_snapshots:=tfrm_save_snapshots.create(application);

  frm_save_snapshots.btn_combined_select.visible:=owner.shared.progressive_snapshot=0;

  frm_save_snapshots.initialize(owner.shared.snapshotdir, owner.shared.snapshotcount);

  frm_save_snapshots.showmodal;
  owner.shared.can_do_snapshot:=1;

  if frm_save_snapshots.saved.Count>0 then
  begin
    if frm_snapshot_handler=nil then
      frm_snapshot_handler:=tfrm_snapshot_handler.create(application);

    frm_snapshot_handler.show;
    frm_snapshot_handler.loadsnapshots(frm_save_snapshots.saved);
  end;

end;

procedure td3d_message_handler.set_console_cursor_pos;
var s: string;
begin
  if console.cursor<>nil then
  begin
    console.cursor.y:=console.commandline.y;

    s:=copy(console.commandline.Text,1, console.cursorpos);

    console.cursor.x:=console.fontmap.calculate_font_width(s);
  end;
end;

procedure td3d_message_handler.dokeyboard;
var virtualkey: dword;
    scancode: dword;

    c,c2: string;
    s: pchar;
    old: tstrings;
    p: tpicture;
    f: tfont;
    maxlines: integer;
    currentlines: integer;
    i: integer;
    l: string;
begin

  owner.shared.console.lastmessage.uMsg:=0;

  if assigned(owner.onkeydown) then
  begin
    if owner.onkeydown(lastmessage.wParam, pchar(@lastmessage.character)) then
      owner.shared.console.lastmessage.uMsg:=1;

  end;

  if (owner.shared.console.hasconsole=0) or (owner.shared.console.consolevisible=0) then exit;

  if console.background=nil then
  begin
    owner.begin_texture_update;

    try
      p:=tpicture.Create;
      p.png.canvas.brush.color:=clBlack;
      p.png.width:=1;
      p.png.height:=1;

      console.backgroundtexture:=td3d_hook_texture.Create(owner, p);
      p.free;

      console.background:=td3d_hook_sprite.create(owner, console.backgroundtexture);

      console.background.width:=-1;
      console.background.height:=owner.getHeight div 2;
      console.background.x:=0;
      console.background.y:=owner.getHeight div 2;
      console.background.alphaBlend:=0.80;

      p:=tpicture.Create;
      p.png.canvas.brush.color:=clWhite;
      p.png.width:=1;
      p.png.height:=1;
      p.png.Canvas.Pixels[0,0]:=clWhite;
      console.cursortexture:=td3d_hook_texture.Create(owner, p);
      p.free;

      console.cursor:=td3d_hook_sprite.create(owner, console.cursortexture);

      f:=tfont.create;
      f.Assign(mainform.Font);
      f.color:=clWhite;
      f.Size:=f.size*2;

      console.fontmap:=td3d_hook_fontmap.Create(owner, f);
      console.commandline:=td3d_hook_text_container.create(owner, console.fontmap, 0, owner.getHeight-console.fontmap.height,'',256);

      console.seperator:=td3d_hook_sprite.create(owner, console.cursortexture);
      console.seperator.x:=0;
      console.seperator.y:=owner.getHeight-console.fontmap.height;
      console.seperator.height:=1;
      console.seperator.width:=-1;

      console.output:=td3d_hook_text_container.create(owner, console.fontmap, 0, owner.getHeight div 2,'',8192);

      console.cursor.width:=3;
      console.cursor.height:=console.fontmap.height;

    finally
      owner.end_texture_update;
    end;
  end;

  set_console_cursor_pos;

  if lastmessage.uMsg=$ffffffff then
  begin
    console.background.visible:=true;
    console.seperator.visible:=true;
    console.cursor.visible:=true;
    console.output.visible:=true;
    console.commandline.visible:=true;
    exit;
  end;

  if lastmessage.uMsg=$fffffffe then
  begin
    console.background.visible:=false;
    console.seperator.visible:=false;
    console.cursor.visible:=false;
    console.output.visible:=false;
    console.commandline.visible:=false;
    exit;
  end;

  virtualkey:=lastmessage.wParam;
  scancode:=(lastmessage.lparam shr 16) and $FF;

  owner.begin_texture_update;

  case virtualkey of
    VK_RETURN:
    begin

      console.log.add(console.commandline.Text);

      old:=lua_oldprintoutput;
      lua_set_print_output(console.log);
      lua_dostring(lua_vm, pchar(console.commandline.Text));
      lua_set_print_output(old);

      maxlines:=trunc((console.seperator.y-console.background.y) / console.output.FontMap.height);
      currentlines:=0;
      l:='';
      for i:=max(0, console.log.Count-maxlines) to console.log.Count-1 do
      begin
        l:=l+console.log[i]+#13#10;

        inc(currentlines);
        if (currentlines>=maxlines) then break;
      end;

      console.output.y:=console.seperator.y-(currentlines*console.output.FontMap.height);
      console.output.Text:=l;

      console.commandline.Text:='';
      console.cursorpos:=0;
    end;
    VK_LEFT:
    begin
      if console.cursorpos>0 then
        dec(console.cursorpos);
    end;

    VK_RIGHT:
    begin
      if console.cursorpos<length(console.commandline.Text) then
        inc(console.cursorpos);
    end;
    VK_BACK:
    begin

      if console.cursorpos>0 then
      begin
        c:=copy(console.commandline.text, 1, console.cursorpos-1);
        c2:=copy(console.commandline.text, console.cursorpos+1, length(console.commandline.Text));
        console.commandline.text:=c+c2;
        dec(console.cursorpos);
      end;
    end;

    VK_DELETE:
    begin

      c:=copy(console.commandline.text, 1, console.cursorpos);
      c2:=copy(console.commandline.text, console.cursorpos+2, length(console.commandline.text));
      console.commandline.text:=c+c2;
    end
    else
    begin

      if lastmessage.character<>0 then
      begin

        s:=@lastmessage.character;

        c:=copy(console.commandline.text, 1, console.cursorpos);
        c2:=copy(console.commandline.text, console.cursorpos+1, length(console.commandline.text));

        console.commandline.text:=c+s+c2;

        inc(console.cursorpos);
      end;
    end;
  end;

  set_console_cursor_pos;

  owner.end_texture_update;

end;

procedure td3d_message_handler.doclick;
begin
  if assigned(owner.onclick) then
    owner.onclick(td3d_hook_render_object(owner.commandlist[rendercommandid]), x,y);
end;

procedure td3d_message_handler.execute;
var eventlist: array of THandle;
    r: dword;

    cursor: boolean;
    cursorstart: dword;
begin
  cursorstart:=gettickcount;
  console.log:=tstringlist.create;
  console.cursorpos:=0;

  setlength(eventlist,3);
  eventlist[0]:=owner.hasclickevent;
  eventlist[1]:=owner.haskeyboardevent;
  eventlist[2]:=owner.snapshot_done;

  while (not terminated) do
  begin
    r:=WaitForMultipleObjects(3, @eventlist[0], false, 100);
    case r of
      WAIT_OBJECT_0:
      begin

        x:=owner.shared.clickedx;
        y:=owner.shared.clickedy;
        rendercommandid:=owner.shared.clickedoverlay;
        SetEvent(owner.hashandledclickevent);

        Synchronize(doclick);
      end;

      WAIT_OBJECT_0+1:
      begin

        lastmessage:=owner.shared.console.lastmessage;
        Synchronize(dokeyboard);
        SetEvent(owner.hashandledkeyboardevent);
        cursorstart:=GetTickCount;
      end;

      WAIT_OBJECT_0+2:
      begin

        synchronize(handle_snapshot);
      end;
    end;

    if (owner.shared.console.consolevisible=1) and (console.cursor<>nil) then
      console.cursor.visible:=(((GetTickCount-cursorstart) mod 1000)<500);

  end;

end;

procedure td3d_hook_render_object.setRotation(v: single);
begin
  if fRotation=v then exit;

  beginUpdate;
  fRotation:=v;
  endUpdate;
end;

procedure td3d_hook_render_object.set_center_x(v: single);
begin
  if fcenterX=v then exit;

  beginUpdate;
  fcenterX:=v;
  endUpdate;
end;

procedure td3d_hook_render_object.set_center_y(v: single);
begin
  if fcenterY=v then exit;

  beginUpdate;
  fcenterY:=v;
  endUpdate;
end;

procedure td3d_hook_render_object.setAlphaBlend(v: single);
begin
  if falphablend=v then exit;

  BeginUpdate;
  falphablend:=v;
  endUpdate;
end;

procedure td3d_hook_render_object.setX(v: single);
begin
  if fx=v then exit;

  beginUpdate;
  fx:=v;
  endUpdate;
end;

procedure td3d_hook_render_object.setY(v: single);
begin
  if fy=v then exit;

  beginUpdate;
  fy:=v;
  endUpdate;
end;

procedure td3d_hook_render_object.setVisible(state: boolean);
begin
  if fvisible=state then exit;

  beginUpdate;
  fvisible:=state;
  endUpdate;
end;

procedure td3d_hook_render_object.setZOrder(newpos: integer);
var
  mypos: integer;
  replaced: td3d_hook_render_object;
begin

  mypos:=zorder;
  if (newpos<>mypos) and (newpos<owner.commandlist.count) then
  begin
    replaced:=td3d_hook_render_object(owner.commandlist[newpos]);

    owner.begin_command_list_update;

    owner.render_command_list^[newpos].command:=integer(rc_ignored);
    owner.render_command_list^[mypos].command:=integer(rc_ignored);

    owner.commandlist[newpos]:=self;
    owner.commandlist[mypos]:=replaced;

    update_render_command;
    if replaced<>nil then
      replaced.update_render_command;

    owner.end_command_list_update;
  end;
end;

function td3d_hook_render_object.getIndex: integer;
begin
  result:=owner.commandlist.IndexOf(self);
end;

procedure td3d_hook_render_object.beginUpdate;
begin
  inc(updatecount);
end;

procedure td3d_hook_render_object.endUpdate;
begin
  if updatecount>0 then
    dec(updatecount);

  if updatecount=0 then
    update_render_command;
end;

destructor td3d_hook_render_object.destroy;
var index: integer;
begin
  index:=getindex;
  owner.render_command_list^[Index].command:=integer(rc_ignored);
  owner.commandlist[index]:=nil;

  inherited destroy;
end;

constructor td3d_hook_render_object.create(owner: td3d_hook);
begin
  self.owner:=owner;
  falphablend:=1;
  fvisible:=true;
  owner.commandlist.Add(self);
end;

procedure td3d_hook_text_container.setText(s: string);
var
  x: ptruint;
  nul: byte;
begin
  BeginUpdate;

  fText:=s;
  if length(s)+1>maxTextLength then
  begin
    if address_of_text<>0 then
      owner.memman.dealloc(address_of_text);

    maxTextLength:=length(s)+16;
    address_of_text:=owner.memman.alloc(maxTextLength);
  end;

  if s='' then
  begin
    nul:=0;
    WriteProcessMemory(processhandle, pointer(address_of_text), @nul, 1, x);
  end
  else
    WriteProcessMemory(processhandle, pointer(address_of_text), @s[1], length(s)+1, x);

  endUpdate;
end;

procedure td3d_hook_text_container.setFontMap(fm: td3d_hook_fontmap);
begin
  BeginUpdate;
  f_font_map:=fm;
  endUpdate;
end;

procedure td3d_hook_text_container.update_render_command;
var index: integer;
begin
  index:=getindex;
  owner.begin_command_list_update;

  if (index<>-1) and (f_font_map<>nil) and (fVisible) then
  begin
    if owner.render_command_list^[index].command<>integer(rc_draw_font) then
      owner.render_command_list^[index].command:=integer(rc_ignored);

    owner.render_command_list^[index].x:=x;
    owner.render_command_list^[index].y:=y;
    owner.render_command_list^[index].rotation:=degtorad(Rotation);
    owner.render_command_list^[index].centerx:=centerx;
    owner.render_command_list^[index].centery:=centery;
    owner.render_command_list^[index].alphablend:=alphablend;
    owner.render_command_list^[index].Font.fontid:=f_font_map.getID;
    owner.render_command_list^[index].Font.address_of_text:=address_of_text;

    owner.render_command_list^[index].command:=integer(rc_draw_font);
  end
  else
    owner.render_command_list^[index].command:=integer(rc_ignored);

  owner.end_command_list_update;
end;

destructor td3d_hook_text_container.destroy;
begin
  if address_of_text<>0 then
    owner.memman.dealloc(address_of_text);
  inherited destroy;
end;

constructor td3d_hook_text_container.create(owner: td3d_hook; fontmap: td3d_hook_fontmap; x,y: single; text: string; minsize: integer=0);
begin
  inherited create(owner);

  beginupdate;

  if minsize<>0 then
  begin
    maxTextLength:=minsize;
    address_of_text:=owner.memman.alloc(maxTextLength);
  end;

  self.x:=x;
  self.y:=y;
  self.FontMap:=fontmap;
  self.text:=text;

  endUpdate;
end;

procedure td3d_hook_sprite.setWidth(v: integer);
begin
  beginUpdate;
  fwidth:=v;
  endUpdate;
end;

procedure td3d_hook_sprite.setHeight(v: integer);
begin
  beginUpdate;
  fheight:=v;
  endUpdate;
end;

procedure td3d_hook_sprite.setTexture(s: td3d_hook_texture);
begin
  BeginUpdate;
  ftexture:=s;
  width:=s.width;
  height:=s.height;
  EndUpdate;
end;

procedure td3d_hook_sprite.update_render_command;
var index: integer;
begin
  index:=getindex;

  owner.begin_command_list_update;

  if (index<>-1) and (texture<>nil) and (fVisible) then
  begin
    if owner.render_command_list^[index].command<>integer(rc_draw_sprite) then
      owner.render_command_list^[index].command:=integer(rc_ignored);

    owner.render_command_list^[index].x:=x;
    owner.render_command_list^[index].y:=y;
    owner.render_command_list^[index].rotation:=degtorad(rotation);
    owner.render_command_list^[index].centerX:=centerx;
    owner.render_command_list^[index].centerY:=centery;

    owner.render_command_list^[index].alphablend:=alphablend;
    owner.render_command_list^[index].Sprite.width:=width;
    owner.render_command_list^[index].Sprite.height:=height;
    owner.render_command_list^[index].Sprite.textureid:=texture.getID;
    owner.render_command_list^[index].command:=integer(rc_draw_sprite);
  end
  else
    owner.render_command_list^[index].command:=integer(rc_ignored);

  owner.end_command_list_update;
end;

constructor td3d_hook_sprite.create(owner: td3d_hook; texture: td3d_hook_texture);
begin
  inherited create(owner);
  beginupdate;

  setTexture(texture);
  endUpdate;
end;

function td3d_hook_fontmap.calculate_font_width(s:string): integer;
var cwa: PWordarray;
  i: integer;
  c: byte;
begin
  result:=0;
  cwa:=localfontmapcopy.memory;
  for i:=1 to length(s) do
  begin
    c:=ord(s[i]);
    if c in [32..127] then
      inc(result,cwa[c-32+1]);
  end;
end;

procedure fix_alpha(a_png: TPortableNetworkGraphic);
type
  t_color32 = packed record
    B, G, R, A: Byte;
  end;
  p_color32=^t_color32;
  t_color32_array = array[0..0] of t_color32;
  p_color32_array = ^t_color32_array;
var
  x, y: Integer;
  Line: p_color32_array;

  R,G,B: Integer;
begin

  R := a_png.TransparentColor and $ff;
  G := (a_png.TransparentColor shr 8) and $ff;
  B := (a_png.TransparentColor shr 16) and $ff;

  a_png.BeginUpdate;
  for y := 0 to a_png.Height - 1 do
  begin
    {$warn 5044 off}
    Line := a_png.ScanLine[y];
    for x := 0 to a_png.Width - 1 do
    begin
      if (Line^[x].R=R) and (Line^[x].G=G)  and (Line^[x].B=B) then
        Line^[x].A := 0
      else
        Line^[x].A := 255;
    end;
    {$warn 5044 on}
  end;
  a_png.EndUpdate;
end;

procedure td3d_hook_fontmap.ChangeFont(font: TFont);
var s: string;
    i: integer;
    charpos: integer;

    p: TPicture;

    charwidth: word;

    newblock: pointer;
    x: ptruint;
begin
  p:=TPicture.Create;
  p.PNG.PixelFormat:=pf32bit;
  p.png.canvas.font:=font;
  p.png.canvas.brush.color:=InvertColor(font.color);
  p.png.Transparent:=true;
  p.png.TransparentColor:=p.png.canvas.brush.color;
  p.png.width:=100;
  p.png.height:=100;

  s:='';
  for i:=32 to 127 do
    s:=s+chr(i);

  fheight:=p.png.canvas.GetTextHeight(s);

  fwidth:=0;
  for i:=32 to 127 do
    fwidth:=fwidth+p.png.canvas.GetTextWidth(chr(i));

  p.png.Width:=fwidth;
  p.png.height:=fheight;

  if localfontmapcopy<>nil then
    freeandnil(localfontmapcopy);

  localfontmapcopy:=tmemorystream.create;
  localfontmapcopy.WriteBuffer(fheight, sizeof(word));

  charpos:=0;
  for i:=32 to 127 do
  begin
    p.PNG.canvas.TextOut(charpos, 0, chr(i));
    charwidth:=p.png.Canvas.GetTextWidth(chr(i));
    localfontmapcopy.WriteBuffer(charwidth,2);
    charpos:=charpos+charwidth;
  end;

  fix_alpha(p.PNG);

  newblock:=pointer(owner.memman.alloc(localfontmapcopy.size));

  if newblock<>nil then
  begin
    if WriteProcessMemory(processhandle, newblock, localfontmapcopy.memory, localfontmapcopy.size, x) then
    begin
      owner.begin_texture_update;

      owner.tea[id].address_of_fontmap:=qword(newblock);
      owner.tea[id].has_been_updated:=1;

      if (resource<>0) then
        owner.memman.dealloc(fontmapdata);

      load_texture_by_picture(p);
      owner.end_texture_update;

      fontmapdata:=qword(newblock);
    end;
  end;

end;

destructor td3d_hook_fontmap.destroy;
begin
  if fontmapdata<>0 then
    owner.memman.dealloc(fontmapdata);

  inherited destroy;
end;

constructor td3d_hook_fontmap.Create(owner: td3d_hook; font: TFont);
begin
  inherited create(owner);
  ChangeFont(font);

end;

procedure td3d_hook_texture.load_texture_by_picture(picture: TPicture);
var m: tmemorystream;
    newblock: pointer;
    x: ptruint;
    msp: pointer;
    s: integer;
begin
  m:=TMemoryStream.create;
  picture.PNG.SaveToStream(m);

  owner.begin_texture_update;

  newblock:=pointer(owner.memman.alloc(m.size));
  if newblock<>nil then
  begin
    msp:=m.Memory;
    s:=m.size;
    if WriteProcessMemory(processhandle, newblock, m.memory, m.size, x) then
    begin
      owner.tea[id].address_of_texture:=qword(newblock);
      owner.tea[id].Size:=m.size;
      owner.tea[id].has_been_updated:=1;

      if (resource<>0) then
        owner.memman.dealloc(resource);

      fheight:=picture.Height;
      fwidth:=picture.Width;
    end;

    resource:=qword(newblock);
  end;

  m.free;

  owner.end_texture_update;
end;

function td3d_hook_texture.getID: integer;
begin
  result:=id;
end;

destructor td3d_hook_texture.destroy;
begin
  owner.begin_texture_update;

  owner.tea[id].address_of_texture:=0;
  owner.tea[id].has_been_updated:=1;

  if resource<>0 then
    owner.memman.dealloc(resource);

  owner.textures[id]:=nil;
  owner.end_texture_update;
  inherited destroy;
end;

constructor td3d_hook_texture.Create(owner: td3d_hook);
var i: integer;
begin
  self.owner:=owner;
  id:=-1;

  for i:=0 to owner.textures.count-1 do
    if owner.textures[i]=nil then
    begin
      id:=i;
      owner.textures[id]:=self;
      break;
    end;

  if id=-1 then
    id:=owner.textures.add(self);
end;

constructor td3d_hook_texture.Create(owner: td3d_hook; picture: TPicture);
var m: TMemoryStream;
begin
  create(owner);

  load_texture_by_picture(picture);
end;

procedure td3d_hook.set_snapshot_options(path: string; full, small: dword; Progressive: boolean; cleardepthbuffer: boolean; savepng: boolean; picture_format: integer);
begin

  shared.snapshotdir:=IncludeTrailingPathDelimiter(path);
  shared.snapshot_key:=full;

  if Progressive then
  begin
    shared.progressive_snapshot:=1;
    shared.small_snapshot_key:=0;
  end
  else
  begin
    shared.progressive_snapshot:=0;
    shared.small_snapshot_key:=small;
  end;

  shared.snapshot_image_format:=picture_format;

  if cleardepthbuffer then shared.also_clear_depth_buffer:=1 else shared.also_clear_depth_buffer:=0;
  if savepng then shared.save_png_seperate_as_well:=1 else shared.save_png_seperate_as_well:=0;

end;

procedure td3d_hook.setOnKeyDown(s: td3d_key_down_event);
begin
  if assigned(s) then
  begin
    fonKeyDown:=s;
    shared.has_on_key:=1;
  end
  else
    shared.has_on_key:=0;

end;

procedure td3d_hook.enable_console(virtualkey: DWORD);
begin
  shared.console.hasconsole:=1;
  shared.console.consolekey:=virtualkey;
end;

function td3d_hook.get_disabled_z_buffer: boolean;
begin
  result:=shared.disabled_z_buffer=1;
end;

procedure td3d_hook.set_disabled_z_buffer(state: boolean);
begin
  if state then
    shared.disabled_z_buffer:=1
  else
    shared.disabled_z_buffer:=0;
end;

function td3d_hook.get_wireframe_mode: boolean;
begin
  result:=shared.wireframe=1;
end;

procedure td3d_hook.set_wireframe_mode(state: boolean);
begin
  if state then
    shared.wireframe:=1
  else
    shared.wireframe:=0;
end;

function td3d_hook.get_mouse_clip: boolean;
begin
  result:=shared.clipmouseinwindow=1;
end;

procedure td3d_hook.set_mouse_clip(state: boolean);
begin
  if state then
    shared.clipmouseinwindow:=1
  else
    shared.clipmouseinwindow:=0;
end;

function td3d_hook.getWidth: integer;
var x: trect;
begin
  if (shared<>nil) and (GetClientRect(shared.last_hwnd, x)) then
    result:=x.Right-x.left
  else
    result:=0;
end;

function td3d_hook.getHeight: integer;
var x: trect;
begin
  if (shared<>nil) and (GetClientRect(shared.last_hwnd, x)) then
    result:=x.bottom-x.top
  else
    result:=0;
end;

procedure td3d_hook.set_command_list_lock_feature(state: boolean);
begin
  shared.use_command_list_lock:=integer(state);
end;

procedure td3d_hook.begin_command_list_update;
begin
  if self=nil then
    raise exception.create(rs_the_d3dhook_object_has_not_been_created_yet);

  commandlist_cs.enter;

  if isupdating_cl=0 then
    WaitForSingleObject(command_list_lock, INFINITE);

  inc(isupdating_cl);
end;

procedure td3d_hook.end_command_list_update;
begin
  render_command_list^[commandlist.count].command:=integer(rc_end_of_commandlist);

  if isupdating_cl>0 then
  begin
    dec(isupdating_cl);
    if isupdating_cl=0 then
      SetEvent(command_list_lock);
  end;

  commandlist_cs.leave;

end;

procedure td3d_hook.begin_texture_update;
begin
  if isupdating=0 then
  begin
    begin_command_list_update;
    WaitForSingleObject(texture_lock, INFINITE);
  end;

  inc(isupdating);
end;

procedure td3d_hook.end_texture_update;
begin
  if isupdating>0 then
  begin
    dec(isupdating);
    if isupdating=0 then
    begin
      shared.texture_count:=textures.count;
      shared.texturelist_has_update:=1;

      SetEvent(texture_lock);

      end_command_list_update;
    end;
  end;
end;

function td3d_hook.create_font_map(f: TFont): td3d_hook_fontmap;
begin
  begin_texture_update;
  result:=td3d_hook_fontmap.Create(self, f);
  end_texture_update;
end;

function td3d_hook.create_text_container(fontmap: td3d_hook_fontmap; x,y: single; text: string): td3d_hook_text_container;
begin
  begin_command_list_update;
  try
    result:=td3d_hook_text_container.create(self, fontmap, x,y,text);
  finally
    end_command_list_update;
  end;
end;

function td3d_hook.createTexture(f: string): td3d_hook_texture; overload;
var p: TPicture;
begin
  p:=tpicture.Create;
  begin_texture_update;
  try
    p.LoadFromFile(f);
    result:=td3d_hook_texture.Create(self, p);
  finally
    p.free;
    end_texture_update;
  end;
end;

function td3d_hook.createTexture(p: TPicture): td3d_hook_texture;
begin
  begin_texture_update;
  result:=td3d_hook_texture.Create(self, p);
  end_texture_update;
end;

function td3d_hook.create_sprite(texture: td3d_hook_texture): td3d_hook_sprite;
begin
  begin_command_list_update;
  result:=td3d_hook_sprite.create(self, texture);
  end_command_list_update;
end;

destructor td3d_hook.Destroy;
var i: integer;
begin
  if messagehandler<>nil then
  begin
    messagehandler.terminate;
    messagehandler.Free;
  end;

  if hooked then
  begin

    begin_command_list_update;

    for i:=0 to commandlist.Count-1 do
      if commandlist[i]<>nil then
        td3d_hook_render_object(commandlist[i]).free;

    if commandlist.count>0 then
      render_command_list^[0].command:=integer(rc_ignored);

    end_command_list_update;

    begin_texture_update;

    for i:=0 to textures.Count-1 do
      if textures[i]<>nil then
        td3d_hook_texture(textures[i]).Free;

    end_texture_update;

  end;

  UnmapViewOfFile(shared);
  closehandle(fmhandle);

  commandlist.free;
  textures.free;

  memman.free;

  d3d_hook:=nil;

  inherited destroy;
end;

constructor td3d_hook.create(size: integer; hookhwnd: boolean=true);
var h: thandle;
    s: TStringList;

    alreadyhooked: boolean;
begin
  memman:=t_remote_memory_manager.create;
  textures:=TList.create;
  commandlist:=TList.create;

  commandlist_cs:=TCriticalSection.create;

  sharename:='CED3D_'+inttostr(processhandler.ProcessID);

  fprocessid:=processhandler.processid;
  maxsize:=size;

  create_shared_memory(sharename, sizeof(td3d_hook_shared)+maxsize);

  fmhandle:=OpenFileMapping(FILE_MAP_EXECUTE or FILE_MAP_READ or FILE_MAP_WRITE, false, pchar(sharename));
  if fmhandle=0 then
    raise exception.create(rs_d3d_hook_failure_to_open_the_shared_memory_object);

  shared:=MapViewOfFile(fmhandle,FILE_MAP_EXECUTE or FILE_MAP_READ or FILE_MAP_WRITE, 0,0,0);

  if shared=nil then
    raise exception.create(rs_d3d_hook_failure_to_map_the_shared_memory_object);

  alreadyhooked:=shared.initialized=$dbcedbce;

  if not alreadyhooked then
  begin
    ZeroMemory(shared, sizeof(td3d_hook_shared));
    shared.texturelist:=sizeof(td3d_hook_shared)+(maxsize div 2);
    shared.debloat_engine_dir:=debloat_engine_dir;
    shared.use_command_list_lock:=1;
  end;

  tea:=p_texture_entry_array(ptruint(shared)+shared.texturelist);
  render_command_list:=p_render_command_array(ptruint(shared)+sizeof(td3d_hook_shared));

  if alreadyhooked then
  begin
    DuplicateHandle(processhandle, shared.texture_lock, GetCurrentProcess, @texture_lock, 0, false,DUPLICATE_SAME_ACCESS);
    DuplicateHandle(processhandle, shared.command_list_lock, GetCurrentProcess, @command_list_lock, 0, false,DUPLICATE_SAME_ACCESS);
    DuplicateHandle(processhandle, shared.snapshot_done, GetCurrentProcess, @snapshot_done, 0, false,DUPLICATE_SAME_ACCESS);

    begin_texture_update;
    render_command_list^[0].command:=integer(rc_end_of_commandlist);
    shared.texture_count:=0;
    end_texture_update;
  end
  else
  begin
    if hookhwnd then
      shared.hookwnd:=1;

    h:=CreateEventA(nil, true, false, pchar(sharename+'_READY'));

    if (h<>0) then
    begin

      if hookhwnd then
      begin
        hasclickevent:=CreateEventA(nil, false, false, pchar(sharename+'_HASCLICK'));
        hashandledclickevent:=CreateEventA(nil, false, true, pchar(sharename+'_HANDLEDCLICK'));

        haskeyboardevent:=CreateEventA(nil, false, false, pchar(sharename+'_HASKEYBOARD'));
        hashandledkeyboardevent:=CreateEventA(nil, false, true, pchar(sharename+'_HANDLEDKEYBOARD'));

        messagehandler:=td3d_message_handler.Create(true);
        messagehandler.owner:=self;
        messagehandler.start;
      end;

      texture_lock:=CreateEventA(nil, false, true, nil);
      DuplicateHandle(GetCurrentProcess, texture_lock, processhandle, @shared.texture_lock,0, false,DUPLICATE_SAME_ACCESS);

      command_list_lock:=CreateEventA(nil, false, true, nil);
      DuplicateHandle(GetCurrentProcess, command_list_lock, processhandle, @shared.command_list_lock,0, false,DUPLICATE_SAME_ACCESS);

      snapshot_done:=CreateEventA(nil, false, false, nil);
      DuplicateHandle(GetCurrentProcess, snapshot_done, processhandle, @shared.snapshot_done,0, false,DUPLICATE_SAME_ACCESS);

      shared.can_do_snapshot:=1;

      symhandler.reinitialize;
      symhandler.waitforsymbolsloaded(true, 'kernel32.dll');
      if processhandler.is64Bit then
        inject_dll(debloat_engine_dir+'d3dhook64.dll')
      else
        inject_dll(debloat_engine_dir+'d3dhook.dll');

      WaitForSingleObject(h, INFINITE);
      closehandle(h);

      s:=tstringlist.create;
      try
        if shared.d3d9_present<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d9_present,8), inttohex(shared.d3d9_newpresent,8),  inttohex(shared.d3d9_originalpresent,8), '0');

        if shared.d3d9_reset<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d9_reset,8), inttohex(shared.d3d9_newreset,8),  inttohex(shared.d3d9_originalreset,8), '1');

        if shared.dxgi_present<>0 then
          generate_api_hook_script(s, inttohex(shared.dxgi_present,8), inttohex(shared.dxgi_newpresent,8),  inttohex(shared.dxgi_originalpresent,8), '2');

        if shared.d3d9_drawprimitive<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d9_drawprimitive,8), inttohex(shared.d3d9_newdrawprimitive,8),  inttohex(shared.d3d9_originaldrawprimitive,8), '3');

        if shared.d3d9_drawindexedprimitive<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d9_drawindexedprimitive,8), inttohex(shared.d3d9_newdrawindexedprimitive,8),  inttohex(shared.d3d9_originaldrawindexedprimitive,8), '4');

        if shared.d3d9_drawprimitiveup<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d9_drawprimitiveup,8), inttohex(shared.d3d9_newdrawprimitiveup,8),  inttohex(shared.d3d9_originaldrawprimitiveup,8), '5');

        if shared.d3d9_drawindexedprimitiveup<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d9_drawindexedprimitiveup,8), inttohex(shared.d3d9_newdrawindexedprimitiveup,8),  inttohex(shared.d3d9_originaldrawindexedprimitiveup,8), '6');

        if shared.d3d9_drawrectpatch<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d9_drawrectpatch,8), inttohex(shared.d3d9_newdrawrectpatch,8),  inttohex(shared.d3d9_originaldrawrectpatch,8), '7');

        if shared.d3d9_drawtripatch<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d9_drawtripatch,8), inttohex(shared.d3d9_newdrawtripatch,8),  inttohex(shared.d3d9_originaldrawtripatch,8), '8');

        if shared.d3d10_drawindexed<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d10_drawindexed,8), inttohex(shared.d3d10_newdrawindexed,8),  inttohex(shared.d3d10_originaldrawindexed,8), '9');

        if shared.d3d10_draw<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d10_draw,8), inttohex(shared.d3d10_newdraw,8),  inttohex(shared.d3d10_originaldraw,8), '10');

        if shared.d3d10_drawindexedinstanced<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d10_drawindexedinstanced,8), inttohex(shared.d3d10_newdrawindexedinstanced,8),  inttohex(shared.d3d10_originaldrawindexedinstanced,8), '11');

        if shared.d3d10_drawinstanced<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d10_drawinstanced,8), inttohex(shared.d3d10_newdrawinstanced,8),  inttohex(shared.d3d10_originaldrawinstanced,8), '12');

        if shared.d3d10_drawauto<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d10_drawauto,8), inttohex(shared.d3d10_newdrawauto,8),  inttohex(shared.d3d10_originaldrawauto,8), '13');

        if shared.d3d11_drawindexed<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d11_drawindexed,8), inttohex(shared.d3d11_newdrawindexed,8),  inttohex(shared.d3d11_originaldrawindexed,8), '14');

        if shared.d3d11_draw<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d11_draw,8), inttohex(shared.d3d11_newdraw,8),  inttohex(shared.d3d11_originaldraw,8), '15');

        if shared.d3d11_drawindexedinstanced<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d11_drawindexedinstanced,8), inttohex(shared.d3d11_newdrawindexedinstanced,8),  inttohex(shared.d3d11_originaldrawindexedinstanced,8), '16');

        if shared.d3d11_drawinstanced<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d11_drawinstanced,8), inttohex(shared.d3d11_newdrawinstanced,8),  inttohex(shared.d3d11_originaldrawinstanced,8), '17');

        if shared.d3d11_drawauto<>0 then
          generate_api_hook_script(s, inttohex(shared.d3d11_drawauto,8), inttohex(shared.d3d11_newdrawauto,8),  inttohex(shared.d3d11_originaldrawauto,8), '18');

        if shared.dxgi_resizebuffers<>0 then
          generate_api_hook_script(s, inttohex(shared.dxgi_resizebuffers,8), inttohex(shared.dxgi_newresizebuffers,8),  inttohex(shared.dxgi_originalresizebuffers,8), '19');

        if (s.count>0) and (not auto_assemble(s,false)) then
        begin

          clipboard.AsText:=s.text;
        end;

        shared.initialized:=$dbcedbce;
      finally
        s.free;
      end;

    end;
  end;

  hooked:=true;

end;

function safed3dhook(size: integer=16*1024*1024; hookwindow: boolean=true): td3d_hook;

var wr: DWORD;
begin
  if d3d_hook=nil then
  begin
    try
      d3d_hook:=td3d_hook.Create(size, hookwindow);
    except
      d3d_hook:=nil;
    end;
  end
  else
  begin
    if d3d_hook.processid<>processid then
    begin
      d3d_hook.Free;
      try
        d3d_hook:=td3d_hook.Create(size, hookwindow);
      except
        d3d_hook:=nil;
      end;
    end
    else
    begin

      wr:=WaitForSingleObject(processhandle, 0);
      if wr<>WAIT_TIMEOUT then
        freeandnil(d3d_hook);

    end;

  end;

  result:=d3d_hook;

end;

{$endif}

end.
