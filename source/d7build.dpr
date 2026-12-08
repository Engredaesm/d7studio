{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}

program d7build;

{ D7 Studio's command-line build: Delphi 7 projects and project groups built as D7 Studio builds them, their DUnit
  tests run, the results for a build server (SdCiBuild). It links D7 Studio's resources: the version, the manifest
  (UTF-8 as the program's code page, as D7 Studio's), the units a compile links into a program. }

{$APPTYPE CONSOLE}

uses
  SdCiBuild in 'd7build\SdCiBuild.pas',
  SdCiTests in 'd7build\SdCiTests.pas',
  SdCiReport in 'd7build\SdCiReport.pas';

{$R D7Studio.res}
{$R D7StudioRes.res}

begin
  ExitCode := RunCommandLine;
end.