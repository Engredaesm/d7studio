{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}

unit AiUI;

{ The look of the AI harness's windows, after D7 Studio's views: flat frames and tool bars, the
  IDE's fonts, IntelliJ's images, the view's status line - ..\kit\KitUI.inc, shared with the other experts (the
  transcript is AiBlocks'). The chat window in Claude Code's colours (ClaudeScheme, the kit's KitSetScheme). }

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ComCtrls, ImgList, CommCtrl,
  RichEdit, Menus, ActnList;

{$DEFINE KIT_INTERFACE}
{$I ..\kit\KitUI.inc}
{$UNDEF KIT_INTERFACE}

{ the harness's own: the diff lists of its dialogs, an owner-drawn list box of lines whose kinds
  (KitDiffSame, KitDiffRemoved, KitDiffAdded) are the items' objects - AiChats.DiffTexts makes
  them. ShowDiffLines puts them in, with the range of the widest; DrawDiffItem is OnDrawItem's }
procedure ShowDiffLines(List: TListBox; Lines: TStrings);
procedure DrawDiffItem(List: TListBox; Index: Integer; const Rect: TRect; State: TOwnerDrawState);
{ a diff list made ready: its rows as high as its font's lines }
procedure PrepareDiffList(List: TListBox);
{ Before and After (IDE strings) compared into the list (AiChats.DiffTexts: Context lines around the
  changes, -1 all), and the lines removed and added }
procedure ShowDiff(List: TListBox; const Before, After: string; Context: Integer; out Removed, Added: Integer);

const
  { the values of the setting Colours (AiHost.ColoursName): the light scheme's, the dark one's }
  ColoursValues: array[Boolean] of string = ('Light', 'Dark');
  { the sizes the conversation's font is offered in (Settings), after (Default) }
  ConversationFontSizes: array[0..10] of Integer = (8, 9, 10, 11, 12, 13, 14, 16, 18, 20, 24);

{ Claude Code's colours in a terminal, its dark theme on Windows Terminal's ground (Dark) or its light theme: its
  orange for the accent and the selection, its colours of a success, an error, a question and a diff's lines; the
  conversation in the font FontName and FontSize ('' / 0: the code editor's name / size) }
function ClaudeScheme(Dark: Boolean; const FontName: string; FontSize: Integer): TKitScheme;
{ the setting Colours: the dark scheme unless it says Light }
function ColoursDark(const Value: string): Boolean;

implementation

uses
  IniFiles, ExtCtrls, TypInfo, Themes, ToolsAPI, AiText, AiChats;

const
  DiffMarkWidth = 18;          // the column of the marks, before the text
  DiffTabSize = 4;

procedure ShowDiffLines(List: TListBox; Lines: TStrings);
var
  I, W, Widest: Integer;
  S: string;
begin
  List.Items.BeginUpdate;
  try
    List.Items.Clear;
    for I := 0 to Lines.Count - 1 do
    begin
      S := Lines[I];
      if Pos(#9, S) > 0 then S := StringReplace(S, #9, StringOfChar(' ', DiffTabSize), [rfReplaceAll]);
      List.Items.AddObject(S, Lines.Objects[I]);
    end;
  finally
    List.Items.EndUpdate;
  end;
  { the horizontal range: the widest line }
  List.Canvas.Font := List.Font;
  Widest := 0;
  for I := 0 to List.Items.Count - 1 do
  begin
    W := KitTextWidthW(List.Canvas, Utf8ToWide(IdeToUtf8(List.Items[I])));
    if W > Widest then Widest := W;
  end;
  KitListRange(List, DiffMarkWidth + Widest + 8);
end;

procedure PrepareDiffList(List: TListBox);
begin
  List.Canvas.Font := List.Font;
  List.ItemHeight := List.Canvas.TextHeight('Ag') + 3;
end;

procedure ShowDiff(List: TListBox; const Before, After: string; Context: Integer; out Removed, Added: Integer);
var
  L: TStringList;
begin
  L := TStringList.Create;
  try
    DiffTexts(Before, After, Context, L, Removed, Added);
    ShowDiffLines(List, L);
  finally
    L.Free;
  end;
end;

procedure DrawDiffItem(List: TListBox; Index: Integer; const Rect: TRect; State: TOwnerDrawState);
begin
  { the lines are not chosen: no selection colour }
  KitDrawDiffLine(List.Canvas, Rect, Integer(List.Items.Objects[Index]), Utf8ToWide(IdeToUtf8(List.Items[Index])),
    DiffMarkWidth);
  { the list box draws a focus rectangle after this (XOR): drawn here first, it cancels out }
  if odFocused in State then DrawFocusRect(List.Canvas.Handle, Rect);
end;

function ClaudeScheme(Dark: Boolean; const FontName: string; FontSize: Integer): TKitScheme;
const
  ClaudeOrange = $5777D7;     // RGB 215, 119, 87
begin
  Result.CodeFontName := FontName;
  Result.CodeFontSize := FontSize;
  Result.Dark := Dark;
  Result.Highlight := ClaudeOrange;
  Result.HighlightText := $FFFFFF;
  Result.Accent := ClaudeOrange;
  if Dark then
  begin
    Result.Window := $0C0C0C;       // Windows Terminal's ground and text (Campbell)
    Result.WindowText := $CCCCCC;
    Result.Face := $1F1F1F;
    Result.FaceText := $CCCCCC;
    Result.GrayText := $999999;
    Result.Shadow := $505050;
    Result.Light := $3A3A3A;
    Result.Error := $806BFF;        // RGB 255, 107, 128
    Result.Ok := $65BA4E;           // RGB 78, 186, 101
    Result.Ask := $F9B9B1;          // RGB 177, 185, 249
    Result.Removed := $36297A;      // RGB 122, 41, 54
    Result.Added := $2B5C22;        // RGB 34, 92, 43
    Result.Card := $373737;         // the user's message: its ground and text (RGB 55, 55, 55; white)
    Result.CardText := $FFFFFF;
    Result.InlineCode := $F9B9B1;   // inline code in the suggestions' blue-violet (RGB 177, 185, 249)
  end
  else
  begin
    Result.Window := $FFFFFF;
    Result.WindowText := $000000;
    Result.Face := $F3F3F3;
    Result.FaceText := $000000;
    Result.GrayText := $666666;
    Result.Shadow := $AFAFAF;
    Result.Light := $E5E5E5;
    Result.Error := $3F2BAB;        // RGB 171, 43, 63
    Result.Ok := $397A2C;           // RGB 44, 122, 57
    Result.Ask := $F76957;          // RGB 87, 105, 247
    { D7 Studio's diff colours in its Light theme: the error line's dark red and the saved lines' lime over white, tinted
      as its diff view tints them (10 % and 13 %) }
    Result.Removed := $E5E5F3;      // RGB 243, 229, 229
    Result.Added := $DDFFDD;        // RGB 221, 255, 221
    Result.Card := $F0F0F0;         // RGB 240, 240, 240
    Result.CardText := $000000;
    Result.InlineCode := $963C28;   // a dark blue, RGB 40, 60, 150 (Claude Code's 87, 105, 247 too bright on white)
  end;
end;

function ColoursDark(const Value: string): Boolean;
begin
  Result := not SameText(Value, ColoursValues[False]);
end;

{$I ..\kit\KitUI.inc}

end.
