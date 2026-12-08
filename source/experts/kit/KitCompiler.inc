{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}

{ The experts' compiler settings, kept once: every unit that needs one includes this file (KitText.inc too).
  RAD Studio: a WideChar tested against a set of characters is compiled right, also above #255 (W1050 says it is
  not); Delphi 7 knows no such warning. }

{$IFDEF UNICODE}{$WARN WIDECHAR_REDUCED OFF}{$ENDIF}