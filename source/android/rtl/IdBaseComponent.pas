{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}
unit IdBaseComponent;

{ D7 Studio - Indy 9's base component for Android programs (Delphi 7's Indy, on AndroidNet) }

interface

uses
  Classes;

type
  TIdBaseComponent = class(TComponent)
  public
    function GetVersion: string;
    property Version: string read GetVersion;
  end;

implementation

function TIdBaseComponent.GetVersion: string;
begin
  Result := '9.0.14';
end;

end.