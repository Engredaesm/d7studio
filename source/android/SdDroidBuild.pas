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
    Controls: Integer;             // the controls' look: 0 as designed (Material 3 at the designer's places), 1 the device's
    { the top app bar: its ground (0 the theme's, 1 the primary colour, 2 AppBarColor, 3 none), the title's colour (a
      TColor; clDefault: the ground's), the subtitle, the shadow in dp (-1 the theme's), the title's place (0 at the left,
      1 in the middle) }
    AppBar, AppBarColor, AppBarTitleColor, AppBarElevation: Integer;
    AppBarSubtitle: string;
    Sources: TDroidSourceFunc;     // the sources' texts a program holds (nil: the files)
    Progress: TDroidProgressFunc;  // the compile's position, and whether it goes on (nil: none)
    RefsFile: string;              // '' none, else what the program refers to of Java's (TDexFile.ExternalRefs) written there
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
  SdApk, SdAab, SdAar, SdDroidForms, SdFileNames;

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
  O.AppBarTitleColor := $20000000;
  O.AppBarElevation := -1;
end;

{ library C's .aar into O.OutApk: its class Package.<the library's name>, the exports' prototypes, the permissions its units
  and the project ask for }
procedure WriteLibrary(C: TDroidCompiler; const O: TDroidBuildOptions; const Dex: string; var R: TDroidBuildResult);
var
  L: TAarLibrary;
  Ex: TStringList;
  I: Integer;
  Ref, Aar: string;
begin
  Ex := TStringList.Create;
  try
    for I := 0 to C.LibExports.Count - 1 do
    begin
      Ref := C.LibExports.ValueFromIndex[I];
      Ex.Add(C.LibExports.Names[I] + '=' + Copy(Ref, Pos('(', Ref), MaxInt));
    end;
    L.Package := O.Package;
    L.ClassName := C.ProgramName;
    L.Dex := Dex;
    L.ExportsClass := StringReplace(Copy(C.ExportsClass, 2, Length(C.ExportsClass) - 2), '/', '.', [rfReplaceAll]);
    L.ExportList := Ex;
    L.MinSdk := O.MinSdk;
    if L.MinSdk < AarMinSdk then L.MinSdk := AarMinSdk;
    L.Permissions := ProgramPermissions(C, O.Permissions);
    Aar := AarBuild(L);
  finally
    Ex.Free;
  end;
  ForceDirectories(ExtractFileDir(ExpandFileName(O.OutApk)));
  WriteFileU(O.OutApk, Aar);
  R.ApkSize := Length(Aar);
  R.Ok := True;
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
  Paths, L: TStringList;
  I: Integer;
begin
  FillChar(Result, SizeOf(Result), 0);
  C := TDroidCompiler.Create;
  Paths := TStringList.Create;
  try
    C.AppPackage := O.Package;
    C.ThemeMode := O.Theme;
    C.ControlsLook := O.Controls;
    C.AppBarKind := O.AppBar;
    C.AppBarColor := O.AppBarColor;
    C.AppBarTitleColor := O.AppBarTitleColor;
    C.AppBarElevation := O.AppBarElevation;
    C.AppBarSubtitle := O.AppBarSubtitle;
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
    if O.RefsFile <> '' then
    begin
      L := TStringList.Create;
      try
        C.DexFile.ExternalRefs(L);
        L.SaveToFile(O.RefsFile);
      finally
        L.Free;
      end;
    end;
    { a library: the .aar Android Studio takes (SdAar), no package of its own to sign }
    if C.IsLibrary then
    begin
      try
        WriteLibrary(C, O, Dex, Result);
      except
        on E: Exception do Result.ErrorText := E.Message;
      end;
      Exit;
    end;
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
      L := TStringList.Create;
      try
        C.UnitDirectives('INTENTFILTER', L);
        M.IntentFilters := L.Text;
        C.UnitDirectives('QUERY', L);
        M.Queries := L.Text;
        C.UnitDirectives('SERVICE', L);
        M.Services := L.Text;
      finally
        L.Free;
      end;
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
