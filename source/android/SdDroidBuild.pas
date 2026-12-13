{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}

unit SdDroidBuild;

{ D7 Studio - an Android program built: its Pascal compiled into classes.dex (SdDroidComp), the manifest, the icon's
  resource table, the package signed (SdApk), and when asked the App Bundle for Google Play (SdAab). One routine for
  the IDE and the command line. }

interface

uses
  SysUtils, Classes, SdDroidComp;

type
  TDroidBuildOptions = record
    ProgramFile: string;           // the .dpr
    OutApk: string;
    RtlDir: string;                // the runtime's units (System, SysUtils ...)
    SearchPath: string;            // more folders of units, ';' between them
    Package: string;               // org.example.app
    AppLabel: string;
    VersionCode: Integer;
    VersionName: string;
    MinSdk, TargetSdk: Integer;
    Debuggable: Boolean;
    Permissions: string;           // one per line
    IconFile: string;              // '' none
    IconData: string;              // the icon's bytes (an .ico, .png ...) in place of IconFile
    DebugKey: string;              // the debug key's file (made when missing) when no keystore is given
    Keystore: string;              // a PKCS #12 release keystore
    KeystorePassword: WideString;
    Bundle: Boolean;               // an App Bundle too, beside OutApk (.aab), signed by the same key
    Theme: Integer;                // the program's theme: 0 the device's light or dark one, 1 light, 2 dark
    Sources: TDroidSourceFunc;     // the sources' texts a program holds (nil: the files)
    Progress: TDroidProgressFunc;  // the compile's position, and whether it goes on (nil: none)
  end;

  TDroidBuildResult = record
    Ok: Boolean;
    ErrorText, ErrorFile: string;
    ErrorLine, ErrorCol: Integer;
    DexSize, ApkSize, BundleSize: Integer;
  end;

procedure DroidDefaults(var O: TDroidBuildOptions);
function DroidBuild(const O: TDroidBuildOptions): TDroidBuildResult;
{ the App Bundle a build writes beside its APK }
function DroidBundleFile(const OutApk: string): string;
{ Android's adb.exe: on the PATH, else in the Android SDK's platform-tools of the user's local data ('' none) }
function AdbExe: string;
{ the commands that install Apk on the device adb reaches, replacing the package, and start its activity - the running
  one stopped first; WaitDebugger: the program waits for a debugger before it runs (am start -D). Titles: what each does,
  a line each (nil: not wanted) }
procedure AdbRunCommands(const Adb, Apk, Package: string; WaitDebugger: Boolean; Commands: TStrings;
  Titles: TStrings = nil);

implementation

uses
  SdApk, SdAab, SdDroidForms, SdFileNames;

function DroidBundleFile(const OutApk: string): string;
begin
  Result := ChangeFileExt(OutApk, '.aab');
end;

function AdbExe: string;
begin
  Result := FileSearch('adb.exe', GetEnvironmentVariable('PATH'));
  if Result = '' then
  begin
    Result := GetEnvironmentVariable('LOCALAPPDATA') + '\Android\Sdk\platform-tools\adb.exe';
    if not FileExists(Result) then Result := '';
  end;
end;

procedure AdbRunCommands(const Adb, Apk, Package: string; WaitDebugger: Boolean; Commands: TStrings;
  Titles: TStrings);
const
  Wait: array[Boolean] of string = ('', ' -D');
begin
  Commands.Clear;
  Commands.Add(Format('"%s" install -r "%s"', [Adb, Apk]));
  Commands.Add(Format('"%s" shell am start -S%s -n %s/.Main', [Adb, Wait[WaitDebugger], Package]));
  if Titles = nil then Exit;
  Titles.Clear;
  Titles.Add('Installing ' + ExtractFileName(Apk));
  Titles.Add('Starting ' + Package);
end;

{ the project's permissions, then those the program's units ask for that it does not name, one a line }
function ProgramPermissions(C: TDroidCompiler; const Own: string): string;
var
  Perms, Units: TStringList;
  I: Integer;
begin
  Perms := TStringList.Create;
  Units := TStringList.Create;
  try
    Perms.Text := Own;
    for I := Perms.Count - 1 downto 0 do
    begin
      Perms[I] := Trim(Perms[I]);
      if Perms[I] = '' then Perms.Delete(I);
    end;
    C.UnitPermissions(Units);
    for I := 0 to Units.Count - 1 do
      if Perms.IndexOf(Units[I]) < 0 then Perms.Add(Units[I]);
    Result := Perms.Text;
  finally
    Units.Free;
    Perms.Free;
  end;
end;

procedure DroidDefaults(var O: TDroidBuildOptions);
begin
  O.Package := 'org.d7studio.app';
  O.VersionCode := 1;
  O.VersionName := '1.0';
  O.MinSdk := 24;
  O.TargetSdk := 35;
  O.Debuggable := True;
end;

function DroidBuild(const O: TDroidBuildOptions): TDroidBuildResult;
var
  C: TDroidCompiler;
  Dex: string;
  M: TApkManifest;
  Root: TAxmlNode;
  Files, Entries: TApkEntries;
  Signer: TApkSigner;
  Apk, Aab, Icon: string;
  Paths: TStringList;
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  C := TDroidCompiler.Create;
  Paths := TStringList.Create;
  try
    C.AppPackage := O.Package;
    C.ThemeMode := O.Theme;
    C.SourceFunc := O.Sources;
    C.ProgressFunc := O.Progress;
    C.SearchPath.Add(ExtractFileDir(ExpandFileName(O.ProgramFile)));
    Paths.Text := StringReplace(O.SearchPath, ';', #13#10, [rfReplaceAll]);
    for I := 0 to Paths.Count - 1 do
      if Trim(Paths[I]) <> '' then C.SearchPath.Add(Trim(Paths[I]));
    C.SearchPath.Add(O.RtlDir);
    if not C.CompileProgram(O.ProgramFile, Dex) then
    begin
      Result.ErrorText := C.ErrorText;
      Result.ErrorFile := C.ErrorFile;
      Result.ErrorLine := C.ErrorLine;
      Result.ErrorCol := C.ErrorCol;
      Exit;
    end;
    Result.DexSize := Length(Dex);
    try
      M.Package := O.Package;
      M.VersionCode := O.VersionCode;
      M.VersionName := O.VersionName;
      M.AppLabel := O.AppLabel;
      if M.AppLabel = '' then M.AppLabel := ChangeFileExt(ExtractFileName(O.ProgramFile), '');
      M.MinSdk := O.MinSdk;
      M.TargetSdk := O.TargetSdk;
      M.Debuggable := O.Debuggable;
      M.Activity := O.Package + '.Main';
      M.Permissions := ProgramPermissions(C, O.Permissions);
      M.Icon := (O.IconFile <> '') or (O.IconData <> '');
      { the program's files, the same in the APK and the bundle }
      AddApkEntry(Files, 'classes.dex', Dex);
      for I := 0 to C.Assets.Count - 1 do
        AddApkEntry(Files, 'assets/' + C.Assets[I], TDroidAsset(C.Assets.Objects[I]).Data);
      if M.Icon then
      begin
        if O.IconData <> '' then Icon := O.IconData else Icon := ReadFileU(O.IconFile);
        AddApkEntry(Files, ApkIconPath, ApkIconPng(Icon, 192));
      end;
      Aab := '';
      Root := ApkManifest(M);
      try
        AddApkEntry(Entries, 'AndroidManifest.xml', AxmlDocument(Root));
        for I := 0 to High(Files) do AddApkEntry(Entries, Files[I].Name, Files[I].Data);
        if M.Icon then AddApkEntry(Entries, 'resources.arsc', ApkResourceTable(O.Package));
        if O.Keystore <> '' then Signer := ApkKeystoreSigner(O.Keystore, O.KeystorePassword)
        else Signer := ApkDebugSigner(O.DebugKey);
        try
          Apk := ApkBuild(Entries, Signer);
          if O.Bundle then Aab := AabBuild(Root, O.Package, Files, M.Icon, Signer);
        finally
          Signer.Free;
        end;
      finally
        Root.Free;
      end;
      ForceDirectories(ExtractFileDir(ExpandFileName(O.OutApk)));
      WriteFileU(O.OutApk, Apk);
      Result.ApkSize := Length(Apk);
      if O.Bundle then
      begin
        WriteFileU(DroidBundleFile(O.OutApk), Aab);
        Result.BundleSize := Length(Aab);
      end;
      Result.Ok := True;
    except
      on E: Exception do Result.ErrorText := E.Message;
    end;
  finally
    Paths.Free;
    C.Free;
  end;
end;

end.
