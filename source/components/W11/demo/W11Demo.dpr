{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}

program W11Demo;

{ The gallery of the Windows 11 components (the folder above). build.ps1 builds
  it; in the IDE, add .. to the project's search path (not needed where
  D7 Studio's or DXTools' setup installed the demo: the units are on the
  library path). Start reading in W11DemoMain.pas.

  The manifest gives the program Common Controls 6 and per-monitor DPI
  awareness: in Delphi 7 ModernManUtf8 of the modernized VCL links it, first in
  the uses clause, with UTF-8 as the code page; in RAD Studio, whose programs are
  Unicode, W11DemoManifest.res, the same without the code page. The .res comes
  ready beside the .dpr; W11DemoManifest.rc makes it again (brcc32), which RAD
  Studio's IDE does itself once the .rc is in its project. }

uses
{$IFNDEF UNICODE}
  ModernManUtf8,
{$ENDIF}
  Forms,
  W11DemoMain in 'W11DemoMain.pas' {W11DemoForm};

{$IFDEF UNICODE}
{$R 'W11DemoManifest.res' 'W11DemoManifest.rc'}
{$ENDIF}

begin
  { the main form's taskbar button: the modernized VCL's variable, RAD Studio's Application property (Win64) }
{$IFDEF UNICODE}
  Application.MainFormOnTaskbar := True;
{$ELSE}
  MainFormOnTaskbar := True;
{$ENDIF}
  Application.Initialize;
  Application.Title := DemoTitle + ' - ' + DemoPlatform;
  Application.CreateForm(TW11DemoForm, W11DemoForm);
  Application.Run;
end.