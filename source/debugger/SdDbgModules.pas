{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{                                                          }
{**********************************************************}

unit SdDbgModules;

{ D7 Studio debugger - a 32-bit process seen from outside: its memory, the modules loaded in it with
  their debug information (SdDbgTD32) or their export tables, the routine and source line of a code
  address, and the walk of a thread's stack.

  TDbgProcessView does all of it through two reads a descendant gives: ReadMemRaw (the process's
  memory as it is) and ReadCode (its code as the program has it - the debugger hides its breakpoints
  there). The debugger (TDebugger), the profiler (TSdSampler) and the crash log - D7 Studio's own
  process - are such views; the modules are added and removed by them (AddModule, RemoveModule).

  The module list is guarded by Lock / Unlock: one thread may add and free modules while another
  asks; a caller that keeps a module beyond one call holds the lock while it uses it. }

interface

uses
  Windows, SysUtils, Classes, SdDbgTD32, SdDbgDisasm;

type
  { a place in the program: a routine, its module, its source line }
  TDbgFrame = record
    Address: Cardinal;       // current EIP for frame 0, return address for callers
    FrameBase: Cardinal;     // EBP of the frame (0 if unknown)
    ProcName: string;        // e.g. 'Unit1.TForm1.Button1Click'; '' if unknown
    ModuleName: string;      // exe/dll file name
    FileName: string;        // full path when resolvable through the source folders, else the name from the debug info
    Line: Integer;           // 0 if none
  end;

  { the routine that holds an address: its name without an offset, where it begins (0: unknown), its
    module, its source line - by the debug information, else by the module's exports (Exported) }
  TDbgPlace = record
    Routine: string;         // 'Unit.TClass.Method', a DLL's 'module.Name'; '' unknown
    Start: Cardinal;         // the routine's first address (the export's for an exported name)
    ModuleName: string;
    FileName: string;        // resolved as ResolveSource does; '' none
    Line: Integer;           // 0 none
    Exported: Boolean;
  end;

  { a frame of a walked stack: its code address, its frame pointer, its stack pointer, where its
    return address lies (0: the last frame) }
  TFrameEx = record
    Addr: Cardinal;
    EBP: Cardinal;
    ESP: Cardinal;
    RetLoc: Cardinal;
  end;
  TFrameExArray = array of TFrameEx;

  TDbgModule = class
  public
    Base, Size: Cardinal;
    Name, Path: string;
    Info: TTD32Info;           // nil when there is no debug information
    OwnsInfo: Boolean;
    ExecLo, ExecHi: array[0..7] of Cardinal;
    ExecCount: Integer;
    SrcPaths: TStringList;     // resolved source file names (index = source file index)
    ExpLoaded: Boolean;        // export table (used for names when there is no debug info)
    ExpByName: array of Cardinal;   // name RVAs in the PE's (name sorted) order
    ExpOrd: array of Word;
    ExpFuncs: array of Cardinal;    // function RVAs by ordinal index
    ExpKeys: TStringList;           // 'TClass@Method' of the Delphi exports (Objects: the name index), sorted
    ExpAddr: array of Cardinal;     // function RVAs sorted by address ...
    ExpAddrName: array of Cardinal; // ... and their name RVAs
    { ... and their names, read from the process once (ExportName): '' not read yet, a name read
      ends in #0 (also one that could not be read) }
    ExpAddrNames: array of string;
    destructor Destroy; override;
  end;

  TDbgProcessView = class
  private
    FLock: TRTLCriticalSection;
  protected
    FModules: TList;                 // TDbgModule
    FSrcDirs: TStringList;           // the folders ResolveSource searches
    { Size bytes of the process at Addr as they are: False when not all of them can be read }
    function ReadMemRaw(Addr: Cardinal; var Buf; Size: Integer): Boolean; virtual; abstract;
    { the source file of the name Name found some other way than the folders ('' none): the
      debugger's breakpoints name such files }
    function SourceByName(const Name: string): string; virtual;
    { M leaves the list (under the lock): what refers to its addresses goes too }
    procedure ModuleRemoving(M: TDbgModule); virtual;
    { M joined the list (under the lock) }
    procedure ModuleAdded(M: TDbgModule); virtual;
    { the #0-terminated name at Addr, at most MaxLen characters ('' when it cannot be read) }
    function ReadCStrRaw(Addr: Cardinal; MaxLen: Integer): string;
    procedure LoadExports(M: TDbgModule);
    procedure ExportKeys(M: TDbgModule);
    function ExportName(M: TDbgModule; I: Integer): string;
    { the code export of M nearest below Addr as it is exported (Raw), Ofs the distance; False when none
      lies near enough }
    function NearestExport(M: TDbgModule; Addr: Cardinal; out Raw: string; out Ofs: Cardinal): Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Lock;
    procedure Unlock;
    { Size bytes of code at Addr as the program has them (the debugger's breakpoints hidden) }
    function ReadCode(Addr: Cardinal; var Buf; Size: Integer): Boolean; virtual;
    { modules }
    function AddModule(Base: Cardinal; const Path: string; Info: TTD32Info; OwnsInfo: Boolean): TDbgModule;
    function ModuleByAddr(Addr: Cardinal): TDbgModule;
    function ModuleByBase(Base: Cardinal): TDbgModule;
    procedure RemoveModule(Base: Cardinal);
    procedure ClearModules;
    function ModuleCount: Integer;
    { the debug information of a module's file: its TD32 information (in the file or kept apart by D7
      Studio) - a program's (Exe) also its detailed map file -, nil when it has none; the caller owns it }
    class function DebugInfoOf(const Path: string; Exe: Boolean = False): TTD32Info;
    { the image loaded at Base is the file LocalFile: their PE headers name the same build - the
      sections' places, sizes and flags, the entry point, the sizes, the checksum, the time stamp. Delphi
      7's linker writes one time stamp into every build: the rest tells its builds apart }
    function ImageMatches(Base: Cardinal; const LocalFile: string): Boolean;
    { exports }
    function FindExport(M: TDbgModule; const Name: string): Cardinal;
    { the code export of M nearest below Addr: Name its routine ('Unit.Routine' for a Delphi export, the
      exported name of a DLL's), Ofs the distance; False when none lies near enough }
    function ExportAt(M: TDbgModule; Addr: Cardinal; out Name: string; out Ofs: Cardinal): Boolean;
    { ExportAt as one name: 'Unit.Routine' or 'module.Name', '+$ofs' after it when Addr is past the start }
    function ExportNameAt(M: TDbgModule; Addr: Cardinal): string;
    { symbols }
    function IsCodeAddr(Addr: Cardinal): Boolean; virtual;
    function IsReturnAddr(Addr: Cardinal; out CallTarget: Cardinal): Boolean;
    function ThunkTarget(Addr: Cardinal): Cardinal;
    function FindProcStart(Addr: Cardinal; out ProcStart: Cardinal; out Framed: Boolean): Boolean;
    function FindLineAbs(Addr: Cardinal; out M: TDbgModule; out L: TTDLine): Boolean;
    function HasLineAbs(Addr: Cardinal): Boolean;
    function ResolveSource(M: TDbgModule; Src: Integer): string;
    { the routine, module and source line of Addr; False when no module holds it }
    function PlaceOf(Addr: Cardinal; out P: TDbgPlace): Boolean;
    { PlaceOf as a frame: an exported name with '+$ofs' when Addr is past its start }
    function LocationOf(Addr: Cardinal; out Frame: TDbgFrame): Boolean;
    { the frames of a thread's stack from EIP, EBP, ESP, at most Max: through the frame pointers, the
      prologues and the stack's return addresses checked against their calls. TLB: the thread's
      information block (its stack's top), 0 unknown }
    function WalkFrames(TLB, EIP, EBP, ESP: Cardinal; Max: Integer): TFrameExArray;
    property SourceFolders: TStringList read FSrcDirs;
  end;

{ the long name of a file, as a usable name: a long name outside the code page stays the short
  one (SdFileNames) }
function LongPath(const S: string): string;
function IsAbsPath(const S: string): Boolean;

implementation

uses
  SdFileNames, SdEncoding, SdDbgEval;

function LongPath(const S: string): string;
begin
  Result := UsablePath(DisplayPath(S));
end;

function IsAbsPath(const S: string): Boolean;
begin
  Result := (Length(S) > 2) and ((S[2] = ':') or ((S[1] = '\') and (S[2] = '\')));
end;

{ TDbgModule }

destructor TDbgModule.Destroy;
begin
  if OwnsInfo then Info.Free;
  SrcPaths.Free;
  ExpKeys.Free;
  inherited Destroy;
end;

{ TDbgProcessView }

constructor TDbgProcessView.Create;
begin
  inherited Create;
  InitializeCriticalSection(FLock);
  FModules := TList.Create;
  FSrcDirs := TStringList.Create;
end;

destructor TDbgProcessView.Destroy;
begin
  ClearModules;
  FModules.Free;
  FSrcDirs.Free;
  DeleteCriticalSection(FLock);
  inherited Destroy;
end;

procedure TDbgProcessView.Lock;
begin
  EnterCriticalSection(FLock);
end;

procedure TDbgProcessView.Unlock;
begin
  LeaveCriticalSection(FLock);
end;

function TDbgProcessView.ReadCode(Addr: Cardinal; var Buf; Size: Integer): Boolean;
begin
  Result := ReadMemRaw(Addr, Buf, Size);
end;

function TDbgProcessView.SourceByName(const Name: string): string;
begin
  Result := '';
end;

procedure TDbgProcessView.ModuleRemoving(M: TDbgModule);
begin
end;

procedure TDbgProcessView.ModuleAdded(M: TDbgModule);
begin
end;

function TDbgProcessView.ReadCStrRaw(Addr: Cardinal; MaxLen: Integer): string;
var
  Trunc: Boolean;
begin
  // '' when unreadable: export names are looked up, not shown
  ReadCString(ReadMemRaw, Addr, MaxLen, Result, Trunc);
end;

{ modules }

function TDbgProcessView.ImageMatches(Base: Cardinal; const LocalFile: string): Boolean;
const
  HeaderSize = $400;
var
  Mem: array[0..HeaderSize - 1] of Byte;
  Disk: string;
  H, D: TPEHeaderInfo;
  PE, I: Integer;
begin
  Result := False;
  if (LocalFile = '') or not FileExists(LocalFile) or not ReadMemRaw(Base, Mem, HeaderSize) or
    not ParsePEHeader(Mem, HeaderSize, H) then Exit;
  Disk := ReadFileStart(LocalFile, HeaderSize);
  if (Length(Disk) < HeaderSize) or not ParsePEHeader(PChar(Disk)^, HeaderSize, D) then Exit;
  PE := PInteger(@Mem[$3C])^;
  if PInteger(@Disk[$3C + 1])^ <> PE then Exit;
  { the fields a build has, not the bytes: the loader rewrites the image base and zeroes some sections'
    file offsets in the image. The time stamp (file header + 8), the code and data sizes (optional header
    + 4, + 8), the checksum (+ 64), the entry point, the image's size, every section's place, sizes and
    flags }
  if (PCardinal(@Mem[PE + 8])^ <> PCardinal(@Disk[PE + 8 + 1])^) or
    not CompareMem(@Mem[PE + 24 + 4], @Disk[PE + 24 + 4 + 1], 8) or
    (PCardinal(@Mem[PE + 24 + 64])^ <> PCardinal(@Disk[PE + 24 + 64 + 1])^) or
    (H.EntryRVA <> D.EntryRVA) or (H.SizeOfImage <> D.SizeOfImage) or (Length(H.Sections) <> Length(D.Sections)) then
    Exit;
  for I := 0 to High(H.Sections) do
    if (H.Sections[I].VA <> D.Sections[I].VA) or (H.Sections[I].VSize <> D.Sections[I].VSize) or
      (H.Sections[I].RawSize <> D.Sections[I].RawSize) or (H.Sections[I].Flags <> D.Sections[I].Flags) then Exit;
  Result := True;
end;

function TDbgProcessView.AddModule(Base: Cardinal; const Path: string; Info: TTD32Info; OwnsInfo: Boolean): TDbgModule;
var
  Hdr: array[0..$3FF] of Byte;
  H: TPEHeaderInfo;
  I: Integer;
  VS: Cardinal;
begin
  Result := TDbgModule.Create;
  Result.Base := Base;
  Result.Path := Path;
  Result.Name := ExtractFileName(Path);
  Result.Info := Info;
  Result.OwnsInfo := OwnsInfo;
  Result.Size := $1000;
  // section table from the mapped image: its code sections
  if ReadMemRaw(Base, Hdr, SizeOf(Hdr)) and ParsePEHeader(Hdr, SizeOf(Hdr), H) then
  begin
    Result.Size := H.SizeOfImage;
    for I := 0 to High(H.Sections) do
    begin
      VS := H.Sections[I].VSize;
      if H.Sections[I].RawSize > VS then VS := H.Sections[I].RawSize;
      if ((H.Sections[I].Flags and $20000020) <> 0) and (Result.ExecCount < 8) then
      begin
        Result.ExecLo[Result.ExecCount] := Base + H.Sections[I].VA;
        Result.ExecHi[Result.ExecCount] := Base + H.Sections[I].VA + VS;
        Inc(Result.ExecCount);
      end;
    end;
  end;
  if (Result.Size = $1000) and (Info <> nil) and (Info.SizeOfImage > 0) then Result.Size := Info.SizeOfImage;
  Lock;
  try
    FModules.Add(Result);
    ModuleAdded(Result);
  finally
    Unlock;
  end;
end;

{ under the lock: one thread adds and frees modules while another asks; a caller that uses the
  module afterwards holds the lock while it does }
function TDbgProcessView.ModuleByAddr(Addr: Cardinal): TDbgModule;
var
  I: Integer;
begin
  Lock;
  try
    for I := 0 to FModules.Count - 1 do
    begin
      Result := TDbgModule(FModules[I]);
      if (Addr >= Result.Base) and (Addr - Result.Base < Result.Size) then Exit;
    end;
    Result := nil;
  finally
    Unlock;
  end;
end;

function TDbgProcessView.ModuleByBase(Base: Cardinal): TDbgModule;
var
  I: Integer;
begin
  Lock;
  try
    for I := 0 to FModules.Count - 1 do
    begin
      Result := TDbgModule(FModules[I]);
      if Result.Base = Base then Exit;
    end;
    Result := nil;
  finally
    Unlock;
  end;
end;

procedure TDbgProcessView.RemoveModule(Base: Cardinal);
var
  I: Integer;
  M: TDbgModule;
begin
  Lock;
  try
    for I := 0 to FModules.Count - 1 do
    begin
      M := TDbgModule(FModules[I]);
      if M.Base = Base then
      begin
        ModuleRemoving(M);
        FModules.Delete(I);
        M.Free;
        Break;
      end;
    end;
  finally
    Unlock;
  end;
end;

procedure TDbgProcessView.ClearModules;
var
  I: Integer;
begin
  Lock;
  try
    for I := 0 to FModules.Count - 1 do TObject(FModules[I]).Free;
    FModules.Clear;
  finally
    Unlock;
  end;
end;

function TDbgProcessView.ModuleCount: Integer;
begin
  Result := FModules.Count;
end;

class function TDbgProcessView.DebugInfoOf(const Path: string; Exe: Boolean): TTD32Info;
begin
  Result := nil;
  if not FileExists(Path) or SameText(ExtractFileExt(Path), '.drv') then Exit;
  // DLLs / packages built with -V carry their own TD32 information (or D7 Studio keeps it)
  Result := TTD32Info.Create;
  if Exe then
  begin
    Result.LoadAny(Path);
    if not (Result.HasTD32 or Result.IsMap) then FreeAndNil(Result);
  end
  else if not Result.LoadWithSide(Path) then
    FreeAndNil(Result);
end;

{ exports }

procedure TDbgProcessView.LoadExports(M: TDbgModule);
var
  Hdr: array[0..$3FF] of Byte;
  Dir: array[0..39] of Byte;
  H: TPEHeaderInfo;
  I, N: Integer;
  ExpRVA, ExpSize, NFuncs, NNames, AFuncs, ANames, AOrds, F: Cardinal;
begin
  if M.ExpLoaded then Exit;
  M.ExpLoaded := True;
  if not ReadMemRaw(M.Base, Hdr, SizeOf(Hdr)) or not ParsePEHeader(Hdr, SizeOf(Hdr), H) then Exit;
  ExpRVA := H.ExportRVA;
  ExpSize := H.ExportSize;
  if (ExpRVA = 0) or not ReadMemRaw(M.Base + ExpRVA, Dir, SizeOf(Dir)) then Exit;
  NFuncs := PCardinal(@Dir[20])^;
  NNames := PCardinal(@Dir[24])^;
  AFuncs := PCardinal(@Dir[28])^;
  ANames := PCardinal(@Dir[32])^;
  AOrds := PCardinal(@Dir[36])^;
  if (NFuncs = 0) or (NFuncs > 200000) or (NNames > NFuncs) then Exit;
  SetLength(M.ExpFuncs, NFuncs);
  if not ReadMemRaw(M.Base + AFuncs, M.ExpFuncs[0], NFuncs * 4) then
  begin
    M.ExpFuncs := nil;
    Exit;
  end;
  if NNames > 0 then
  begin
    SetLength(M.ExpByName, NNames);
    SetLength(M.ExpOrd, NNames);
    if not ReadMemRaw(M.Base + ANames, M.ExpByName[0], NNames * 4) or
      not ReadMemRaw(M.Base + AOrds, M.ExpOrd[0], NNames * 2) then
    begin
      M.ExpByName := nil;
      M.ExpOrd := nil;
      Exit;
    end;
  end;
  // address sorted table of the named, non-forwarded code exports
  SetLength(M.ExpAddr, NNames);
  SetLength(M.ExpAddrName, NNames);
  N := 0;
  for I := 0 to Integer(NNames) - 1 do
    if M.ExpOrd[I] < NFuncs then
    begin
      F := M.ExpFuncs[M.ExpOrd[I]];
      if (F = 0) or ((F >= ExpRVA) and (F < ExpRVA + ExpSize)) then Continue;
      M.ExpAddr[N] := F;
      M.ExpAddrName[N] := M.ExpByName[I];
      Inc(N);
    end;
  SetLength(M.ExpAddr, N);
  SetLength(M.ExpAddrName, N);
  if N > 1 then SortPairs(M.ExpAddr, M.ExpAddrName, 0, N - 1);
  SetLength(M.ExpAddrNames, N);
end;

function TDbgProcessView.FindExport(M: TDbgModule; const Name: string): Cardinal;
var
  L, H, Mid, C: Integer;
  S: string;
begin
  Result := 0;
  Lock;
  try
    LoadExports(M);
  finally
    Unlock;
  end;
  L := 0;
  H := High(M.ExpByName);
  while L <= H do
  begin
    Mid := (L + H) shr 1;
    S := ReadCStrRaw(M.Base + M.ExpByName[Mid], 512);
    C := CompareStr(S, Name);
    if C = 0 then
    begin
      if M.ExpOrd[Mid] <= High(M.ExpFuncs) then Result := M.Base + M.ExpFuncs[M.ExpOrd[Mid]];
      Exit;
    end;
    if C < 0 then L := Mid + 1 else H := Mid - 1;
  end;
end;

{ 'TClass@Method' of every Delphi export of M ('@Unit@TClass@Method$signature') }
procedure TDbgProcessView.ExportKeys(M: TDbgModule);
var
  I, P: Integer;
  S, Key: string;
begin
  if M.ExpKeys <> nil then Exit;
  M.ExpKeys := TStringList.Create;
  LoadExports(M);
  for I := 0 to High(M.ExpByName) do
  begin
    S := ReadCStrRaw(M.Base + M.ExpByName[I], 256);
    if (S = '') or (S[1] <> '@') then Continue;
    P := Pos('$', S);
    if P > 0 then S := Copy(S, 1, P - 1);
    P := LastDelimiter('@', S);
    if P <= 1 then Continue;
    Key := Copy(S, P + 1, MaxInt);
    S := Copy(S, 1, P - 1);
    Key := Copy(S, LastDelimiter('@', S) + 1, MaxInt) + '@' + Key;
    if M.ExpOrd[I] <= High(M.ExpFuncs) then M.ExpKeys.AddObject(Key, TObject(I));
  end;
  M.ExpKeys.Sorted := True;
end;

{ the name of export I of the address sorted table (ExpAddr), read from the process once: the stack
  walk of every stop names its frames in the packages and system DLLs through the same ones }
function TDbgProcessView.ExportName(M: TDbgModule; I: Integer): string;
begin
  Lock;
  try
    Result := M.ExpAddrNames[I];
    if Result = '' then
    begin
      Result := ReadCStrRaw(M.Base + M.ExpAddrName[I], 256) + #0;
      M.ExpAddrNames[I] := Result;
    end;
  finally
    Unlock;
  end;
  SetLength(Result, Length(Result) - 1);
end;

function TDbgProcessView.NearestExport(M: TDbgModule; Addr: Cardinal; out Raw: string; out Ofs: Cardinal): Boolean;
var
  L, H, Mid, Best: Integer;
  RVA: Cardinal;
  S: string;
begin
  Result := False;
  Raw := '';
  Ofs := 0;
  if (M = nil) or (Addr < M.Base) then Exit;
  Lock;
  try
    LoadExports(M);
  finally
    Unlock;
  end;
  RVA := Addr - M.Base;
  Best := -1;
  L := 0;
  H := High(M.ExpAddr);
  while L <= H do
  begin
    Mid := (L + H) shr 1;
    if M.ExpAddr[Mid] <= RVA then
    begin
      Best := Mid;
      L := Mid + 1;
    end
    else
      H := Mid - 1;
  end;
  if Best < 0 then Exit;
  S := '';
  L := 0;
  while (Best >= 0) and (L < 12) do
  begin
    S := ExportName(M, Best);
    // Delphi packages also export data that lives between the routines (RTTI '@$xp$..',
    // class tables 'Unit@TClass@', variables): only names with a parameter signature are code
    if (S = '') or (S[1] <> '@') or (Pos('$q', S) > 0) then Break;
    S := '';
    Dec(Best);
    Inc(L);
  end;
  if (S = '') or (Best < 0) then Exit;
  Ofs := RVA - M.ExpAddr[Best];
  if Ofs > $4000 then Exit;       // too far from any export to mean anything
  Raw := S;
  Result := True;
end;

function TDbgProcessView.ExportAt(M: TDbgModule; Addr: Cardinal; out Name: string; out Ofs: Cardinal): Boolean;
begin
  Result := NearestExport(M, Addr, Name, Ofs);
  if Result and (Name[1] = '@') then Name := CleanProcName(Name);    // Delphi package export: Unit.Routine
end;

{ an export's name as the stacks show it: 'Unit.Routine' (Delphi), 'module.Name' (a DLL's) }
function ExportDisplayName(M: TDbgModule; const Raw: string): string;
begin
  if Raw[1] = '@' then
    Result := CleanProcName(Raw)                          // Delphi package export: Unit.Routine
  else
    Result := ChangeFileExt(M.Name, '') + '.' + Raw;      // plain DLL export
end;

function TDbgProcessView.ExportNameAt(M: TDbgModule; Addr: Cardinal): string;
var
  Ofs: Cardinal;
begin
  Result := '';
  if not NearestExport(M, Addr, Result, Ofs) then Exit;
  Result := ExportDisplayName(M, Result);
  if Ofs > 0 then Result := Format('%s+$%x', [Result, Ofs]);
end;

{ symbols }

function TDbgProcessView.IsCodeAddr(Addr: Cardinal): Boolean;
var
  M: TDbgModule;
  I: Integer;
begin
  Result := False;
  M := ModuleByAddr(Addr);
  if M = nil then Exit;
  if M.ExecCount = 0 then
  begin
    Result := True;
    Exit;
  end;
  for I := 0 to M.ExecCount - 1 do
    if (Addr >= M.ExecLo[I]) and (Addr < M.ExecHi[I]) then
    begin
      Result := True;
      Exit;
    end;
end;

function TDbgProcessView.IsReturnAddr(Addr: Cardinal; out CallTarget: Cardinal): Boolean;
var
  B: TCallBytes;
  Tgt, Slot: Cardinal;
begin
  Result := False;
  CallTarget := 0;
  if (Addr < $10008) or not IsCodeAddr(Addr) then Exit;
  if not ReadCode(Addr - 8, B, 8) then Exit;
  // call rel32 into code
  if RelCallBefore(B, Addr, Tgt) and IsCodeAddr(Tgt) then
  begin
    CallTarget := Tgt;
    Result := True;
    Exit;
  end;
  // call r/m32; through an import slot the target can be read
  Result := IndirectCallBefore(B, Slot);
  if Result and (Slot <> 0) then
    if ReadMemRaw(Slot, Tgt, 4) and IsCodeAddr(Tgt) then CallTarget := Tgt;
end;

function TDbgProcessView.ThunkTarget(Addr: Cardinal): Cardinal;
var
  B: array[0..5] of Byte;
  P: Cardinal;
begin
  Result := 0;
  if not ReadCode(Addr, B, 6) then Exit;
  if (B[0] = $FF) and (B[1] = $25) then
  begin
    P := PCardinal(@B[2])^;
    if not ReadMemRaw(P, Result, 4) then Result := 0;
  end
  else if B[0] = $E9 then
    Result := Addr + 5 + Cardinal(PInteger(@B[1])^)
  else if B[0] = $EB then
    Result := Addr + 2 + Cardinal(Integer(ShortInt(B[1])));
end;

function TDbgProcessView.FindProcStart(Addr: Cardinal; out ProcStart: Cardinal; out Framed: Boolean): Boolean;
var
  M: TDbgModule;
  PI: Integer;
  B: array[0..2] of Byte;
begin
  Result := False;
  ProcStart := 0;
  Framed := False;
  M := ModuleByAddr(Addr);
  if (M = nil) or (M.Info = nil) then Exit;
  PI := M.Info.ProcByAddr(Addr - M.Base);
  if PI < 0 then Exit;
  ProcStart := M.Base + M.Info.Procs[PI]^.Start;
  Result := True;
  if ReadCode(ProcStart, B, 3) then
    Framed := (B[0] = $55) and (B[1] = $8B) and (B[2] = $EC);
end;

function TDbgProcessView.FindLineAbs(Addr: Cardinal; out M: TDbgModule; out L: TTDLine): Boolean;
begin
  Result := False;
  FillChar(L, SizeOf(L), 0);
  Lock;
  try
    M := ModuleByAddr(Addr);
    if (M = nil) or (M.Info = nil) then Exit;
    Result := M.Info.AddrToLine(Addr - M.Base, L);
  finally
    Unlock;
  end;
end;

function TDbgProcessView.HasLineAbs(Addr: Cardinal): Boolean;
var
  M: TDbgModule;
  L: TTDLine;
begin
  Result := FindLineAbs(Addr, M, L);
end;

function TDbgProcessView.ResolveSource(M: TDbgModule; Src: Integer): string;
var
  Name, Dir, ExeDir, S: string;
  I: Integer;

  function TryFile(const F: string): Boolean;
  begin
    Result := FileExists(F);
    if Result then S := LongPath(ExpandFileName(F));
  end;

begin
  Result := '';
  if (M = nil) or (M.Info = nil) or (Src < 0) or (Src >= M.Info.SrcCount) then Exit;
  Lock;
  try
    if M.SrcPaths = nil then M.SrcPaths := TStringList.Create;
    while M.SrcPaths.Count < M.Info.SrcCount do M.SrcPaths.Add('');
    Result := M.SrcPaths[Src];
  finally
    Unlock;
  end;
  if (Result <> '') and (Result[1] = '*') then
  begin
    Delete(Result, 1, 1);
    Exit;
  end;
  if Result <> '' then Exit;
  { the compiler wrote the name in the system code page; D7 Studio's names are UTF-8 (UTF-8 mode) }
  Name := SystemToIde(M.Info.SrcName[Src]);
  S := '';
  ExeDir := ExtractFilePath(M.Path);
  if IsAbsPath(Name) then
    TryFile(Name);
  if S = '' then
  begin
    if not IsAbsPath(Name) then
    begin
      if not TryFile(ExeDir + Name) then
        for I := 0 to FSrcDirs.Count - 1 do
        begin
          Dir := IncludeTrailingPathDelimiter(FSrcDirs[I]);
          if TryFile(Dir + Name) then Break;
        end;
    end;
    if S = '' then
    begin
      // by bare file name
      if not TryFile(ExeDir + ExtractFileName(Name)) then
        for I := 0 to FSrcDirs.Count - 1 do
        begin
          Dir := IncludeTrailingPathDelimiter(FSrcDirs[I]);
          if TryFile(Dir + ExtractFileName(Name)) then Break;
        end;
    end;
  end;
  if S = '' then S := SourceByName(Name);
  Lock;
  try
    // '*' marks a failed lookup (the debugger retries them after the next AddBreakpoint)
    if S = '' then
      M.SrcPaths[Src] := '*' + Name
    else
      M.SrcPaths[Src] := S;
  finally
    Unlock;
  end;
  if S = '' then Result := Name else Result := S;
end;

function TDbgProcessView.PlaceOf(Addr: Cardinal; out P: TDbgPlace): Boolean;
var
  M: TDbgModule;
  PI: Integer;
  L: TTDLine;
  Raw: string;
  Ofs: Cardinal;
begin
  P.Routine := '';
  P.Start := 0;
  P.ModuleName := '';
  P.FileName := '';
  P.Line := 0;
  P.Exported := False;
  Result := False;
  M := ModuleByAddr(Addr);
  if M = nil then Exit;
  P.ModuleName := M.Name;
  Result := True;
  if M.Info = nil then
  begin
    // no debug information: the nearest exported symbol
    if NearestExport(M, Addr, Raw, Ofs) then
    begin
      P.Routine := ExportDisplayName(M, Raw);
      P.Start := Addr - Ofs;
      P.Exported := True;
    end;
    Exit;
  end;
  PI := M.Info.ProcByAddr(Addr - M.Base);
  if PI >= 0 then
  begin
    P.Routine := M.Info.ProcName(PI);
    P.Start := M.Base + M.Info.Procs[PI]^.Start;
  end;
  if M.Info.AddrToLine(Addr - M.Base, L) then
  begin
    P.Line := L.Line;
    P.FileName := ResolveSource(M, L.Src);
  end;
end;

function TDbgProcessView.LocationOf(Addr: Cardinal; out Frame: TDbgFrame): Boolean;
var
  P: TDbgPlace;
begin
  Result := PlaceOf(Addr, P);
  Frame.Address := Addr;
  Frame.FrameBase := 0;
  Frame.ProcName := P.Routine;
  if P.Exported and (Addr > P.Start) then Frame.ProcName := Format('%s+$%x', [P.Routine, Addr - P.Start]);
  Frame.ModuleName := P.ModuleName;
  Frame.FileName := P.FileName;
  Frame.Line := P.Line;
end;

{ stack walking }

function TDbgProcessView.WalkFrames(TLB, EIP, EBP, ESP: Cardinal; Max: Integer): TFrameExArray;
var
  N: Integer;
  StackTop, RetLoc, Ret, CallerEBP, ProcStart, Tgt, Best, A, V, LookAddr: Cardinal;
  HaveProc, Framed, Found, EbpOK, EbpExact, BestExact: Boolean;
  Info: TInstrInfo;
  Code: array[0..15] of Byte;
  Chunk: array[0..1023] of Cardinal;
  ChunkBase: Cardinal;
  ChunkValid: Boolean;
  ScanEnd: Cardinal;
  ExtraAfterBest: Integer;
  Res: TFrameExArray;

  function StackWord(Addr: Cardinal; out W: Cardinal): Boolean;
  begin
    if not ChunkValid or (Addr < ChunkBase) or (Addr + 4 > ChunkBase + SizeOf(Chunk)) then
    begin
      ChunkBase := Addr;
      ChunkValid := ReadMemRaw(ChunkBase, Chunk, SizeOf(Chunk));
      if not ChunkValid then
      begin
        Result := ReadMemRaw(Addr, W, 4);
        Exit;
      end;
    end;
    W := Chunk[(Addr - ChunkBase) shr 2];
    Result := True;
  end;

  function TargetMatches(Target: Cardinal): Boolean;
  begin
    Result := (Target = ProcStart) or (ThunkTarget(Target) = ProcStart);
  end;

  { no symbols for the code at Addr: a call is taken to be the one that entered it when its
    target (followed through jump thunks) lies shortly before Addr }
  function CalleeNear(Target, Addr: Cardinal): Boolean;
  var
    Hop: Integer;
    Next: Cardinal;
  begin
    for Hop := 1 to 3 do
    begin
      Next := ThunkTarget(Target);
      if (Next = 0) or not IsCodeAddr(Next) then Break;
      Target := Next;
    end;
    Result := (Target <= Addr) and (Addr - Target < $4000);
  end;

begin
  Res := nil;
  N := 0;
  StackTop := 0;
  if TLB <> 0 then ReadMemRaw(TLB + 4, StackTop, 4);
  if (StackTop <= ESP) or (StackTop - ESP > $4000000) then StackTop := ESP + $100000;
  ChunkValid := False;
  ChunkBase := 0;
  while N < Max do
  begin
    SetLength(Res, N + 1);
    Res[N].Addr := EIP;
    Res[N].EBP := EBP;
    Res[N].ESP := ESP;
    Res[N].RetLoc := 0;
    if (ESP >= StackTop) or (EIP < $10000) then Break;
    if N = 0 then LookAddr := EIP else LookAddr := EIP - 1;
    HaveProc := FindProcStart(LookAddr, ProcStart, Framed);
    Found := False;
    RetLoc := 0;
    CallerEBP := EBP;
    if N = 0 then
    begin
      // exact instruction pointer: prologue / return instruction special cases
      if HaveProc and Framed then
      begin
        if EIP = ProcStart then
        begin
          RetLoc := ESP;
          CallerEBP := EBP;
          Found := True;
        end
        else if EIP = ProcStart + 1 then
        begin
          RetLoc := ESP + 4;
          if not ReadMemRaw(ESP, CallerEBP, 4) then CallerEBP := EBP;
          Found := True;
        end;
      end;
      if not Found and ReadCode(EIP, Code, SizeOf(Code)) and DecodeInstr(@Code, SizeOf(Code), EIP, Info) and
        (Info.Kind = ikRet) then
      begin
        RetLoc := ESP;
        CallerEBP := EBP;
        Found := True;
      end;
      if Found and not (ReadMemRaw(RetLoc, Ret, 4) and IsReturnAddr(Ret, Tgt)) then Found := False;
    end;
    // candidate through the EBP chain
    EbpOK := False;
    EbpExact := False;
    if not Found and (EBP >= ESP) and (EBP + 8 <= StackTop) and ((EBP and 3) = 0) and
      ReadMemRaw(EBP + 4, Ret, 4) and IsReturnAddr(Ret, Tgt) then
    begin
      EbpOK := True;
      EbpExact := not HaveProc or (Tgt = 0) or TargetMatches(Tgt);
    end;
    if not Found and EbpOK and EbpExact and HaveProc and Framed then
    begin
      RetLoc := EBP + 4;
      if not ReadMemRaw(EBP, CallerEBP, 4) then CallerEBP := 0;
      Found := True;
    end;
    if not Found then
    begin
      // scan the stack for a plausible return address
      Best := 0;
      BestExact := False;
      ExtraAfterBest := 0;
      A := (ESP + 3) and not Cardinal(3);
      ScanEnd := A + $8000;
      if ScanEnd > StackTop then ScanEnd := StackTop;
      if EbpOK and (EBP + 8 < ScanEnd) and (Framed or not HaveProc) then ScanEnd := EBP + 8;
      while A + 4 <= ScanEnd do
      begin
        if not StackWord(A, V) then Break;
        if (V >= $10000) and IsCodeAddr(V) and IsReturnAddr(V, Tgt) then
        begin
          if not HaveProc then
          begin
            // module without symbols (system DLL, runtime package)
            if (Tgt <> 0) and CalleeNear(Tgt, LookAddr) then
            begin
              Best := A;
              BestExact := True;
              Break;
            end;
            if (Tgt = 0) and (Best = 0) and not EbpOK then Best := A;
          end
          else if (Tgt <> 0) and TargetMatches(Tgt) then
          begin
            Best := A;
            BestExact := True;
            Break;
          end;
          if HaveProc and (Tgt = 0) and (Best = 0) then Best := A;     // indirect call: possible
        end;
        if Best <> 0 then
        begin
          Inc(ExtraAfterBest);
          if ExtraAfterBest > 96 then Break;
        end;
        Inc(A, 4);
      end;
      if (Best <> 0) and EbpOK and not BestExact and (Best >= EBP) then Best := 0;
      if (Best <> 0) and EbpOK and (Best = EBP + 4) then Best := 0;    // that is the frame pointer's own slot
      if Best <> 0 then
      begin
        RetLoc := Best;
        Found := True;
        CallerEBP := EBP;
        if HaveProc and Framed and (RetLoc >= ESP + 4) and ((N > 0) or (EIP >= ProcStart + 3)) then
        begin
          // a framed routine saved the caller's EBP right below its return address, and its
          // own frame pointer is the address of that slot
          if ReadMemRaw(RetLoc - 4, V, 4) and (V > RetLoc) and (V < StackTop) and ((V and 3) = 0) then
          begin
            CallerEBP := V;
            Res[N].EBP := RetLoc - 4;
          end;
        end;
      end
      else if EbpOK then
      begin
        // nothing better: trust the frame pointer
        RetLoc := EBP + 4;
        if not ReadMemRaw(EBP, CallerEBP, 4) then CallerEBP := 0;
        Found := True;
      end;
    end;
    if not Found or not ReadMemRaw(RetLoc, Ret, 4) then Break;
    Res[N].RetLoc := RetLoc;
    // frames must move up the stack (which also keeps the walk from running in circles)
    if RetLoc + 4 <= ESP then Break;
    ESP := RetLoc + 4;
    EBP := CallerEBP;
    EIP := Ret;
    Inc(N);
  end;
  Result := Res;
end;

end.
