{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}
unit IdException;

{ D7 Studio - Indy 9's exceptions for Android programs }

interface

uses
  SysUtils;

type
  EIdException = class(Exception);
  TClassIdException = class of EIdException;
  { an exception Indy's servers expect - the peer closing the connection among them }
  EIdSilentException = class(EIdException);
  EIdConnClosedGracefully = class(EIdSilentException);
  EIdClosedSocket = class(EIdException);
  EIdReadTimeout = class(EIdException);
  EIdAlreadyConnected = class(EIdException);
  EIdCouldNotBindSocket = class(EIdException);

implementation

end.