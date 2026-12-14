{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}
unit MaterialReg;

{ The design-time part of the Material controls: the palette page Android [Material],
  the controls first, then the components that show themselves at run time. }

interface

procedure Register;

implementation

uses Classes, MaterialCtrls;

procedure Register;
begin
  RegisterComponents('Android [Material]', [TSwitch, TSlider, TTextField, TCard, TChip, TChipGroup, TFloatingActionButton,
    TCircularProgress, TBottomNavigation, TTabBar, TAppBar, TSnackbar, TNavigationDrawer]);
end;

end.