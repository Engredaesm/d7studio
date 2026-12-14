{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}

unit SdDroidForms;

{ D7 Studio - a form's text (.dfm) as the Pascal of its _DfmLoad method, which the Android compiler adds to the form's
  unit: the root's properties set, then each component made, named, given its parent and its properties, in the
  text's order; a property that names another component of the form is set after all are made, as Delphi's reader
  fixes such references up. One line of Pascal, so that the unit's lines keep their numbers. Properties the Android classes do not
  have are left to the compiler, which skips an assignment it cannot make in this method. A picture (Picture.Data)
  becomes an asset of the APK, which the method loads. }

interface

uses
  SysUtils, Classes, SdDfmText;

type
  { a file of the APK's assets: its name is the list's string }
  TDroidAsset = class
  public
    Data: string;
  end;

{ the method's text, FormClass the root's class; '' and Err when the text is no form text. The form's pictures are
  added to Assets (a TDroidAsset each, owned by the caller) }
function DfmLoaderText(const Dfm: string; Assets: TStrings; out FormClass, Err: string): string;

{ Into (sorted): the components of the Android runtime in RtlDir - the classes its units declare that descend from
  TComponent -, which a form of an Android program can hold }
procedure AndroidComponentClasses(const RtlDir: string; Into: TStrings);
{ Into: the Android runtime's bases of components of one's own - their units on a project's search path, their design
  package installed -, whose descendants the palette offers an Android program too }
procedure AndroidComponentBases(Into: TStrings);

implementation

uses
  Windows, ShellScaling, Utf8Mode, SdResImage;

const
  { properties of the designer or of Windows, never the program's on Android: the first three the form's only (a
    control's Left, Top and Position - a progress bar's, a track bar's - are its own) }
  Skipped: array[0..11] of string = ('Left', 'Top', 'Position', 'OldCreateOrder', 'PixelsPerInch', 'TextHeight',
    'Font.Charset', 'Font.Name', 'Scaled', 'TabOrder', 'DesignSize', 'ParentColor');

{ AutoScroll is the form's alone: its scroll range reaching every control, as on Windows }
function IsSkipped(const Path: string; Root: Boolean): Boolean;
var
  I: Integer;
begin
  Result := True;
  for I := 0 to High(Skipped) do
    if SameText(Path, Skipped[I]) and (Root or (I > 2)) then Exit;
  Result := not Root and SameText(Path, 'AutoScroll');
end;

{ the items of a list value ('a' 'b' ...): one per line, a '+' at a line's end joins the next }
procedure ListItems(const Raw: string; Items: TStrings);
var
  Lines: TStringList;
  I: Integer;
  S, Item: string;
begin
  Lines := TStringList.Create;
  try
    Lines.Text := Raw;
    Item := '';
    for I := 0 to Lines.Count - 1 do
    begin
      S := Trim(Lines[I]);
      if (S <> '') and (S[1] = '(') then S := Trim(Copy(S, 2, MaxInt));
      if (S <> '') and (S[Length(S)] = ')') and ((Length(S) = 1) or (S[Length(S) - 1] <> '''') or
        (I = Lines.Count - 1)) then
        S := Trim(Copy(S, 1, Length(S) - 1));
      if S = '' then Continue;
      if S[Length(S)] = '+' then
      begin
        Item := Item + Trim(Copy(S, 1, Length(S) - 1)) + ' + ';
        Continue;
      end;
      Items.Add(Item + S);
      Item := '';
    end;
  finally
    Lines.Free;
  end;
end;

type
  { what the loader's text is made with }
  TLoaderText = record
    FormName: string;
    Assets: TStrings;
    Names: TStringList;            // the form's components, sorted
    Late: string;                  // the references to them, set at the end
    { the form's scroll position its text was saved at (VertScrollBar / HorzScrollBar.Position): its own controls'
      places are the scrolled ones, as the VCL keeps them, and get it added back }
    ScrollX, ScrollY: Integer;
    Shift: Boolean;                // the object's places are the form's own controls' (scrolled)
  end;

procedure CollectNames(Obj: TDfmObject; Names: TStrings);
var
  I: Integer;
  C: TDfmObject;
begin
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if C.Name = '' then Continue;
    Names.Add(C.Name);
    { an inline frame's own components are the frame's }
    if C.Kind = dokObject then CollectNames(C, Names);
  end;
end;

{ the bytes of a binary value: its hex digits }
function HexBytes(const Raw: string): string;
var
  I, N: Integer;
  Hex: string;
begin
  Hex := '';
  for I := 1 to Length(Raw) do
    if Raw[I] in ['0'..'9', 'A'..'F', 'a'..'f'] then Hex := Hex + Raw[I];
  SetLength(Result, Length(Hex) div 2);
  for I := 1 to Length(Result) do
  begin
    N := StrToInt('$' + Copy(Hex, I * 2 - 1, 2));
    Result[I] := Chr(N);
  end;
end;

{ a graphic's file in its data - Picture.Data: the graphic's class name (a short string; Named), then for most classes
  the file's size (4 bytes) and the file; a bitmap's Data (Glyph.Data): the size and the file -; '' when Android cannot
  show it (a metafile) }
function PictureFile(const Data: string; Named: Boolean; out Ext: string): string;
var
  N: Integer;
begin
  Result := '';
  Ext := '';
  if Data = '' then Exit;
  if Named then
  begin
    N := Ord(Data[1]);
    Result := Copy(Data, N + 2, MaxInt);
  end
  else
    Result := Data;
  if (Length(Result) >= 4) and (Ord(Result[1]) or Ord(Result[2]) shl 8 or Ord(Result[3]) shl 16 or
    Ord(Result[4]) shl 24 = Length(Result) - 4) then
    Result := Copy(Result, 5, MaxInt);
  if Copy(Result, 1, 2) = 'BM' then Ext := '.bmp'
  else if Copy(Result, 1, 2) = #$FF#$D8 then Ext := '.jpg'
  else if Copy(Result, 1, 4) = #$89'PNG' then Ext := '.png'
  else if Copy(Result, 1, 4) = 'GIF8' then Ext := '.gif'
  else if Copy(Result, 1, 4) = #0#0#1#0 then Ext := '.ico'
  else Result := '';
end;

{ Data an asset of the APK named Name }
procedure AddAsset(const Name, Data: string; Assets: TStrings);
var
  A: TDroidAsset;
begin
  A := TDroidAsset.Create;
  A.Data := Data;
  Assets.AddObject(Name, A);
end;

{ Target's graphic property Prop (Picture, its Data with the class's name; Glyph, a bitmap's): the graphic as an asset,
  the statement that loads it }
function PictureLoad(const Raw, Target, Prop, FormName: string; Assets: TStrings): string;
var
  Data, Ext, Name: string;
begin
  Result := '';
  if Assets = nil then Exit;
  Data := PictureFile(HexBytes(Raw), SameText(Prop, 'Picture'), Ext);
  if Data = '' then Exit;
  Name := 'd7/' + FormName + '.' + Target;
  if not SameText(Prop, 'Picture') then Name := Name + '.' + Prop;
  Name := Name + Ext;
  AddAsset(Name, Data, Assets);
  Result := Target + '.' + Prop + '.LoadFromAsset(''' + Name + '''); ';
end;

{ the length of the bitmap file at P of D: its headers, colours and pixels (the file header's size is not to be trusted
  in an image list's data) }
function BmpLength(const D: string; P: Integer): Integer;
var
  Info, W, H, Bits, Pal, Used: Integer;
begin
  Info := Integer(GetD(D, P + 14));
  W := Integer(GetD(D, P + 18));
  H := Abs(Integer(GetD(D, P + 22)));
  Bits := GetW(D, P + 28);
  Used := Integer(GetD(D, P + 46));
  Pal := 0;
  if Bits <= 8 then
  begin
    if Used = 0 then Used := 1 shl Bits;
    Pal := Used * 4;
  end
  else if (GetD(D, P + 30) = BI_BITFIELDS) and (Info = 40) then Pal := 12;
  Result := 14 + Info + Pal + ((W * Bits + 31) div 32) * 4 * H;
end;

{ an image list's Bitmap, ImageList_Write's: its header ('IL', the count, the images' size, the flags), the images'
  bitmap - images side by side in rows - and, masked, the mask's: the images as one PNG in a row, transparent where the
  mask is set }
function ImageListPng(const D: string): string;
var
  Count, CX, CY, Flags, P, L, PerRow, I, X, Y, SX, SY: Integer;
  Img, Mask, Strip: TSdImage;
  C: Cardinal;
begin
  Result := '';
  if (Copy(D, 1, 2) <> 'IL') or (Copy(D, 29, 2) <> 'BM') then Exit;
  Count := GetW(D, 5);
  CX := GetW(D, 11);
  CY := GetW(D, 13);
  Flags := GetW(D, 19);
  if (Count = 0) or (CX = 0) or (CY = 0) then Exit;
  Mask := nil;
  Strip := nil;
  P := 29;
  L := BmpLength(D, P);
  Img := DibToImage(Copy(D, P + 14, L - 14), False);
  try
    P := P + L;
    if (Flags and 1 <> 0) and (Copy(D, P, 2) = 'BM') then Mask := DibToImage(Copy(D, P + 14, BmpLength(D, P) - 14), False);
    PerRow := Img.Width div CX;
    if PerRow < 1 then PerRow := 1;
    Strip := TSdImage.Create(Count * CX, CY, 32);
    for I := 0 to Count - 1 do
      for Y := 0 to CY - 1 do
        for X := 0 to CX - 1 do
        begin
          SX := (I mod PerRow) * CX + X;
          SY := (I div PerRow) * CY + Y;
          C := Img.Pixel(SX, SY);
          if (Mask <> nil) and (Mask.Pixel(SX, SY) and $FFFFFF <> 0) then C := 0
          else if Img.BitCount < 32 then C := C or $FF000000;
          Strip.SetPixel(I * CX + X, Y, C);
        end;
    Strip.Png := True;
    Result := ImageToPng(Strip);
  finally
    Strip.Free;
    Mask.Free;
    Img.Free;
  end;
end;

{ an image list's images as an asset, the statement that loads them }
function ImageListLoad(const Raw, Target, FormName: string; Assets: TStrings): string;
var
  Png, Name: string;
begin
  Result := '';
  if Assets = nil then Exit;
  try
    Png := ImageListPng(HexBytes(Raw));
  except
    on EResImage do Png := '';
  end;
  if Png = '' then Exit;
  Name := 'd7/' + FormName + '.' + Target + '.png';
  AddAsset(Name, Png, Assets);
  Result := Target + '.LoadFromAsset(''' + Name + '''); ';
end;

{ a property's value as Pascal: a string's quoted (DfmQuote), a number, set or name as written }
function PropValue(P: TDfmProp): string;
begin
  if P.Kind = dvkString then Result := DfmQuote(DfmDecode(P.Raw)) else Result := Trim(P.Raw);
end;

{ collection P of Obj (Panels, Columns): an item added for each of its text, its properties set on it }
function CollectionItems(Obj: TDfmObject; P: TDfmProp; const Path: string): string;
var
  Lines: TStringList;
  I, K, N: Integer;
  Q: TDfmProp;
  Prefix: string;
begin
  Result := '';
  Lines := TStringList.Create;
  try
    Lines.Text := P.Raw;
    N := 0;
    for I := 0 to Lines.Count - 1 do
      if SameText(Trim(Lines[I]), 'item') or SameText(Trim(Lines[I]), '<item') then Inc(N);
  finally
    Lines.Free;
  end;
  Prefix := P.Path + '.';
  for I := 0 to N - 1 do
  begin
    Result := Result + 'with ' + Path + '.Add do begin ';
    for K := 0 to Obj.Props.Count - 1 do
    begin
      Q := Obj.Props[K];
      if (Q.Item <> I) or not SameText(Copy(Q.Path, 1, Length(Prefix)), Prefix) then Continue;
      if not (Q.Kind in [dvkString, dvkNumber, dvkSet, dvkName]) then Continue;
      Result := Result + Copy(Q.Path, Length(Prefix) + 1, MaxInt) + ' := ' + PropValue(Q) + '; ';
    end;
    Result := Result + 'end; ';
  end;
end;

{ a text of Delphi 7's list items in the system code page, as Pascal }
function AnsiQuoted(const S: string): string;
var
  W: WideString;
  N: Integer;
begin
  if S = '' then
  begin
    Result := '''''';
    Exit;
  end;
  N := MultiByteToWideChar(SystemLegacyCodePage, 0, PChar(S), Length(S), nil, 0);
  SetLength(W, N);
  if N > 0 then MultiByteToWideChar(SystemLegacyCodePage, 0, PChar(S), Length(S), PWideChar(W), N);
  Result := DfmQuote(W);
end;

{ a list view's Items.Data, Delphi 7's TListItems.WriteData: its size and count, then for each item its image, state and
  overlay indexes, its subitems' count, its data pointer and its caption (a short string), then its subitems (short
  strings) - each an item added with its caption and subitems }
function ListItemsLoad(const Raw, Target: string): string;
var
  D: string;
  Count, I, J, P, Subs, Image, Len: Integer;

  function Int32(At: Integer): Integer;
  begin
    if At + 3 > Length(D) then Result := 0
    else Result := Ord(D[At]) or Ord(D[At + 1]) shl 8 or Ord(D[At + 2]) shl 16 or Ord(D[At + 3]) shl 24;
  end;

  function ShortStr(var At: Integer): string;
  begin
    if At > Length(D) then
    begin
      Result := '';
      Exit;
    end;
    Len := Ord(D[At]);
    Result := Copy(D, At + 1, Len);
    Inc(At, Len + 1);
  end;

begin
  Result := '';
  D := HexBytes(Raw);
  Count := Int32(5);
  P := 9;
  for I := 0 to Count - 1 do
  begin
    if P + 20 > Length(D) then Exit;
    Image := Int32(P);
    Subs := Int32(P + 12);
    Inc(P, 20);
    Result := Result + 'with ' + Target + '.Items.Add do begin Caption := ' + AnsiQuoted(ShortStr(P)) + '; ';
    if Image <> -1 then Result := Result + 'ImageIndex := ' + IntToStr(Image) + '; ';
    for J := 0 to Subs - 1 do Result := Result + 'SubItems.Add(' + AnsiQuoted(ShortStr(P)) + '); ';
    Result := Result + 'end; ';
  end;
end;

{ a tree view's Items.Data, Delphi 7's TTreeNodes.WriteData: the roots' count, then each node - its size, its image,
  selected, state and overlay indexes, its data pointer, its children's count, its text (a short string) - followed by
  its children: each node added under its parent, named by its index in the tree's order (the order they are added in) }
function TreeNodesLoad(const Raw, Target: string): string;
var
  D, S, Acc: string;
  P, Made: Integer;

  function Int32(At: Integer): Integer;
  begin
    if At + 3 > Length(D) then Result := 0
    else Result := Ord(D[At]) or Ord(D[At + 1]) shl 8 or Ord(D[At + 2]) shl 16 or Ord(D[At + 3]) shl 24;
  end;

  procedure Node(Parent: Integer);
  var
    Size, Image, Selected, Children, Len, Me, I: Integer;
    Text, Props: string;
  begin
    if P + 32 > Length(D) then Exit;
    Size := Int32(P);
    Image := Int32(P + 4);
    Selected := Int32(P + 8);
    Children := Int32(P + 24);
    Len := Ord(D[P + 28]);
    Text := Copy(D, P + 29, Len);
    Inc(P, 4 + Size);
    if Parent < 0 then S := Target + '.Items.AddChild(nil, '
    else S := Target + '.Items.AddChild(' + Target + '.Items[' + IntToStr(Parent) + '], ';
    S := S + AnsiQuoted(Text) + ')';
    Props := '';
    if Image <> -1 then Props := Props + 'ImageIndex := ' + IntToStr(Image) + '; ';
    if Selected <> -1 then Props := Props + 'SelectedIndex := ' + IntToStr(Selected) + '; ';
    if Props <> '' then Acc := Acc + 'with ' + S + ' do begin ' + Props + 'end; '
    else Acc := Acc + S + '; ';
    Me := Made;
    Inc(Made);
    for I := 0 to Children - 1 do Node(Me);
  end;

var
  Roots, I: Integer;
begin
  Acc := '';
  D := HexBytes(Raw);
  Roots := Int32(1);
  P := 5;
  Made := 0;
  for I := 0 to Roots - 1 do Node(-1);
  Result := Acc;
end;

function Assignments(Obj: TDfmObject; const Target: string; Root: Boolean; var L: TLoaderText): string;
var
  I, J: Integer;
  P: TDfmProp;
  Path, Value: string;
  Items: TStringList;
begin
  Result := '';
  Items := TStringList.Create;
  try
    for I := 0 to Obj.Props.Count - 1 do
    begin
      P := Obj.Props[I];
      if P.Item >= 0 then Continue;
      Path := P.Path;
      if IsSkipped(Path, Root) then Continue;
      if Target <> '' then Path := Target + '.' + Path;
      case P.Kind of
        dvkString, dvkNumber, dvkSet:
          begin
            Value := PropValue(P);
            if L.Shift and SameText(P.Path, 'Left') then Value := IntToStr(StrToIntDef(Value, 0) + L.ScrollX)
            else if L.Shift and SameText(P.Path, 'Top') then Value := IntToStr(StrToIntDef(Value, 0) + L.ScrollY);
          end;
        dvkName:
          begin
            Value := Trim(P.Raw);
            if not SameText(Copy(P.Path, 1, 2), 'On') and (L.Names.IndexOf(Value) >= 0) then
            begin
              L.Late := L.Late + Path + ' := ' + Value + '; ';
              Continue;
            end;
          end;
        dvkList:
          begin
            if SameText(Copy(Path, Length(Path) - 7, 8), '.Strings') then
            begin
              Items.Clear;
              ListItems(P.Raw, Items);
              { as the VCL's reader: the list's own lines (a value list editor's titles) replaced }
              Result := Result + Copy(Path, 1, Length(Path) - 8) + '.Clear; ';
              for J := 0 to Items.Count - 1 do
                Result := Result + Copy(Path, 1, Length(Path) - 8) + '.Add(' + Items[J] + '); ';
            end;
            Continue;
          end;
        dvkBinary:
          begin
            if (SameText(P.Path, 'Picture.Data') or SameText(P.Path, 'Glyph.Data')) and not Root then
              Result := Result + PictureLoad(P.Raw, Target, Copy(P.Path, 1, Pos('.', P.Path) - 1), L.FormName, L.Assets)
            else if SameText(P.Path, 'Items.Data') and SameText(Obj.ClassName, 'TListView') and not Root then
              Result := Result + ListItemsLoad(P.Raw, Target)
            else if SameText(P.Path, 'Items.Data') and SameText(Obj.ClassName, 'TTreeView') and not Root then
              Result := Result + TreeNodesLoad(P.Raw, Target)
            else if SameText(P.Path, 'Bitmap') and SameText(Obj.ClassName, 'TImageList') and not Root then
              Result := Result + ImageListLoad(P.Raw, Target, L.FormName, L.Assets);
            Continue;
          end;
        dvkCollection:
          begin
            Result := Result + CollectionItems(Obj, P, Path);
            Continue;
          end;
      else
        Continue;
      end;
      Result := Result + Path + ' := ' + Value + '; ';
    end;
  finally
    Items.Free;
  end;
end;

{ the root's client size when its text has only the window's: a form with AutoScroll (Delphi 7's default) stores Width
  and Height, its frame, caption and menu bar included. The frame is Windows' for the form's border style and menu at
  the text's PixelsPerInch - what the VCL gives the form when it reads that text -, so the client area is the designed
  one, which the program fits to the device's width }
function RootClientSize(Root: TDfmObject): string;
const
  { the window styles of TCustomForm.CreateParams by BorderStyle }
  Styles: array[0..5] of record Name: string; Style, ExStyle: DWORD; end = (
    (Name: 'bsNone'; Style: WS_POPUP; ExStyle: 0),
    (Name: 'bsSingle'; Style: WS_CAPTION or WS_BORDER; ExStyle: 0),
    (Name: 'bsSizeable'; Style: WS_CAPTION or WS_THICKFRAME; ExStyle: 0),
    (Name: 'bsDialog'; Style: WS_POPUP or WS_CAPTION; ExStyle: WS_EX_DLGMODALFRAME),
    (Name: 'bsToolWindow'; Style: WS_CAPTION or WS_BORDER; ExStyle: WS_EX_TOOLWINDOW),
    (Name: 'bsSizeToolWin'; Style: WS_CAPTION or WS_THICKFRAME; ExStyle: WS_EX_TOOLWINDOW));
var
  W, H, Ppi: TDfmProp;
  Border: string;
  I, Kind, Dpi: Integer;
  Frame: TRect;
begin
  Result := '';
  W := Root.FindProp('Width');
  H := Root.FindProp('Height');
  if (W = nil) or (H = nil) or (Root.FindProp('ClientWidth') <> nil) or (Root.FindProp('ClientHeight') <> nil) then Exit;
  Kind := 2;
  if Root.FindProp('BorderStyle') <> nil then
  begin
    Border := Trim(Root.FindProp('BorderStyle').Raw);
    for I := 0 to High(Styles) do
      if SameText(Border, Styles[I].Name) then Kind := I;
  end;
  Dpi := 96;
  Ppi := Root.FindProp('PixelsPerInch');
  if Ppi <> nil then Dpi := StrToIntDef(Trim(Ppi.Raw), 96);
  Frame := Rect(0, 0, 0, 0);
  if not AdjustWindowRectExForDpi(Frame, Styles[Kind].Style, Root.FindProp('Menu') <> nil, Styles[Kind].ExStyle,
    Dpi) then
    Exit;
  Result := Format('ClientWidth := %d; ClientHeight := %d; ', [StrToIntDef(Trim(W.Raw), 0) - (Frame.Right - Frame.Left),
    StrToIntDef(Trim(H.Raw), 0) - (Frame.Bottom - Frame.Top)]);
end;

{ the objects inside an inline frame (Base: the frame, or a frame inline in it): the frame's own components, which its
  .dfm made - only the properties the form's text gives them -, those of a frame inline in it under that frame }
function FrameOverrides(Obj: TDfmObject; const Base: string; var L: TLoaderText): string;
var
  I: Integer;
  C: TDfmObject;
begin
  Result := '';
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if C.Name = '' then Continue;
    Result := Result + Assignments(C, Base + '.' + C.Name, False, L);
    if C.Kind = dokInline then Result := Result + FrameOverrides(C, Base + '.' + C.Name, L)
    else Result := Result + FrameOverrides(C, Base, L);
  end;
end;

function Components(Obj: TDfmObject; const ParentName: string; var L: TLoaderText): string;
var
  I: Integer;
  C: TDfmObject;
  Parent: string;
begin
  Result := '';
  for I := 0 to Obj.Children.Count - 1 do
  begin
    C := Obj.Children[I];
    if C.Name = '' then Continue;
    { a frame inline: made by its class - its own .dfm's components with it -, then the form's properties over the
      frame's and its components' }
    if C.Kind = dokInline then
    begin
      L.Shift := ParentName = 'Self';
      Result := Result + C.Name + ' := ' + C.ClassName + '.Create(Self); ' + C.Name + '.Name := ''' + C.Name + '''; ' +
        C.Name + '.Parent := ' + ParentName + '; ' + Assignments(C, C.Name, False, L);
      L.Shift := False;
      Result := Result + FrameOverrides(C, C.Name, L);
      Continue;
    end;
    if C.Kind <> dokObject then Continue;
    { a menu's first items belong to its Items }
    Parent := ParentName;
    if SameText(C.ClassName, 'TMenuItem') and not SameText(Obj.ClassName, 'TMenuItem') then Parent := Parent + '.Items';
    L.Shift := ParentName = 'Self';
    { a dataset's persistent fields lie inside it in the text: they belong to its Fields, as Delphi's reader gives
      them their DataSet. Such a field always has its FieldName there; a control named ...Field (a text field) does not }
    if (ParentName <> 'Self') and SameText(Copy(C.ClassName, Length(C.ClassName) - 4, 5), 'Field') and
      (C.FindProp('FieldName') <> nil) then
      Result := Result + C.Name + ' := ' + C.ClassName + '.Create(Self); ' + C.Name + '.Name := ''' + C.Name + '''; ' +
        C.Name + '.DataSet := ' + Parent + '; ' + Assignments(C, C.Name, False, L)
    { an action list's actions: its ActionList }
    else if (ParentName <> 'Self') and SameText(Copy(Obj.ClassName, Length(Obj.ClassName) - 9, 10), 'ActionList') then
      Result := Result + C.Name + ' := ' + C.ClassName + '.Create(Self); ' + C.Name + '.Name := ''' + C.Name + '''; ' +
        C.Name + '.ActionList := ' + Parent + '; ' + Assignments(C, C.Name, False, L)
    else
      Result := Result + C.Name + ' := ' + C.ClassName + '.Create(Self); ' + C.Name + '.Name := ''' + C.Name + '''; ' +
        C.Name + '.Parent := ' + Parent + '; ' + Assignments(C, C.Name, False, L);
    L.Shift := False;
    Result := Result + Components(C, C.Name, L);
  end;
end;

procedure AndroidComponentBases(Into: TStrings);
begin
  Into.Add('TMaterialControl');
  Into.Add('TMaterialComponent');
end;

procedure AndroidComponentClasses(const RtlDir: string; Into: TStrings);
var
  Parents, Lines: TStringList;
  F: TSearchRec;
  I, P: Integer;
  S, Name, Parent: string;
  Found: Boolean;
begin
  Parents := TStringList.Create;           // Name=Parent of every class declared
  Lines := TStringList.Create;
  try
    if SysUtils.FindFirst(IncludeTrailingPathDelimiter(RtlDir) + '*.pas', faAnyFile, F) = 0 then
    try
      repeat
        Lines.LoadFromFile(IncludeTrailingPathDelimiter(RtlDir) + F.Name);
        for I := 0 to Lines.Count - 1 do
        begin
          S := Trim(Lines[I]);
          P := Pos('= class(', S);
          if (P < 2) or not DfmIsName(Trim(Copy(S, 1, P - 1))) then Continue;
          Name := Trim(Copy(S, 1, P - 1));
          Parent := Copy(S, P + 8, MaxInt);
          P := Pos(',', Parent);
          if P = 0 then P := Pos(')', Parent);
          Parents.Values[Name] := Trim(Copy(Parent, 1, P - 1));
        end;
      until SysUtils.FindNext(F) <> 0;
    finally
      SysUtils.FindClose(F);
    end;
    Into.Clear;
    for I := 0 to Parents.Count - 1 do
    begin
      Name := Parents.Names[I];
      Found := False;
      Parent := Name;
      P := 0;
      while (Parent <> '') and not Found and (P < 32) do
      begin
        Found := SameText(Parent, 'TComponent');
        Parent := Parents.Values[Parent];
        Inc(P);
      end;
      if Found then Into.Add(Name);
    end;
    if Into is TStringList then TStringList(Into).Sort;
  finally
    Lines.Free;
    Parents.Free;
  end;
end;

function DfmLoaderText(const Dfm: string; Assets: TStrings; out FormClass, Err: string): string;
var
  D: TDfmText;
  L: TLoaderText;
begin
  Result := '';
  Err := '';
  FormClass := '';
  D := TDfmText.Create(Dfm);
  L.Names := TStringList.Create;
  try
    if not D.Valid or (D.Root = nil) then
    begin
      Err := Format('The form''s text cannot be read (line %d)', [D.ErrorLine]);
      Exit;
    end;
    FormClass := D.Root.ClassName;
    L.FormName := D.Root.Name;
    L.Assets := Assets;
    L.Names.Sorted := True;
    L.Names.CaseSensitive := False;
    CollectNames(D.Root, L.Names);
    L.Late := '';
    L.ScrollX := 0;
    L.ScrollY := 0;
    L.Shift := False;
    if D.Root.FindProp('HorzScrollBar.Position') <> nil then
      L.ScrollX := StrToIntDef(Trim(D.Root.FindProp('HorzScrollBar.Position').Raw), 0);
    if D.Root.FindProp('VertScrollBar.Position') <> nil then
      L.ScrollY := StrToIntDef(Trim(D.Root.FindProp('VertScrollBar.Position').Raw), 0);
    Result := 'procedure ' + FormClass + '._DfmLoad; begin ' + Assignments(D.Root, '', True, L) + RootClientSize(D.Root);
    Result := Result + Components(D.Root, 'Self', L) + L.Late + 'end;';
    { one line }
    Result := StringReplace(StringReplace(Result, #13, ' ', [rfReplaceAll]), #10, ' ', [rfReplaceAll]);
  finally
    L.Names.Free;
    D.Free;
  end;
end;

end.
