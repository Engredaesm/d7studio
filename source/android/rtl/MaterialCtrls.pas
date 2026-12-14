{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}

unit MaterialCtrls;

{ Material 3's controls that Delphi 7 has no counterpart of: a switch, a slider, an outlined text field, a card, chips,
  a floating action button, a circular progress indicator, a snackbar, a bottom navigation bar, tabs, a navigation
  drawer and the form's top app bar. One source for both sides: D7 Studio's Android compiler compiles it with the Android
  runtime, Delphi 7 into the MaterialControls package, whose design package puts the controls on the palette's page
  Android [Material]. Each control derives from TMaterialControl and paints itself on its Canvas in Material 3's colour
  roles - the device's palette on Android, the baseline in the Form Designer (MaterialRoles) - or the colours of its own
  (Colors, TMaterialColors), and takes the mouse, on Android the touches, as the VCL's controls do. Sizes are in form
  pixels, Material's dp. A control of one's own derives from TMaterialControl the same way. }

interface

uses
  {$IFNDEF ANDROID}
  Windows, Messages,
  {$ENDIF}
  Types, SysUtils, Classes, Graphics, Controls, StdCtrls, ExtCtrls, ComCtrls, ImgList, MaterialRoles;

type
  { a symbol of Material's, drawn with the canvas: an item's or a button's picture without an image list }
  TMaterialIcon = (miNone, miAdd, miClose, miCheck, miMenu, miSearch, miHome, miEdit, miDelete, miShare, miSettings,
    miFavorite, miPerson, miBack, miForward, miRefresh);

  { the colours of a Material control or component over Material 3's roles: Accent in place of the primary role (and the
    containers made from it), Surface in place of its own ground - clDefault, the default, keeps the role, the device's
    palette in its theme; a colour of one's own stays in the dark theme. A change calls OnChange }
  TMaterialColors = class(TPersistent)
  private
    FAccent, FSurface: TColor;
    FOnChange: TNotifyEvent;
    procedure SetAccent(Value: TColor);
    procedure SetSurface(Value: TColor);
  public
    constructor Create;
    procedure Assign(Source: TPersistent); override;
    { Accent, else Role's colour (trPrimary; trInversePrimary on an inverse surface) }
    function AccentOr(Role: TThemeRole): TColor;
    { what is drawn on AccentOr: black or white, whichever stands out from Accent, else Role's (trOnPrimary) }
    function OnAccentOr(Role: TThemeRole): TColor;
    { a container of the accent: Accent faint over Ground, else Role's (trPrimaryContainer, trSecondaryContainer) }
    function Container(Role: TThemeRole; Ground: TColor): TColor;
    { what is drawn on Container: Accent, else Role's (trOnPrimaryContainer, trOnSecondaryContainer) }
    function OnContainer(Role: TThemeRole): TColor;
    { Surface, else Default (a role's colour, or the parent's ground) }
    function SurfaceOr(Default: TColor): TColor;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  published
    property Accent: TColor read FAccent write SetAccent default clDefault;
    property Surface: TColor read FSurface write SetSurface default clDefault;
  end;

  { The base of every Material control, and of one of your own: a control that draws itself in its Paint, on Android a
    view that also holds views (a card's controls, a text field's edit). It is drawn again when a property changes
    (Redraw), a tap is its Click (on Android from the touches: its view has no click listener of its own), and its own
    colours lie over Material's roles (Colors). A control of your own derives from it, draws in Paint with the methods
    below - its ground, Material's boxes, shadow, texts and icons, the disabled state's faded colours -, takes its
    colours from Colors, RoleColor and TextColorOf, calls Redraw from its properties' setters, and handles MouseDown /
    MouseMove / MouseUp; its unit, on the project's search path, compiles for Android and in its design package for the
    Form Designer, whose palette offers it to Android forms }
  TMaterialControl = class(TCustomControl)
  private
    FColors: TMaterialColors;
    procedure SetColors(Value: TMaterialColors);
    procedure ColorsChange(Sender: TObject);
  protected
    { drawn again: after a property that changes the picture }
    procedure Redraw;
    { Colors changed: the control drawn again }
    procedure ColorsChanged; virtual;
    { the colour behind the control: its parent's }
    function Ground: TColor;
    { Color at Percent over Ground: Material's disabled state - 38 for texts and marks, 12 for frames and fills }
    function Faded(Color: TColor; Percent: Integer): TColor;
    { Role's colour for a text, or Font.Color when it is not clWindowText (the default) }
    function TextColorOf(Role: TThemeRole): TColor;
    { on Canvas, in the control's pixels: a box with corners of Radius - Fill (clNone: none), a frame of Stroke Width
      wide (clNone: none) -, an elevated box's shadow, S with its left edge or its middle at X and its middle at Y, an
      icon of Size pixels centred on X, Y }
    procedure FillBox(R: TRect; Fill, Stroke: TColor; Width, Radius: Integer);
    procedure FillShadow(R: TRect; Radius: Integer);
    procedure WriteText(X, Y: Integer; const S: string; Color: TColor);
    procedure WriteTextCentred(X, Y: Integer; const S: string; Color: TColor);
    procedure DrawIcon(Icon: TMaterialIcon; X, Y, Size: Integer; Color: TColor);
    {$IFDEF ANDROID}
    procedure UpdateView; override;
    function WantsTouches: Boolean; override;
    function NeedsClicks: Boolean; override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    {$ELSE}
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Colors: TMaterialColors read FColors write SetColors;
    {$IFNDEF ANDROID}
    property Align;
    property Anchors;
    property Enabled;
    property Font;
    property ParentFont;
    property Hint;
    property ShowHint;
    property ParentShowHint;
    property Visible;
    property OnClick;
    property OnMouseDown;
    property OnMouseMove;
    property OnMouseUp;
    {$ENDIF}
  end;

  { the base of the Material components - those that show views of their own over their form (a snackbar, a navigation
    drawer) or give it its top app bar -: their own colours over Material's roles (Colors) }
  TMaterialComponent = class(TComponent)
  private
    FColors: TMaterialColors;
    procedure SetColors(Value: TMaterialColors);
    procedure ColorsChange(Sender: TObject);
  protected
    { Colors changed: what the component shows drawn again }
    procedure ColorsChanged; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Colors: TMaterialColors read FColors write SetColors;
  end;

  { Material's switch: a track with its thumb, the text beside it (Alignment taLeftJustify: the text at the left, the
    switch at the right, as in a list); a tap turns it, then OnClick }
  TSwitch = class(TMaterialControl)
  private
    FChecked: Boolean;
    FAlignment: TAlignment;
    procedure SetChecked(Value: Boolean);
    procedure SetAlignment(Value: TAlignment);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
  published
    {$IFNDEF ANDROID}
    property Caption;
    {$ENDIF}
    property Checked: Boolean read FChecked write SetChecked default False;
    property Alignment: TAlignment read FAlignment write SetAlignment default taLeftJustify;
  end;

  { Material's slider: a track from Min to Max, its thumb at Position, moved by a drag (a step of Frequency, 0 any);
    ShowValue: the value in a bubble over the thumb while it moves; OnChange }
  TSlider = class(TMaterialControl)
  private
    FMin, FMax, FPosition, FFrequency: Integer;
    FShowValue, FDragging: Boolean;
    FOnChange: TNotifyEvent;
    procedure SetMin(Value: Integer);
    procedure SetMax(Value: Integer);
    procedure SetPosition(Value: Integer);
    function ThumbX: Integer;
    procedure MoveTo(X: Integer);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Min: Integer read FMin write SetMin default 0;
    property Max: Integer read FMax write SetMax default 100;
    property Position: Integer read FPosition write SetPosition default 0;
    property Frequency: Integer read FFrequency write FFrequency default 0;
    property ShowValue: Boolean read FShowValue write FShowValue default True;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { Material's outlined text field: an edit inside a frame whose label (Caption) lies in it while it is empty and has no
    focus, and else floats onto the frame's top, small; the frame and the label in the primary colour while it has the
    focus; Text, OnChange }
  TTextField = class(TMaterialControl)
  private
    FEdit: TEdit;
    FFocused: Boolean;
    FOnChange: TNotifyEvent;
    function GetText: string;
    procedure SetText(const Value: string);
    procedure EditEnter(Sender: TObject);
    procedure EditExit(Sender: TObject);
    procedure EditChange(Sender: TObject);
    function LabelHeight: Integer;
    function Floating: Boolean;
    procedure PlaceEdit;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    {$IFNDEF ANDROID}
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
    { the edit inside: its other properties }
    property Edit: TEdit read FEdit;
  published
    {$IFNDEF ANDROID}
    property Caption;
    {$ENDIF}
    property Text: string read GetText write SetText;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TCardKind = (ckElevated, ckFilled, ckOutlined);

  { Material's card: a rounded surface that holds controls - elevated (a shadow under it), filled or outlined }
  TCard = class(TMaterialControl)
  private
    FKind: TCardKind;
    procedure SetKind(Value: TCardKind);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Kind: TCardKind read FKind write SetKind default ckElevated;
  end;

  TChipKind = (chAssist, chFilter, chInput, chSuggestion);

  { Material's chip: a small rounded label - an assist chip's action, a filter chip's choice (a tap checks it, a mark
    in front), an input chip's entry (its x at the right: OnRemove), a suggestion; Icon in front }
  TChip = class(TMaterialControl)
  private
    FKind: TChipKind;
    FChecked: Boolean;
    FIcon: TMaterialIcon;
    FDownX: Integer;
    FOnRemove: TNotifyEvent;
    procedure SetKind(Value: TChipKind);
    procedure SetChecked(Value: Boolean);
    procedure SetIcon(Value: TMaterialIcon);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
  published
    {$IFNDEF ANDROID}
    property Caption;
    {$ENDIF}
    property Kind: TChipKind read FKind write SetKind default chAssist;
    property Checked: Boolean read FChecked write SetChecked default False;
    property Icon: TMaterialIcon read FIcon write SetIcon default miNone;
    property OnRemove: TNotifyEvent read FOnRemove write FOnRemove;
  end;

  { Material's chips of a set: a chip for each of Items, in rows; filter chips (MultiSelect: several checked, else one,
    ItemIndex) or suggestion chips; a tap: OnChange }
  TChipGroup = class(TMaterialControl)
  private
    FItems: TStrings;
    FChecks: array of Boolean;   // the items checked, by their indexes
    FMultiSelect: Boolean;
    FRects: array of TRect;      // the chips' places, as Paint laid them out
    FOnChange: TNotifyEvent;
    procedure SetItems(Value: TStrings);
    procedure ItemsChanged(Sender: TObject);
    function GetChecked(Index: Integer): Boolean;
    procedure SetChecked(Index: Integer; Value: Boolean);
    function GetItemIndex: Integer;
    procedure SetItemIndex(Value: Integer);
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    property Checked[Index: Integer]: Boolean read GetChecked write SetChecked;
  published
    property Items: TStrings read FItems write SetItems;
    property MultiSelect: Boolean read FMultiSelect write FMultiSelect default False;
    property ItemIndex: Integer read GetItemIndex write SetItemIndex default -1;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { Material's floating action button: a rounded square in the primary container's colour, its Icon (or an image of
    Images) in the middle; with a Caption an extended one, the text beside the icon }
  TFloatingActionButton = class(TMaterialControl)
  private
    FIcon: TMaterialIcon;
    FImages: TCustomImageList;
    FImageIndex: Integer;
    procedure SetIcon(Value: TMaterialIcon);
    procedure SetImages(Value: TCustomImageList);
    procedure SetImageIndex(Value: Integer);
  protected
    procedure Paint; override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
  published
    {$IFNDEF ANDROID}
    property Caption;
    {$ENDIF}
    property Icon: TMaterialIcon read FIcon write SetIcon default miAdd;
    property Images: TCustomImageList read FImages write SetImages;
    property ImageIndex: Integer read FImageIndex write SetImageIndex default -1;
  end;

  { Material's circular progress indicator: Position of Max as an arc of a ring, or with Indeterminate an arc turning
    until it is turned off }
  TCircularProgress = class(TMaterialControl)
  private
    FPosition, FMax, FTurn: Integer;
    FIndeterminate: Boolean;
    FTimer: TTimer;
    procedure SetPosition(Value: Integer);
    procedure SetMax(Value: Integer);
    procedure SetIndeterminate(Value: Boolean);
    procedure Tick(Sender: TObject);
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Position: Integer read FPosition write SetPosition default 0;
    property Max: Integer read FMax write SetMax default 100;
    property Indeterminate: Boolean read FIndeterminate write SetIndeterminate default False;
  end;

  { an item of a bottom navigation bar or a navigation drawer: its text, its Icon or an image of the control's Images }
  TNavigationItem = class(TCollectionItem)
  private
    FCaption: string;
    FIcon: TMaterialIcon;
    FImageIndex: Integer;
    procedure SetCaption(const Value: string);
    procedure SetIcon(Value: TMaterialIcon);
    procedure SetImageIndex(Value: Integer);
  public
    constructor Create(Collection: TCollection); override;
  published
    property Caption: string read FCaption write SetCaption;
    property Icon: TMaterialIcon read FIcon write SetIcon default miNone;
    property ImageIndex: Integer read FImageIndex write SetImageIndex default -1;
  end;

  { the items of a bottom navigation bar or a navigation drawer: a change repaints Owner }
  TNavigationItems = class(TCollection)
  private
    FOwner: TPersistent;
    function GetItem(Index: Integer): TNavigationItem;
  protected
    procedure Update(Item: TCollectionItem); override;
    {$IFNDEF ANDROID}
    function GetOwner: TPersistent; override;
    {$ENDIF}
  public
    constructor Create(AOwner: TPersistent);
    { the items of ItemClass, a class derived from TNavigationItem (an app bar's actions) }
    constructor CreateOf(AOwner: TPersistent; ItemClass: TCollectionItemClass);
    function Add: TNavigationItem;
    property Items[Index: Integer]: TNavigationItem read GetItem; default;
  end;

  { the base of the bars that choose one of their items, side by side in equal columns, and show a page control's page
    of the same index (a bottom navigation, a tab bar): a tap on a column chooses its item - the index, PageControl's page,
    OnChange }
  TMaterialPager = class(TMaterialControl)
  private
    FPageControl: TPageControl;
    FOnChange: TNotifyEvent;
    procedure SetPageControl(Value: TPageControl);
  protected
    FIndex: Integer;                  // the item chosen
    { how many items lie side by side }
    function ItemCount: Integer; virtual; abstract;
    { Value chosen: PageControl's page of that index shown, the bar drawn again }
    procedure SetIndex(Value: Integer);
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  published
    property PageControl: TPageControl read FPageControl write SetPageControl;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { Material's navigation bar at the bottom of the screen (aligned to it): its Items side by side, the chosen one's icon
    on a pill; a tap chooses one - ItemIndex, PageControl's page of that index, OnChange }
  TBottomNavigation = class(TMaterialPager)
  private
    FItems: TNavigationItems;
    FImages: TCustomImageList;
    procedure SetItems(Value: TNavigationItems);
    procedure SetImages(Value: TCustomImageList);
  protected
    function ItemCount: Integer; override;
    procedure Paint; override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    {$IFNDEF ANDROID}
    { aligned to the bottom when made: the form's file keeps another Align, alNone too }
    property Align default alBottom;
    {$ENDIF}
    property Items: TNavigationItems read FItems write SetItems;
    property Images: TCustomImageList read FImages write SetImages;
    property ItemIndex: Integer read FIndex write SetIndex default 0;
  end;

  { Material's tabs: Tabs side by side, the chosen one's text in the primary colour over its indicator; a tap chooses
    one - TabIndex, PageControl's page of that index, OnChange }
  TTabBar = class(TMaterialPager)
  private
    FTabs: TStrings;
    procedure SetTabs(Value: TStrings);
    procedure TabsChanged(Sender: TObject);
  protected
    function ItemCount: Integer; override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Tabs: TStrings read FTabs write SetTabs;
    property TabIndex: Integer read FIndex write SetIndex default 0;
  end;
  TSnackbar = class;

  { a snackbar's bar on its form }
  TSnackbarView = class(TMaterialControl)
  private
    FBar: TSnackbar;
    FActionLeft: Integer;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  end;

  { Material's snackbar: Show puts Text on a dark bar at the bottom of its form (the owner) for Duration milliseconds,
    with ActionCaption's action at its right - a tap: OnAction, and the bar goes }
  TSnackbar = class(TMaterialComponent)
  private
    FText, FActionCaption: string;
    FDuration: Integer;
    FView: TSnackbarView;
    FTimer: TTimer;
    FOnAction: TNotifyEvent;
    procedure Expired(Sender: TObject);
  protected
    procedure ColorsChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Show;
    procedure ShowText(const AText: string);
    procedure Hide;
    procedure DoAction;
    function Showing: Boolean;
  published
    property Text: string read FText write FText;
    property ActionCaption: string read FActionCaption write FActionCaption;
    property Duration: Integer read FDuration write FDuration default 4000;
    property OnAction: TNotifyEvent read FOnAction write FOnAction;
  end;

  TNavigationDrawer = class;

  { a part of an open drawer - its sheet, the scrim beside it -: a drag on it moves the sheet (the drawer's Drag...), a
    tap is Tapped }
  TDrawerPart = class(TMaterialControl)
  private
    FDrawer: TNavigationDrawer;
  protected
    { X of the part in its form's pixels }
    function FormX(X: Integer): Integer; virtual;
    { a touch that did not move the sheet }
    procedure Tapped(X, Y: Integer); virtual; abstract;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  end;

  { a drawer's sheet at the left of its form; a tap on an item chooses it }
  TDrawerSheet = class(TDrawerPart)
  protected
    procedure Paint; override;
    function FormX(X: Integer): Integer; override;
    procedure Tapped(X, Y: Integer); override;
  end;

  { the rest of a form while its drawer is open: on Android dimmed (Material's scrim); a tap closes the drawer }
  TDrawerScrim = class(TDrawerPart)
  protected
    procedure Tapped(X, Y: Integer); override;
    {$IFDEF ANDROID}
    procedure UpdateView; override;
    {$ENDIF}
  end;

  { Material's modal navigation drawer: Open slides its sheet over its form (the owner) from the left - Header at its
    top, then Items, the chosen one on a pill -; a tap on an item chooses it (ItemIndex, OnChange) and closes it, as a
    tap beside it does. The sheet follows a drag: let go past half its width, or flung, it closes, else it opens again;
    on Android a swipe from the form's left edge pulls it out (SwipeOpen), and Back closes it }
  TNavigationDrawer = class(TMaterialComponent)
  private
    FItems: TNavigationItems;
    FImages: TCustomImageList;
    FHeader: string;
    FItemIndex: Integer;
    FSheet: TDrawerSheet;
    FScrim: TDrawerScrim;
    FOnChange: TNotifyEvent;
    FSwipeOpen: Boolean;
    FOnOpen, FOnClose: TNotifyEvent;
    FOffset: Integer;                 // the sheet's place: 0 open, minus its width shut
    FDragBase, FDragStart, FDragX: Integer;
    FDragged: Boolean;
    FDragTime: TDateTime;
    FVelocity: Double;                // the last move's, in form pixels a millisecond
    procedure SetOffset(Value: Integer);
    procedure SetSwipeOpen(Value: Boolean);
    { on Android 10 and later the middle 200 dp of the form's left edge kept from the system's Back gesture while the
      drawer opens by a swipe }
    procedure ReserveEdge;
    procedure SetItems(Value: TNavigationItems);
    procedure SetImages(Value: TCustomImageList);
  protected
    procedure ColorsChanged; override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Open;
    procedure Close;
    function Opened: Boolean;
    { Index chosen as a tap chooses it: ItemIndex, OnChange, the drawer closed }
    procedure Choose(Index: Integer);
    { a drag of the sheet, at FormX in its form's pixels: started, moved, ended - True when the finger moved the sheet,
      which then opens or closes (a tap otherwise) }
    procedure DragStart(FormX: Integer);
    procedure DragMove(FormX: Integer);
    function DragEnd: Boolean;
  published
    property Items: TNavigationItems read FItems write SetItems;
    property Images: TCustomImageList read FImages write SetImages;
    property Header: string read FHeader write FHeader;
    property ItemIndex: Integer read FItemIndex write FItemIndex default 0;
    property SwipeOpen: Boolean read FSwipeOpen write SetSwipeOpen default True;
    property OnOpen: TNotifyEvent read FOnOpen write FOnOpen;
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TAppBarNavigation = (anAuto, anNone, anBack, anMenu);
  { the bar's title at the left (asSmall), in its middle (asCenterAligned), or where the project's options put it }
  TAppBarStyle = (asDefault, asSmall, asCenterAligned);
  TShowAsAction = (saIfRoom, saAlways, saNever);

  { an action of a form's app bar: an icon on the bar - its Icon, or an image of the bar's Images -, with ShowAs saIfRoom
    while the bar has room, saAlways always; else, and with saNever, its Caption a line of the bar's overflow menu }
  TAppBarAction = class(TNavigationItem)
  private
    FShowAs: TShowAsAction;
    FEnabled, FVisible: Boolean;
    procedure SetShowAs(Value: TShowAsAction);
    procedure SetEnabled(Value: Boolean);
    procedure SetVisible(Value: Boolean);
  public
    constructor Create(Collection: TCollection); override;
  published
    property ShowAs: TShowAsAction read FShowAs write SetShowAs default saIfRoom;
    property Enabled: Boolean read FEnabled write SetEnabled default True;
    property Visible: Boolean read FVisible write SetVisible default True;
  end;

  { an app bar's actions: a change shows the bar again }
  TAppBarActions = class(TNavigationItems)
  private
    function GetItem(Index: Integer): TAppBarAction;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(AOwner: TPersistent);
    function Add: TAppBarAction;
    property Items[Index: Integer]: TAppBarAction read GetItem; default;
  end;

  TAppBarActionEvent = procedure(Sender: TObject; Action: TAppBarAction) of object;

  { Material's top app bar of the form that owns it, on Android the activity's own bar - the colours Project | Options |
    Android | Appearance gives it - while that form is shown: its Title (empty: the form's Caption) and Subtitle (empty:
    the options'), its navigation icon - anAuto the back arrow on a form shown over the main one, anBack always, anMenu
    Material's menu icon, which opens Drawer, anNone none - and its Actions, the menu of a TMainMenu after them. A tap on
    the navigation icon calls OnNavigate (the back arrow without it closes the form, as Back), on an action OnActionClick.
    Its look over the options': Colors.Surface its ground, Colors.Accent its title and icons (clDefault: the options'),
    Elevation its shadow in dp (-1: the options'), Style asSmall its title at the left, asCenterAligned in its middle
    (asDefault: where the options put it). On Windows it shows
    nothing }
  TAppBar = class(TMaterialComponent)
  private
    FTitle, FSubtitle: string;
    FNavigation: TAppBarNavigation;
    FDrawer: TNavigationDrawer;
    FActions: TAppBarActions;
    FImages: TCustomImageList;
    FOnNavigate: TNotifyEvent;
    FOnActionClick: TAppBarActionEvent;
    FElevation: Integer;
    FStyle: TAppBarStyle;
    procedure SetTitle(const Value: string);
    procedure SetElevation(Value: Integer);
    procedure SetStyle(Value: TAppBarStyle);
    procedure SetSubtitle(const Value: string);
    procedure SetNavigation(Value: TAppBarNavigation);
    procedure SetDrawer(Value: TNavigationDrawer);
    procedure SetActions(Value: TAppBarActions);
    procedure SetImages(Value: TCustomImageList);
  protected
    procedure ColorsChanged; override;
    {$IFNDEF ANDROID}
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    {$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    { the bar shown again while its form is the one shown: after a change in code }
    procedure Refresh;
    { what a tap on the navigation icon does: Drawer opened (anMenu), OnNavigate }
    procedure Navigate;
    { what a tap on Action does: OnActionClick }
    procedure ActionClick(Action: TAppBarAction);
  published
    property Title: string read FTitle write SetTitle;
    property Subtitle: string read FSubtitle write SetSubtitle;
    property Navigation: TAppBarNavigation read FNavigation write SetNavigation default anAuto;
    property Drawer: TNavigationDrawer read FDrawer write SetDrawer;
    property Actions: TAppBarActions read FActions write SetActions;
    property Images: TCustomImageList read FImages write SetImages;
    property Elevation: Integer read FElevation write SetElevation default -1;
    property Style: TAppBarStyle read FStyle write SetStyle default asDefault;
    property OnNavigate: TNotifyEvent read FOnNavigate write FOnNavigate;
    property OnActionClick: TAppBarActionEvent read FOnActionClick write FOnActionClick;
  end;

{ the colour of Material's Role: the device's palette on Android, the light baseline on Windows }
function RoleColor(Role: TThemeRole): TColor;
{ Fore over Back at Percent of its strength (Material's states: 38 disabled, 12 a disabled frame) }
function Mix(Fore, Back: TColor; Percent: Integer): TColor;
{ Role's colour for a text in F, or F's own colour when it is not clWindowText (the default) }
function TextColor(F: TFont; Role: TThemeRole): TColor;
{ Icon drawn in Color, Size pixels square, centred on X, Y }
procedure DrawMaterialIcon(C: TCanvas; Icon: TMaterialIcon; X, Y, Size: Integer; Color: TColor);

implementation

uses
  {$IFDEF ANDROID}
  AndroidApi,
  {$ENDIF}
  Forms;

{$IFNDEF ANDROID}
type
  { the protected members of the VCL's controls: a parent's colour (public on Android, where a cast is checked as Java
    checks it) }
  TControlAccess = class(TControl);
{$ENDIF}

{ ---- drawing ---- }

function RoleColor(Role: TThemeRole): TColor;
{$IFNDEF ANDROID}
var
  C: Integer;
{$ENDIF}
begin
  {$IFDEF ANDROID}
  Result := ArgbToColor(ThemeColor(Role));
  {$ELSE}
  C := BaselineColors[False, Role];
  Result := TColor(((C and $FF) shl 16) or (C and $FF00) or ((C shr 16) and $FF));
  {$ENDIF}
end;

function Mix(Fore, Back: TColor; Percent: Integer): TColor;
var
  F, B, R, G, L: Integer;
begin
  F := ColorToRGB(Fore);
  B := ColorToRGB(Back);
  R := ((F and $FF) * Percent + (B and $FF) * (100 - Percent)) div 100;
  G := (((F shr 8) and $FF) * Percent + ((B shr 8) and $FF) * (100 - Percent)) div 100;
  L := (((F shr 16) and $FF) * Percent + ((B shr 16) and $FF) * (100 - Percent)) div 100;
  Result := TColor(R or (G shl 8) or (L shl 16));
end;

{ the colour behind C: its parent's }
function GroundOf(C: TControl): TColor;
begin
  if C.Parent = nil then Result := clBtnFace
  else
    {$IFDEF ANDROID}
    Result := C.Parent.Color;
    {$ELSE}
    Result := TControlAccess(C.Parent).Color;
    {$ENDIF}
end;

{ a rounded box: Fill (clNone: none), a frame of Stroke's colour Width pixels wide (clNone: none) }
procedure Box(C: TCanvas; R: TRect; Fill, Stroke: TColor; Width, Radius: Integer);
begin
  if Fill = clNone then C.Brush.Style := bsClear
  else
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := Fill;
  end;
  if Stroke = clNone then C.Pen.Style := psClear
  else
  begin
    C.Pen.Style := psSolid;
    C.Pen.Color := Stroke;
    C.Pen.Width := Width;
  end;
  C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, Radius * 2, Radius * 2);
end;

{ Material's shadow of an elevated surface: two rounded boxes under it, a little lower, a shade darker than Ground }
procedure Shadow(C: TCanvas; R: TRect; Ground: TColor; Radius: Integer);
begin
  Box(C, Rect(R.Left, R.Top + 2, R.Right, R.Bottom + 2), Mix(clBlack, Ground, 8), clNone, 1, Radius);
  Box(C, Rect(R.Left, R.Top + 1, R.Right, R.Bottom + 1), Mix(clBlack, Ground, 14), clNone, 1, Radius);
end;

{ S in Color, its left edge at X, its middle at Y }
procedure TextAt(C: TCanvas; X, Y: Integer; const S: string; Color: TColor);
begin
  C.Brush.Style := bsClear;
  C.Font.Color := Color;
  C.TextOut(X, Y - C.TextHeight('Wg') div 2, S);
end;

{ S in Color, its middle at X, Y }
procedure TextCentred(C: TCanvas; X, Y: Integer; const S: string; Color: TColor);
begin
  TextAt(C, X - C.TextWidth(S) div 2, Y, S, Color);
end;

procedure DrawMaterialIcon(C: TCanvas; Icon: TMaterialIcon; X, Y, Size: Integer; Color: TColor);
var
  U, I: Integer;
  P: array of TPoint;
  T: Double;

  function S(V: Integer): Integer;
  begin
    Result := V * Size div 24;
  end;

begin
  if Icon = miNone then Exit;
  U := Size div 12;
  if U < 1 then U := 1;
  C.Pen.Style := psSolid;
  C.Pen.Color := Color;
  C.Pen.Width := U;
  C.Brush.Style := bsClear;
  case Icon of
    miAdd:
      begin
        C.MoveTo(X - S(7), Y);
        C.LineTo(X + S(7), Y);
        C.MoveTo(X, Y - S(7));
        C.LineTo(X, Y + S(7));
      end;
    miClose:
      begin
        C.MoveTo(X - S(6), Y - S(6));
        C.LineTo(X + S(6), Y + S(6));
        C.MoveTo(X + S(6), Y - S(6));
        C.LineTo(X - S(6), Y + S(6));
      end;
    miCheck:
      begin
        C.MoveTo(X - S(7), Y);
        C.LineTo(X - S(2), Y + S(5));
        C.LineTo(X + S(8), Y - S(5));
      end;
    miMenu:
      for I := -1 to 1 do
      begin
        C.MoveTo(X - S(9), Y + I * S(6));
        C.LineTo(X + S(9), Y + I * S(6));
      end;
    miSearch:
      begin
        C.Ellipse(X - S(8), Y - S(8), X + S(4), Y + S(4));
        C.MoveTo(X + S(2), Y + S(2));
        C.LineTo(X + S(8), Y + S(8));
      end;
    miHome:
      begin
        C.MoveTo(X - S(9), Y);
        C.LineTo(X, Y - S(8));
        C.LineTo(X + S(9), Y);
        C.Rectangle(X - S(6), Y - S(2), X + S(6), Y + S(8));
      end;
    miEdit:
      begin
        C.MoveTo(X - S(7), Y + S(7));
        C.LineTo(X + S(5), Y - S(5));
        C.LineTo(X + S(7), Y - S(3));
        C.LineTo(X - S(5), Y + S(9));
        C.LineTo(X - S(7), Y + S(9));
        C.LineTo(X - S(7), Y + S(7));
      end;
    miDelete:
      begin
        C.MoveTo(X - S(8), Y - S(6));
        C.LineTo(X + S(8), Y - S(6));
        C.MoveTo(X - S(3), Y - S(8));
        C.LineTo(X + S(3), Y - S(8));
        C.Rectangle(X - S(6), Y - S(5), X + S(6), Y + S(9));
      end;
    miShare:
      begin
        C.MoveTo(X + S(6), Y - S(6));
        C.LineTo(X - S(6), Y);
        C.LineTo(X + S(6), Y + S(6));
        C.Brush.Style := bsSolid;
        C.Brush.Color := Color;
        C.Ellipse(X + S(3), Y - S(9), X + S(9), Y - S(3));
        C.Ellipse(X - S(9), Y - S(3), X - S(3), Y + S(3));
        C.Ellipse(X + S(3), Y + S(3), X + S(9), Y + S(9));
      end;
    miSettings:
      begin
        C.Ellipse(X - S(6), Y - S(6), X + S(6), Y + S(6));
        C.Ellipse(X - S(2), Y - S(2), X + S(2), Y + S(2));
        for I := 0 to 7 do
        begin
          T := I * Pi / 4;
          C.MoveTo(X + Round(S(6) * Cos(T)), Y + Round(S(6) * Sin(T)));
          C.LineTo(X + Round(S(9) * Cos(T)), Y + Round(S(9) * Sin(T)));
        end;
      end;
    miFavorite:
      begin
        { the heart's curve: x = 16 sin^3 t, y = -(13 cos t - 5 cos 2t - 2 cos 3t - cos 4t), scaled to the icon }
        SetLength(P, 25);
        for I := 0 to 24 do
        begin
          T := I * 2 * Pi / 24;
          P[I].X := X + Round(S(16) * Sin(T) * Sin(T) * Sin(T) / 2);
          P[I].Y := Y - Round(S(1) * (13 * Cos(T) - 5 * Cos(2 * T) - 2 * Cos(3 * T) - Cos(4 * T)) / 2) - S(1);
        end;
        C.Polyline(P);
      end;
    miPerson:
      begin
        C.Ellipse(X - S(4), Y - S(9), X + S(4), Y - S(1));
        C.Arc(X - S(8), Y + S(1), X + S(8), Y + S(17), X + S(8), Y + S(9), X - S(8), Y + S(9));
      end;
    miBack:
      begin
        C.MoveTo(X + S(8), Y);
        C.LineTo(X - S(8), Y);
        C.MoveTo(X - S(2), Y - S(6));
        C.LineTo(X - S(8), Y);
        C.LineTo(X - S(2), Y + S(6));
      end;
    miForward:
      begin
        C.MoveTo(X - S(8), Y);
        C.LineTo(X + S(8), Y);
        C.MoveTo(X + S(2), Y - S(6));
        C.LineTo(X + S(8), Y);
        C.LineTo(X + S(2), Y + S(6));
      end;
    miRefresh:
      begin
        C.Arc(X - S(7), Y - S(7), X + S(7), Y + S(7), X + S(7), Y, X, Y - S(7));
        C.MoveTo(X, Y - S(7));
        C.LineTo(X + S(4), Y - S(10));
        C.MoveTo(X, Y - S(7));
        C.LineTo(X + S(4), Y - S(4));
      end;
  end;
end;

{ an item's picture: an image of Images when it has one, else its Icon }
procedure DrawItemPicture(C: TCanvas; Images: TCustomImageList; ImageIndex: Integer; Icon: TMaterialIcon; X, Y: Integer;
  Color: TColor; Enabled: Boolean);
begin
  if (Images <> nil) and (ImageIndex >= 0) and (ImageIndex < Images.Count) then
    Images.Draw(C, X - Images.Width div 2, Y - Images.Height div 2, ImageIndex, Enabled)
  else
    DrawMaterialIcon(C, Icon, X, Y, 24, Color);
end;

{ a chip in R: its kind's frame or fill, a check mark in front when Checked (a filter chip), its Icon in front, an input
  chip's x at the right; in Colors over the roles, its text in Font's colour }
procedure DrawChip(C: TCanvas; R: TRect; const Text: string; Kind: TChipKind; Checked: Boolean; Icon: TMaterialIcon;
  Enabled: Boolean; Ground: TColor; Colors: TMaterialColors; Font: TFont);
var
  Ink, Fill, Edge: TColor;
  X, Mid: Integer;
begin
  Mid := (R.Top + R.Bottom) div 2;
  Ink := TextColor(Font, trOnSurfaceVariant);
  if Checked then
  begin
    Fill := Colors.Container(trSecondaryContainer, Ground);
    Edge := clNone;
    Ink := Colors.OnContainer(trOnSecondaryContainer);
  end
  else
  begin
    Fill := Colors.SurfaceOr(clNone);
    Edge := RoleColor(trOutlineVariant);
  end;
  if not Enabled then
  begin
    Ink := Mix(RoleColor(trOnSurface), Ground, 38);
    if Fill <> clNone then Fill := Mix(RoleColor(trOnSurface), Ground, 12);
    if Edge <> clNone then Edge := Mix(RoleColor(trOnSurface), Ground, 12);
  end;
  Box(C, R, Fill, Edge, 1, 8);
  X := R.Left + 16;
  if Checked and (Kind = chFilter) then
  begin
    DrawMaterialIcon(C, miCheck, R.Left + 17, Mid, 18, Ink);
    X := R.Left + 34;
  end
  else if Icon <> miNone then
  begin
    DrawMaterialIcon(C, Icon, R.Left + 17, Mid, 18, Ink);
    X := R.Left + 34;
  end;
  TextAt(C, X, Mid, Text, Ink);
  if Kind = chInput then DrawMaterialIcon(C, miClose, R.Right - 17, Mid, 18, Ink);
end;

{ a chip's width for Text: its padding, a mark or icon in front, an input chip's x }
function ChipWidth(C: TCanvas; const Text: string; Kind: TChipKind; Checked: Boolean; Icon: TMaterialIcon): Integer;
begin
  Result := C.TextWidth(Text) + 32;
  if (Checked and (Kind = chFilter)) or (Icon <> miNone) then Inc(Result, 18);
  if Kind = chInput then Inc(Result, 26);
end;

{ on Android C drawn above its siblings - Android's own widgets have an elevation that puts them over views without one,
  whatever their order -: Dp of Material's, in its pixels }
procedure RaiseView(C: TControl; Dp: Integer);
begin
  {$IFDEF ANDROID}
  if C.View <> nil then C.View.setTranslationZ(Dp * C.Scale);
  {$ENDIF}
end;

{ Owner told when Value, a component it refers to, is freed (Windows' FreeNotification: its Notification clears the
  reference); on Android a form's components go with it }
procedure Follow(Owner, Value: TComponent);
begin
  {$IFNDEF ANDROID}
  if Value <> nil then Value.FreeNotification(Owner);
  {$ENDIF}
end;
{ ---- TMaterialComponent ---- }

{$IFDEF ANDROID}
var
  { every Material component made, in the order they were: a form's own app bar or drawer found by FindMaterial }
  Registered: TList;

{ the first Material component of class AClass that form F owns (nil: none) }
function FindMaterial(F: TObject; AClass: TClass): TMaterialComponent;
var
  I: Integer;
begin
  Result := nil;
  if Registered <> nil then
    for I := 0 to Registered.Count - 1 do
      if (TMaterialComponent(Registered[I]).Owner = F) and TObject(Registered[I]).InheritsFrom(AClass) then
      begin
        Result := TMaterialComponent(Registered[I]);
        Exit;
      end;
end;
{$ENDIF}

constructor TMaterialComponent.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FColors := TMaterialColors.Create;
  FColors.OnChange := ColorsChange;
  {$IFDEF ANDROID}
  if Registered = nil then Registered := TList.Create;
  Registered.Add(Self);
  {$ENDIF}
end;

destructor TMaterialComponent.Destroy;
begin
  {$IFDEF ANDROID}
  Registered.Remove(Self);
  {$ENDIF}
  FColors.Free;
  inherited Destroy;
end;

procedure TMaterialComponent.SetColors(Value: TMaterialColors);
begin
  FColors.Assign(Value);
end;

procedure TMaterialComponent.ColorsChange(Sender: TObject);
begin
  ColorsChanged;
end;

procedure TMaterialComponent.ColorsChanged;
begin
end;

{ ---- TMaterialColors ---- }

constructor TMaterialColors.Create;
begin
  inherited Create;
  FAccent := clDefault;
  FSurface := clDefault;
end;

procedure TMaterialColors.Assign(Source: TPersistent);
begin
  if Source is TMaterialColors then
  begin
    FAccent := TMaterialColors(Source).FAccent;
    FSurface := TMaterialColors(Source).FSurface;
    if Assigned(FOnChange) then FOnChange(Self);
  end
  else
    inherited Assign(Source);
end;

procedure TMaterialColors.SetAccent(Value: TColor);
begin
  FAccent := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TMaterialColors.SetSurface(Value: TColor);
begin
  FSurface := Value;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TMaterialColors.AccentOr(Role: TThemeRole): TColor;
begin
  if FAccent = clDefault then Result := RoleColor(Role) else Result := FAccent;
end;

function TMaterialColors.OnAccentOr(Role: TThemeRole): TColor;
var
  C: Integer;
begin
  if FAccent = clDefault then
  begin
    Result := RoleColor(Role);
    Exit;
  end;
  C := ColorToRGB(FAccent);
  if (C and $FF) * 299 + ((C shr 8) and $FF) * 587 + ((C shr 16) and $FF) * 114 > 150000 then Result := clBlack
  else Result := clWhite;
end;

function TMaterialColors.Container(Role: TThemeRole; Ground: TColor): TColor;
begin
  if FAccent = clDefault then Result := RoleColor(Role) else Result := Mix(FAccent, Ground, 24);
end;

function TMaterialColors.OnContainer(Role: TThemeRole): TColor;
begin
  if FAccent = clDefault then Result := RoleColor(Role) else Result := FAccent;
end;

function TMaterialColors.SurfaceOr(Default: TColor): TColor;
begin
  if FSurface = clDefault then Result := Default else Result := FSurface;
end;

function TextColor(F: TFont; Role: TThemeRole): TColor;
begin
  if F.Color = clWindowText then Result := RoleColor(Role) else Result := F.Color;
end;

{ ---- TMaterialControl ---- }

constructor TMaterialControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  {$IFNDEF ANDROID}
  { a window that draws itself: drawn off screen, no flicker }
  DoubleBuffered := True;
  {$ENDIF}
  FColors := TMaterialColors.Create;
  FColors.OnChange := ColorsChange;
end;

destructor TMaterialControl.Destroy;
begin
  FColors.Free;
  inherited Destroy;
end;

procedure TMaterialControl.SetColors(Value: TMaterialColors);
begin
  FColors.Assign(Value);
end;

procedure TMaterialControl.ColorsChange(Sender: TObject);
begin
  ColorsChanged;
end;

procedure TMaterialControl.ColorsChanged;
begin
  Redraw;
end;

procedure TMaterialControl.Redraw;
begin
  Invalidate;
end;

function TMaterialControl.Ground: TColor;
begin
  Result := GroundOf(Self);
end;

function TMaterialControl.Faded(Color: TColor; Percent: Integer): TColor;
begin
  Result := Mix(Color, GroundOf(Self), Percent);
end;

function TMaterialControl.TextColorOf(Role: TThemeRole): TColor;
begin
  Result := TextColor(Font, Role);
end;

procedure TMaterialControl.FillBox(R: TRect; Fill, Stroke: TColor; Width, Radius: Integer);
begin
  Box(Canvas, R, Fill, Stroke, Width, Radius);
end;

procedure TMaterialControl.FillShadow(R: TRect; Radius: Integer);
begin
  Shadow(Canvas, R, GroundOf(Self), Radius);
end;

procedure TMaterialControl.WriteText(X, Y: Integer; const S: string; Color: TColor);
begin
  TextAt(Canvas, X, Y, S, Color);
end;

procedure TMaterialControl.WriteTextCentred(X, Y: Integer; const S: string; Color: TColor);
begin
  TextCentred(Canvas, X, Y, S, Color);
end;

procedure TMaterialControl.DrawIcon(Icon: TMaterialIcon; X, Y, Size: Integer; Color: TColor);
begin
  DrawMaterialIcon(Canvas, Icon, X, Y, Size, Color);
end;

{$IFDEF ANDROID}
procedure TMaterialControl.UpdateView;
begin
  inherited UpdateView;
  Invalidate;
end;

function TMaterialControl.WantsTouches: Boolean;
begin
  Result := True;
end;

function TMaterialControl.NeedsClicks: Boolean;
begin
  Result := False;
end;

procedure TMaterialControl.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if Enabled and (X >= 0) and (Y >= 0) and (X < Width) and (Y < Height) then Click;
end;
{$ELSE}
procedure TMaterialControl.CMTextChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;
{$ENDIF}

{ ---- TSwitch ---- }

constructor TSwitch.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 160;
  Height := 32;
end;

procedure TSwitch.SetChecked(Value: Boolean);
begin
  if FChecked = Value then Exit;
  FChecked := Value;
  Redraw;
end;

procedure TSwitch.SetAlignment(Value: TAlignment);
begin
  FAlignment := Value;
  Redraw;
end;

procedure TSwitch.Click;
begin
  Checked := not Checked;
  inherited Click;
end;

{ the track 52 x 32 at the right (taLeftJustify) or the left, the thumb 16 across when off, 24 when on }
procedure TSwitch.Paint;
var
  C: TCanvas;
  Ground, Track, Edge, Thumb, Ink: TColor;
  L, T, X, R, TextX: Integer;
begin
  C := Canvas;
  C.Font := Font;
  Ground := GroundOf(Self);
  if FAlignment = taLeftJustify then L := Width - 52 else L := 0;
  T := (Height - 32) div 2;
  if FChecked then
  begin
    Track := Colors.AccentOr(trPrimary);
    Edge := clNone;
    Thumb := Colors.OnAccentOr(trOnPrimary);
  end
  else
  begin
    Track := Colors.SurfaceOr(RoleColor(trSurfaceContainerHighest));
    Edge := RoleColor(trOutline);
    Thumb := RoleColor(trOutline);
  end;
  Ink := TextColorOf(trOnSurface);
  if not Enabled then
  begin
    Track := Mix(Track, Ground, 38);
    if Edge <> clNone then Edge := Mix(Edge, Ground, 38);
    Thumb := Mix(Thumb, Ground, 38);
    Ink := Mix(Ink, Ground, 38);
  end;
  Box(C, Rect(L, T, L + 52, T + 32), Track, Edge, 2, 16);
  if FChecked then
  begin
    X := L + 36;
    R := 12;
  end
  else
  begin
    X := L + 16;
    R := 8;
  end;
  Box(C, Rect(X - R, T + 16 - R, X + R, T + 16 + R), Thumb, clNone, 1, R);
  if FChecked then DrawMaterialIcon(C, miCheck, X, T + 16, 16, Track);
  if Caption = '' then Exit;
  if FAlignment = taLeftJustify then TextX := 0 else TextX := 52 + 12;
  TextAt(C, TextX, Height div 2, Caption, Ink);
end;

{ ---- TSlider ---- }

constructor TSlider.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FMax := 100;
  FShowValue := True;
  Width := 200;
  Height := 48;
end;

procedure TSlider.SetMin(Value: Integer);
begin
  FMin := Value;
  if FPosition < FMin then FPosition := FMin;
  Redraw;
end;

procedure TSlider.SetMax(Value: Integer);
begin
  FMax := Value;
  if FPosition > FMax then FPosition := FMax;
  Redraw;
end;

procedure TSlider.SetPosition(Value: Integer);
begin
  if Value < FMin then Value := FMin;
  if Value > FMax then Value := FMax;
  if FPosition = Value then Exit;
  FPosition := Value;
  Redraw;
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ the thumb's middle: the track runs from 10 to Width - 10 }
function TSlider.ThumbX: Integer;
begin
  if FMax > FMin then Result := 10 + (Width - 20) * (FPosition - FMin) div (FMax - FMin) else Result := 10;
end;

{ the position under X, to a step of Frequency }
procedure TSlider.MoveTo(X: Integer);
var
  V: Integer;
begin
  if Width <= 20 then Exit;
  V := FMin + Round((X - 10) * (FMax - FMin) / (Width - 20));
  if FFrequency > 0 then V := FMin + Round((V - FMin) / FFrequency) * FFrequency;
  Position := V;
end;

procedure TSlider.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled then Exit;
  FDragging := True;
  MoveTo(X);
  Redraw;
end;

procedure TSlider.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if FDragging then MoveTo(X);
end;

procedure TSlider.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  FDragging := False;
  Redraw;
end;

{ the active track in the primary colour up to the thumb, the rest faint, the thumb a 20 px circle; while it moves the
  value in a bubble over it }
procedure TSlider.Paint;
var
  C: TCanvas;
  Ground, Active, Rest: TColor;
  Mid, X: Integer;
  S: string;
begin
  C := Canvas;
  C.Font := Font;
  Ground := GroundOf(Self);
  Mid := Height div 2;
  X := ThumbX;
  if Enabled then Active := Colors.AccentOr(trPrimary) else Active := Mix(RoleColor(trOnSurface), Ground, 38);
  Rest := Mix(Active, Ground, 24);
  Box(C, Rect(10, Mid - 2, Width - 10, Mid + 2), Rest, clNone, 1, 2);
  Box(C, Rect(10, Mid - 2, X, Mid + 2), Active, clNone, 1, 2);
  Box(C, Rect(X - 10, Mid - 10, X + 10, Mid + 10), Active, clNone, 1, 10);
  if not (FDragging and FShowValue) then Exit;
  S := IntToStr(FPosition);
  C.Font.Size := Font.Size * 3 div 4 + 1;
  Box(C, Rect(X - 14, Mid - 44, X + 14, Mid - 16), Active, clNone, 1, 14);
  TextCentred(C, X, Mid - 30, S, Colors.OnAccentOr(trOnPrimary));
end;

{ ---- TTextField ---- }

constructor TTextField.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FEdit := TEdit.Create(Self);
  FEdit.BorderStyle := bsNone;
  {$IFNDEF ANDROID}
  FEdit.ParentColor := True;
  {$ENDIF}
  FEdit.OnEnter := EditEnter;
  FEdit.OnExit := EditExit;
  FEdit.OnChange := EditChange;
  FEdit.Parent := Self;
  SetBounds(Left, Top, 220, 56);
end;

{ the floating label's height: three quarters of the font's line }
function TTextField.LabelHeight: Integer;
begin
  Result := (-Font.Height * 3 div 4) + 4;
  if Result < 8 then Result := 8;
end;

procedure TTextField.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  inherited SetBounds(ALeft, ATop, AWidth, AHeight);
  PlaceEdit;
end;

{ the edit in the frame under the floating label's line. A Windows edit paints its ground over the label that lies in
  its place while it does not float: there it has no width until it floats, and still takes the focus }
procedure TTextField.PlaceEdit;
var
  Top0, H, W: Integer;
begin
  if FEdit = nil then Exit;
  Top0 := LabelHeight div 2;
  H := -Font.Height + 8;
  W := Width - 32;
  { ANDROID}
  if (Caption <> '') and not Floating then W := 0;
  {}
  FEdit.SetBounds(16, Top0 + (Height - Top0 - H) div 2, W, H);
end;

{$IFNDEF ANDROID}
procedure TTextField.CMTextChanged(var Message: TMessage);
begin
  inherited;
  PlaceEdit;
end;
{$ENDIF}

function TTextField.GetText: string;
begin
  Result := FEdit.Text;
end;

procedure TTextField.SetText(const Value: string);
begin
  FEdit.Text := Value;
  PlaceEdit;
  Redraw;
end;

procedure TTextField.EditEnter(Sender: TObject);
begin
  FFocused := True;
  PlaceEdit;
  Redraw;
end;

procedure TTextField.EditExit(Sender: TObject);
begin
  FFocused := False;
  PlaceEdit;
  Redraw;
end;

procedure TTextField.EditChange(Sender: TObject);
begin
  Redraw;
  if Assigned(FOnChange) then FOnChange(Self);
end;

function TTextField.Floating: Boolean;
begin
  Result := FFocused or (FEdit.Text <> '');
end;

procedure TTextField.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if Enabled and FEdit.CanFocus then FEdit.SetFocus;
end;

{ the frame from the floating label's middle down, 4 px corners, 2 px of the primary colour while focused; the label in
  it, or small on the frame's top with the frame cut behind it }
procedure TTextField.Paint;
var
  C: TCanvas;
  Ground, Edge, Ink: TColor;
  Top0, W: Integer;
begin
  C := Canvas;
  C.Font := Font;
  Ground := Colors.SurfaceOr(GroundOf(Self));
  C.Brush.Style := bsSolid;
  C.Brush.Color := Ground;
  C.FillRect(Rect(0, 0, Width, Height));
  Top0 := LabelHeight div 2;
  if not Enabled then
  begin
    Edge := Mix(RoleColor(trOnSurface), Ground, 12);
    Ink := Mix(RoleColor(trOnSurface), Ground, 38);
    Box(C, Rect(0, Top0, Width, Height), clNone, Edge, 1, 4);
  end
  else if FFocused then
  begin
    Edge := Colors.AccentOr(trPrimary);
    Ink := Edge;
    Box(C, Rect(1, Top0 + 1, Width - 1, Height - 1), clNone, Edge, 2, 4);
  end
  else
  begin
    Edge := RoleColor(trOutline);
    Ink := TextColorOf(trOnSurfaceVariant);
    Box(C, Rect(0, Top0, Width, Height), clNone, Edge, 1, 4);
  end;
  if Caption = '' then Exit;
  if Floating then
  begin
    C.Font.Size := Font.Size * 3 div 4 + 1;
    W := C.TextWidth(Caption);
    C.Brush.Style := bsSolid;
    C.Brush.Color := Ground;
    C.FillRect(Rect(12, 0, 16 + W + 4, Top0 + 3));
    TextAt(C, 16, Top0, Caption, Ink);
  end
  else
    TextAt(C, 16, FEdit.Top + FEdit.Height div 2, Caption, Ink);
end;

{ ---- TCard ---- }

constructor TCard.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  {$IFNDEF ANDROID}
  ControlStyle := ControlStyle + [csAcceptsControls];
  {$ENDIF}
  Width := 240;
  Height := 140;
end;

procedure TCard.SetKind(Value: TCardKind);
begin
  FKind := Value;
  Redraw;
end;

{ 12 px corners: elevated on the low surface with a shadow, filled on the highest, outlined on the surface }
procedure TCard.Paint;
var
  C: TCanvas;
  Ground: TColor;
  R: TRect;
begin
  C := Canvas;
  Ground := GroundOf(Self);
  C.Brush.Style := bsSolid;
  C.Brush.Color := Ground;
  C.FillRect(Rect(0, 0, Width, Height));
  case FKind of
    ckElevated:
      begin
        R := Rect(0, 0, Width, Height - 2);
        Shadow(C, R, Ground, 12);
        Box(C, R, Colors.SurfaceOr(RoleColor(trSurfaceContainerLow)), clNone, 1, 12);
      end;
    ckFilled: Box(C, Rect(0, 0, Width, Height), Colors.SurfaceOr(RoleColor(trSurfaceContainerHighest)), clNone, 1, 12);
  else
    Box(C, Rect(0, 0, Width, Height), Colors.SurfaceOr(RoleColor(trSurface)), RoleColor(trOutlineVariant), 1, 12);
  end;
end;

{ ---- TChip ---- }

constructor TChip.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  Width := 120;
  Height := 32;
end;

procedure TChip.SetKind(Value: TChipKind);
begin
  FKind := Value;
  Redraw;
end;

procedure TChip.SetChecked(Value: Boolean);
begin
  FChecked := Value;
  Redraw;
end;

procedure TChip.SetIcon(Value: TMaterialIcon);
begin
  FIcon := Value;
  Redraw;
end;

procedure TChip.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FDownX := X;
end;

{ a tap: an input chip's x removes it (OnRemove), a filter chip turns; then OnClick }
procedure TChip.Click;
begin
  if (FKind = chInput) and (FDownX >= Width - 30) then
  begin
    if Assigned(FOnRemove) then FOnRemove(Self);
    Exit;
  end;
  if FKind = chFilter then Checked := not Checked;
  inherited Click;
end;

procedure TChip.Paint;
var
  C: TCanvas;
  T: Integer;
begin
  C := Canvas;
  C.Font := Font;
  T := (Height - 32) div 2;
  if T < 0 then T := 0;
  DrawChip(C, Rect(0, T, Width, T + 32), Caption, FKind, FChecked, FIcon, Enabled, GroundOf(Self), Colors, Font);
end;

{ ---- TChipGroup ---- }

constructor TChipGroup.Create(AOwner: TComponent);
var
  L: TStringList;
begin
  inherited Create(AOwner);
  L := TStringList.Create;
  L.OnChange := ItemsChanged;
  FItems := L;
  Width := 280;
  Height := 80;
end;

destructor TChipGroup.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TChipGroup.SetItems(Value: TStrings);
begin
  FItems.Assign(Value);
end;

procedure TChipGroup.ItemsChanged(Sender: TObject);
begin
  SetLength(FChecks, 0);
  SetLength(FChecks, FItems.Count);
  Redraw;
end;

function TChipGroup.GetChecked(Index: Integer): Boolean;
begin
  Result := (Index >= 0) and (Index < Length(FChecks)) and FChecks[Index];
end;

procedure TChipGroup.SetChecked(Index: Integer; Value: Boolean);
var
  I: Integer;
begin
  if (Index < 0) or (Index >= Length(FChecks)) then Exit;
  if Value and not FMultiSelect then
    for I := 0 to Length(FChecks) - 1 do FChecks[I] := False;
  FChecks[Index] := Value;
  Redraw;
end;

{ the first item checked (-1: none) }
function TChipGroup.GetItemIndex: Integer;
var
  I: Integer;
begin
  Result := -1;
  for I := 0 to Length(FChecks) - 1 do
    if FChecks[I] then
    begin
      Result := I;
      Exit;
    end;
end;

procedure TChipGroup.SetItemIndex(Value: Integer);
var
  I: Integer;
begin
  for I := 0 to Length(FChecks) - 1 do FChecks[I] := I = Value;
  Redraw;
end;

{ the chips in rows from the left, 8 px apart, a row 40 px below the last }
procedure TChipGroup.Paint;
var
  C: TCanvas;
  I, X, Y, W: Integer;
  Ground: TColor;
begin
  C := Canvas;
  C.Font := Font;
  Ground := GroundOf(Self);
  SetLength(FRects, FItems.Count);
  X := 0;
  Y := 0;
  for I := 0 to FItems.Count - 1 do
  begin
    W := ChipWidth(C, FItems[I], chFilter, GetChecked(I), miNone);
    if (X > 0) and (X + W > Width) then
    begin
      X := 0;
      Inc(Y, 40);
    end;
    FRects[I] := Rect(X, Y, X + W, Y + 32);
    DrawChip(C, FRects[I], FItems[I], chFilter, GetChecked(I), miNone, Enabled, Ground, Colors, Font);
    Inc(X, W + 8);
  end;
end;

procedure TChipGroup.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled then Exit;
  for I := 0 to Length(FRects) - 1 do
    if (X >= FRects[I].Left) and (X < FRects[I].Right) and (Y >= FRects[I].Top) and (Y < FRects[I].Bottom) then
    begin
      SetChecked(I, not GetChecked(I) or not FMultiSelect);
      if Assigned(FOnChange) then FOnChange(Self);
      Exit;
    end;
end;

{ ---- TFloatingActionButton ---- }

constructor TFloatingActionButton.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FIcon := miAdd;
  FImageIndex := -1;
  Width := 56;
  Height := 56;
end;

procedure TFloatingActionButton.SetIcon(Value: TMaterialIcon);
begin
  FIcon := Value;
  Redraw;
end;

procedure TFloatingActionButton.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
  Redraw;
end;

procedure TFloatingActionButton.SetImageIndex(Value: Integer);
begin
  FImageIndex := Value;
  Redraw;
end;

{$IFNDEF ANDROID}
procedure TFloatingActionButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then FImages := nil;
end;
{$ENDIF}

{ the primary container's square with corners of 16 px at 56 (in proportion to its size), a shadow under it; the
  icon in the middle, or at the left of the caption }
procedure TFloatingActionButton.Paint;
var
  C: TCanvas;
  Ground, Fill, Ink: TColor;
  R: TRect;
  Radius, S, IconX, Mid: Integer;
begin
  C := Canvas;
  C.Font := Font;
  Ground := GroundOf(Self);
  S := Height;
  if Width < S then S := Width;
  Radius := S * 16 div 56;
  R := Rect(0, 0, Width, Height - 2);
  Fill := Colors.SurfaceOr(Colors.Container(trPrimaryContainer, Ground));
  Ink := Colors.OnContainer(trOnPrimaryContainer);
  if not Enabled then
  begin
    Fill := Mix(RoleColor(trOnSurface), Ground, 12);
    Ink := Mix(RoleColor(trOnSurface), Ground, 38);
  end
  else Shadow(C, R, Ground, Radius);
  Box(C, R, Fill, clNone, 1, Radius);
  Mid := (R.Top + R.Bottom) div 2;
  if Caption = '' then
    DrawItemPicture(C, FImages, FImageIndex, FIcon, Width div 2, Mid, Ink, Enabled)
  else
  begin
    IconX := 16 + 12;
    DrawItemPicture(C, FImages, FImageIndex, FIcon, IconX, Mid, Ink, Enabled);
    TextAt(C, IconX + 12 + 8, Mid, Caption, Ink);
  end;
end;

{ ---- TCircularProgress ---- }

constructor TCircularProgress.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FMax := 100;
  Width := 48;
  Height := 48;
end;

procedure TCircularProgress.SetPosition(Value: Integer);
begin
  if Value < 0 then Value := 0;
  if Value > FMax then Value := FMax;
  FPosition := Value;
  Redraw;
end;

procedure TCircularProgress.SetMax(Value: Integer);
begin
  if Value < 1 then Value := 1;
  FMax := Value;
  Redraw;
end;

procedure TCircularProgress.SetIndeterminate(Value: Boolean);
begin
  FIndeterminate := Value;
  if Value and (FTimer = nil) and not (csDesigning in ComponentState) then
  begin
    FTimer := TTimer.Create(Self);
    FTimer.Interval := 40;
    FTimer.OnTimer := Tick;
  end;
  if FTimer <> nil then FTimer.Enabled := Value;
  Redraw;
end;

procedure TCircularProgress.Tick(Sender: TObject);
begin
  FTurn := (FTurn + 12) mod 360;
  Redraw;
end;

{ a ring 4 px wide in the faint colour, the arc of the position in the primary colour from 12 o'clock clockwise; turning,
  a quarter of it at the angle of the turn }
procedure TCircularProgress.Paint;
var
  C: TCanvas;
  Ground, Active: TColor;
  L, T, S, Mid, Rx, Sweep, Start: Integer;
  A0, A1: Double;
begin
  C := Canvas;
  Ground := GroundOf(Self);
  S := Width;
  if Height < S then S := Height;
  L := (Width - S) div 2 + 2;
  T := (Height - S) div 2 + 2;
  S := S - 4;
  Mid := S div 2;
  Rx := Mid;
  Active := Colors.AccentOr(trPrimary);
  if not Enabled then Active := Mix(RoleColor(trOnSurface), Ground, 38);
  C.Brush.Style := bsClear;
  C.Pen.Style := psSolid;
  C.Pen.Width := 4;
  C.Pen.Color := Mix(Active, Ground, 24);
  if not FIndeterminate then C.Ellipse(L, T, L + S, T + S);
  if FIndeterminate then
  begin
    Sweep := 270;
    Start := FTurn;
  end
  else
  begin
    Sweep := 360 * FPosition div FMax;
    Start := 0;
  end;
  if Sweep <= 0 then Exit;
  C.Pen.Color := Active;
  if Sweep >= 360 then
  begin
    C.Ellipse(L, T, L + S, T + S);
    Exit;
  end;
  { Arc runs counter-clockwise from its first point to its second: from the end of the sweep back to its start, both
    measured clockwise from 12 o'clock }
  A0 := (Start + Sweep) * Pi / 180;
  A1 := Start * Pi / 180;
  C.Arc(L, T, L + S, T + S, L + Mid + Round(Rx * Sin(A0)), T + Mid - Round(Rx * Cos(A0)),
    L + Mid + Round(Rx * Sin(A1)), T + Mid - Round(Rx * Cos(A1)));
end;

{ ---- TNavigationItem, TNavigationItems ---- }

constructor TNavigationItem.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FImageIndex := -1;
end;

procedure TNavigationItem.SetCaption(const Value: string);
begin
  FCaption := Value;
  Changed(False);
end;

procedure TNavigationItem.SetIcon(Value: TMaterialIcon);
begin
  FIcon := Value;
  Changed(False);
end;

procedure TNavigationItem.SetImageIndex(Value: Integer);
begin
  FImageIndex := Value;
  Changed(False);
end;

constructor TNavigationItems.Create(AOwner: TPersistent);
begin
  CreateOf(AOwner, TNavigationItem);
end;

constructor TNavigationItems.CreateOf(AOwner: TPersistent; ItemClass: TCollectionItemClass);
begin
  inherited Create(ItemClass);
  FOwner := AOwner;
end;

function TNavigationItems.GetItem(Index: Integer): TNavigationItem;
begin
  Result := TNavigationItem(inherited GetItem(Index));
end;

function TNavigationItems.Add: TNavigationItem;
begin
  Result := TNavigationItem(inherited Add);
end;

procedure TNavigationItems.Update(Item: TCollectionItem);
begin
  if FOwner is TControl then TControl(FOwner).Invalidate;
end;

{$IFNDEF ANDROID}
function TNavigationItems.GetOwner: TPersistent;
begin
  Result := FOwner;
end;
{$ENDIF}

{ ---- TMaterialPager ---- }

procedure TMaterialPager.SetIndex(Value: Integer);
begin
  FIndex := Value;
  if (FPageControl <> nil) and (Value >= 0) and (Value < FPageControl.PageCount) then
    FPageControl.ActivePageIndex := Value;
  Redraw;
end;

procedure TMaterialPager.SetPageControl(Value: TPageControl);
begin
  FPageControl := Value;
  Follow(Self, Value);
end;

{$IFNDEF ANDROID}
procedure TMaterialPager.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FPageControl) then FPageControl := nil;
end;
{$ENDIF}

{ the column under X: its item chosen }
procedure TMaterialPager.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);
  if not Enabled or (ItemCount = 0) or (Width <= 0) then Exit;
  I := X * ItemCount div Width;
  if (I < 0) or (I >= ItemCount) or (I = FIndex) then Exit;
  SetIndex(I);
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ ---- TBottomNavigation ---- }

constructor TBottomNavigation.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TNavigationItems.Create(Self);
  Align := alBottom;
  Height := 80;
  Width := 360;
end;

destructor TBottomNavigation.Destroy;
begin
  FItems.Free;
  inherited Destroy;
end;

procedure TBottomNavigation.SetItems(Value: TNavigationItems);
begin
  FItems.Assign(Value);
end;

procedure TBottomNavigation.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
  Redraw;
end;

function TBottomNavigation.ItemCount: Integer;
begin
  Result := FItems.Count;
end;

{$IFNDEF ANDROID}
procedure TBottomNavigation.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then FImages := nil;
end;
{$ENDIF}

{ the surface container's colour; the items in equal columns, the chosen one's icon on a 64 x 32 pill of the secondary
  container's colour, the texts under the icons }
procedure TBottomNavigation.Paint;
var
  C: TCanvas;
  I, W, X: Integer;
  Ink, Fill: TColor;
  It: TNavigationItem;
begin
  C := Canvas;
  C.Font := Font;
  Fill := Colors.SurfaceOr(RoleColor(trSurfaceContainer));
  C.Brush.Style := bsSolid;
  C.Brush.Color := Fill;
  C.FillRect(Rect(0, 0, Width, Height));
  if FItems.Count = 0 then Exit;
  W := Width div FItems.Count;
  for I := 0 to FItems.Count - 1 do
  begin
    It := FItems[I];
    X := I * W + W div 2;
    if I = FIndex then
    begin
      Box(C, Rect(X - 32, 12, X + 32, 44), Colors.Container(trSecondaryContainer, Fill), clNone, 1, 16);
      Ink := Colors.OnContainer(trOnSecondaryContainer);
    end
    else Ink := TextColorOf(trOnSurfaceVariant);
    DrawItemPicture(C, FImages, It.ImageIndex, It.Icon, X, 28, Ink, Enabled);
    if I = FIndex then Ink := TextColorOf(trOnSurface);
    TextCentred(C, X, 60, It.Caption, Ink);
  end;
end;


{ ---- TTabBar ---- }

constructor TTabBar.Create(AOwner: TComponent);
var
  L: TStringList;
begin
  inherited Create(AOwner);
  L := TStringList.Create;
  L.OnChange := TabsChanged;
  FTabs := L;
  Width := 360;
  Height := 48;
end;

destructor TTabBar.Destroy;
begin
  FTabs.Free;
  inherited Destroy;
end;

procedure TTabBar.SetTabs(Value: TStrings);
begin
  FTabs.Assign(Value);
end;

procedure TTabBar.TabsChanged(Sender: TObject);
begin
  Redraw;
end;

function TTabBar.ItemCount: Integer;
begin
  Result := FTabs.Count;
end;

{ the tabs' texts in equal columns, the chosen one's in the primary colour over a 3 px indicator as wide as its text;
  a line of the outline variant along the bottom }
procedure TTabBar.Paint;
var
  C: TCanvas;
  I, W, X, TW: Integer;
  Ink, Fill: TColor;
begin
  C := Canvas;
  C.Font := Font;
  Fill := Colors.SurfaceOr(RoleColor(trSurface));
  C.Brush.Style := bsSolid;
  C.Brush.Color := Fill;
  C.FillRect(Rect(0, 0, Width, Height));
  C.Brush.Color := RoleColor(trOutlineVariant);
  C.FillRect(Rect(0, Height - 1, Width, Height));
  if FTabs.Count = 0 then Exit;
  W := Width div FTabs.Count;
  for I := 0 to FTabs.Count - 1 do
  begin
    X := I * W + W div 2;
    if I = FIndex then Ink := Colors.AccentOr(trPrimary) else Ink := TextColorOf(trOnSurfaceVariant);
    if not Enabled then Ink := Mix(RoleColor(trOnSurface), Fill, 38);
    TextCentred(C, X, Height div 2, FTabs[I], Ink);
    if I = FIndex then
    begin
      TW := C.TextWidth(FTabs[I]);
      Box(C, Rect(X - TW div 2, Height - 3, X + TW div 2, Height + 3), Ink, clNone, 1, 3);
    end;
  end;
end;


{ ---- TSnackbar ---- }

{ the inverse surface's bar inside 8 px of margin, 4 px corners, the text in its colour, the action at the right in the
  inverse primary }
procedure TSnackbarView.Paint;
var
  C: TCanvas;
  R: TRect;
  Mid, W: Integer;
begin
  C := Canvas;
  C.Font := Font;
  C.Brush.Style := bsSolid;
  C.Brush.Color := GroundOf(Self);
  C.FillRect(Rect(0, 0, Width, Height));
  R := Rect(8, 8, Width - 8, Height - 8);
  Box(C, R, FBar.Colors.SurfaceOr(RoleColor(trInverseSurface)), clNone, 1, 4);
  Mid := (R.Top + R.Bottom) div 2;
  TextAt(C, R.Left + 16, Mid, FBar.FText, TextColorOf(trInverseOnSurface));
  FActionLeft := R.Right;
  if FBar.FActionCaption = '' then Exit;
  W := C.TextWidth(FBar.FActionCaption);
  FActionLeft := R.Right - 16 - W;
  TextAt(C, FActionLeft, Mid, FBar.FActionCaption, FBar.Colors.AccentOr(trInversePrimary));
end;

procedure TSnackbarView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  if (FBar.FActionCaption <> '') and (X >= FActionLeft - 16) then FBar.DoAction;
end;

constructor TSnackbar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDuration := 4000;
end;

destructor TSnackbar.Destroy;
begin
  Hide;
  inherited Destroy;
end;

procedure TSnackbar.ShowText(const AText: string);
begin
  FText := AText;
  Show;
end;

{ the bar aligned to the bottom of the form that owns the snackbar - on Android it stays at the window's bottom while
  the form scrolls -, gone after Duration }
procedure TSnackbar.Show;
begin
  if not (Owner is TWinControl) then Exit;
  if FView = nil then
  begin
    FView := TSnackbarView.Create(Self);
    FView.FBar := Self;
    FView.Height := 64;
    { the parent first: a control is placed by its Align when that is set with a parent }
    FView.Parent := TWinControl(Owner);
    FView.Align := alBottom;
    RaiseView(FView, 12);
  end;
  FView.Invalidate;
  {$IFNDEF ANDROID}
  FView.BringToFront;
  {$ENDIF}
  if FTimer = nil then
  begin
    FTimer := TTimer.Create(Self);
    FTimer.OnTimer := Expired;
  end;
  FTimer.Enabled := False;
  FTimer.Interval := FDuration;
  FTimer.Enabled := FDuration > 0;
end;

procedure TSnackbar.Hide;
begin
  if FTimer <> nil then FTimer.Enabled := False;
  if FView = nil then Exit;
  FView.Parent := nil;
  FView.Free;
  FView := nil;
end;

procedure TSnackbar.Expired(Sender: TObject);
begin
  Hide;
end;

procedure TSnackbar.DoAction;
begin
  Hide;
  if Assigned(FOnAction) then FOnAction(Self);
end;

function TSnackbar.Showing: Boolean;
begin
  Result := FView <> nil;
end;

{ ---- the top app bar's and the drawer's hooks into Forms and System ---- }

{$IFDEF ANDROID}
const
  { the actions' item ids in the options menu: ActionIds + the action's index }
  ActionIds = $7D000000;

type
  { an app bar's icon: a TMaterialIcon or an image of the bar's Images, in Accent, Size pixels square }
  TAppBarIcon = class(TMarkDrawable)
  public
    Icon: TMaterialIcon;
    Images: TCustomImageList;
    ImageIndex: Integer;
    procedure draw(Canvas: JCanvas); override;
  end;

  { the options menu's items of the shown form's app bar, after a main menu's (System's AppBarMenuHook) }
  TAppBarMenu = class(TOptionsMenuHook)
  public
    Added: Integer;           // the actions put into the menu last time, taken out first
    function Prepare(Menu: JObject): Boolean; override;
    function Chosen(Item: JObject): Boolean; override;
  end;


procedure TAppBarIcon.draw(Canvas: JCanvas);
var
  R: JRect;
  C: TCanvas;
begin
  R := getBounds;
  C := TCanvas.Create;
  try
    Canvas.save;
    Canvas.translate(R.left, R.top);
    C.BeginPaint(Canvas, (R.right - R.left) / 24, 24, 24);
    DrawItemPicture(C, Images, ImageIndex, Icon, 12, 12, ArgbToColor(Accent), True);
    C.EndPaint;
    Canvas.restore;
  finally
    C.Free;
  end;
end;

{ F's app bar: the first made with F as its owner }
function FindAppBar(F: TObject): TAppBar;
begin
  Result := TAppBar(FindMaterial(F, TAppBar));
end;

{ Forms' BackHook: F's open drawer closed }
function DrawerBack(F: TCustomForm): Boolean;
var
  D: TNavigationDrawer;
begin
  D := TNavigationDrawer(FindMaterial(F, TNavigationDrawer));
  Result := (D <> nil) and D.Opened;
  if Result then D.Close;
end;

var
  { a touch at the left edge of the shown form, whose drawer it may pull out: the drawer (nil: none), whether the
    touch has moved it, where it began }
  EdgeDrawer: TNavigationDrawer;
  EdgeTaken: Boolean;
  EdgeX, EdgeY: Integer;

{ System's TouchEventHook: a touch that begins within 20 dp of the shown form's left edge and moves right more than it
  moves down pulls its drawer out (SwipeOpen) - the views that had the touch get it cancelled -, the drawer then
  following it until it is let go }
function EdgeTouch(E: JObject): Boolean;
var
  M: JMotionEvent;
  F: TCustomForm;
  Loc: TIntegerDynArray;
  X, Y: Integer;
begin
  Result := False;
  M := JMotionEvent(E);
  F := AppBarForm;
  if M.getActionMasked = 0 then
  begin
    EdgeDrawer := nil;
    EdgeTaken := False;
    if (F = nil) or (F.View = nil) then Exit;
    EdgeDrawer := TNavigationDrawer(FindMaterial(F, TNavigationDrawer));
    if (EdgeDrawer = nil) or not EdgeDrawer.FSwipeOpen or EdgeDrawer.Opened then
    begin
      EdgeDrawer := nil;
      Exit;
    end;
  end;
  if (EdgeDrawer = nil) or (F = nil) or (F.View = nil) then Exit;
  SetLength(Loc, 2);
  F.View.getLocationOnScreen(Loc);
  X := Round((M.getRawX - Loc[0]) / F.Scale);
  Y := Round((M.getRawY - Loc[1]) / F.Scale);
  case M.getActionMasked of
    0:
      begin
        if X >= 20 then EdgeDrawer := nil;
        EdgeX := X;
        EdgeY := Y;
      end;
    2:
      if EdgeTaken then
      begin
        EdgeDrawer.DragMove(X);
        Result := True;
      end
      else if (X - EdgeX >= 8) and (X - EdgeX > Abs(Y - EdgeY)) then
      begin
        EdgeTaken := True;
        EdgeDrawer.Open;
        EdgeDrawer.SetOffset(-EdgeDrawer.FSheet.Width);
        EdgeDrawer.DragStart(EdgeX);
        EdgeDrawer.DragMove(X);
        { this move a cancel for the views that had the touch }
        M.setAction(3);
      end;
    1, 3:
      begin
        if EdgeTaken then
        begin
          EdgeDrawer.DragEnd;
          Result := True;
        end;
        EdgeDrawer := nil;
        EdgeTaken := False;
      end;
  end;
end;

{ an icon of the app bar in Ink, 24 dp }
function BarIcon(Bar: TAppBar; Icon: TMaterialIcon; ImageIndex, Ink: Integer): TAppBarIcon;
begin
  Result := TAppBarIcon.Create;
  Result.Icon := Icon;
  Result.Images := Bar.FImages;
  Result.ImageIndex := ImageIndex;
  Result.Accent := Ink;
  Result.Size := Round(24 * AndroidActivity.getResources.getDisplayMetrics.density);
end;

{ Forms' AppBarQuery: F's own look of the bar - title, subtitle, navigation icon, colours, shadow, style }
procedure QueryAppBar(F: TCustomForm; var Look: TAppBarLook);
var
  B: TAppBar;
begin
  B := FindAppBar(F);
  if B = nil then Exit;
  if B.FTitle <> '' then Look.Title := B.FTitle;
  if B.FSubtitle <> '' then Look.Subtitle := B.FSubtitle;
  case B.FNavigation of
    anNone: Look.Up := False;
    anBack, anMenu: Look.Up := True;
  end;
  if B.Colors.Surface <> clDefault then
  begin
    Look.Kind := 2;
    Look.Color := B.Colors.Surface;
  end;
  if B.Colors.Accent <> clDefault then Look.TitleColor := B.Colors.Accent;
  if B.FElevation >= 0 then Look.Elevation := B.FElevation;
  case B.FStyle of
    asSmall: Look.Centred := False;
    asCenterAligned: Look.Centred := True;
  end;
end;

{ Forms' AppBarNavIcon: the menu icon of F's bar (anMenu) in Ink }
function NavIconOf(F: TCustomForm; Ink: Integer): JDrawable;
var
  B: TAppBar;
begin
  Result := nil;
  B := FindAppBar(F);
  if (B <> nil) and (B.FNavigation = anMenu) then Result := BarIcon(B, miMenu, -1, Ink);
end;

{ Forms' AppBarNavigate: F's navigation icon tapped - taken when it opens a drawer or has OnNavigate }
function NavigateAppBar(F: TCustomForm): Boolean;
var
  B: TAppBar;
begin
  B := FindAppBar(F);
  Result := (B <> nil) and ((B.FNavigation = anMenu) or Assigned(B.FOnNavigate));
  if Result then B.Navigate;
end;

function TAppBarMenu.Prepare(Menu: JObject): Boolean;
const
  Shows: array[TShowAsAction] of Integer = (1, 2, 0);
var
  B: TAppBar;
  A: TAppBarAction;
  M: JMenuItem;
  I, Ink: Integer;
  HasInk: Boolean;
  Look: TAppBarLook;
begin
  Result := False;
  for I := 0 to Added - 1 do JMenu(Menu).removeItem(ActionIds + I);
  Added := 0;
  B := FindAppBar(AppBarForm);
  if B = nil then Exit;
  GetAppBarLook(AppBarForm, Look);
  Ink := AppBarInk(Look, HasInk);
  for I := 0 to B.FActions.Count - 1 do
  begin
    A := B.FActions[I];
    if not A.FVisible then Continue;
    M := JMenu(Menu).add(0, ActionIds + I, I, A.Caption);
    M.setShowAsAction(Shows[A.FShowAs]);
    M.setEnabled(A.FEnabled);
    if (A.Icon <> miNone) or ((B.FImages <> nil) and (A.ImageIndex >= 0)) then
      M.setIcon(BarIcon(B, A.Icon, A.ImageIndex, Ink));
    Result := True;
  end;
  Added := B.FActions.Count;
end;

function TAppBarMenu.Chosen(Item: JObject): Boolean;
var
  B: TAppBar;
  Id: Integer;
begin
  Result := False;
  B := FindAppBar(AppBarForm);
  Id := JMenuItem(Item).getItemId - ActionIds;
  if (B = nil) or (Id < 0) or (Id >= B.FActions.Count) then Exit;
  Result := True;
  B.ActionClick(B.FActions[Id]);
end;
{$ENDIF}

{ ---- TNavigationDrawer ---- }

{ the low surface's sheet, its right corners round; Header at its top, then the items, 56 px each, the chosen one on a
  pill of the secondary container's colour }
procedure TDrawerSheet.Paint;
var
  C: TCanvas;
  I, Y: Integer;
  Ink, Sheet: TColor;
  It: TNavigationItem;
begin
  C := Canvas;
  C.Font := Font;
  C.Brush.Style := bsSolid;
  C.Brush.Color := GroundOf(Self);
  C.FillRect(Rect(0, 0, Width, Height));
  Sheet := FDrawer.Colors.SurfaceOr(RoleColor(trSurfaceContainerLow));
  Box(C, Rect(-20, 0, Width, Height), Sheet, clNone, 1, 16);
  C.Font.Size := Font.Size + 2;
  TextAt(C, 28, 36, FDrawer.FHeader, TextColorOf(trOnSurfaceVariant));
  C.Font := Font;
  for I := 0 to FDrawer.FItems.Count - 1 do
  begin
    It := FDrawer.FItems[I];
    Y := 72 + I * 56;
    if I = FDrawer.FItemIndex then
    begin
      Box(C, Rect(12, Y, Width - 12, Y + 56), FDrawer.Colors.Container(trSecondaryContainer, Sheet), clNone, 1, 28);
      Ink := FDrawer.Colors.OnContainer(trOnSecondaryContainer);
    end
    else Ink := TextColorOf(trOnSurfaceVariant);
    DrawItemPicture(C, FDrawer.FImages, It.ImageIndex, It.Icon, 40, Y + 28, Ink, True);
    TextAt(C, 68, Y + 28, It.Caption, Ink);
  end;
end;

function TDrawerPart.FormX(X: Integer): Integer;
begin
  Result := X;
end;

procedure TDrawerPart.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FDrawer.DragStart(FormX(X));
end;

procedure TDrawerPart.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  if ssLeft in Shift then FDrawer.DragMove(FormX(X));
end;

procedure TDrawerPart.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseUp(Button, Shift, X, Y);
  if not FDrawer.DragEnd then Tapped(X, Y);
end;

{ the sheet moved by FOffset: its pixels from the form's left edge }
function TDrawerSheet.FormX(X: Integer): Integer;
begin
  Result := X + FDrawer.FOffset;
end;

procedure TDrawerSheet.Tapped(X, Y: Integer);
var
  I: Integer;
begin
  if Y < 72 then Exit;
  I := (Y - 72) div 56;
  if (I >= 0) and (I < FDrawer.FItems.Count) then FDrawer.Choose(I);
end;

procedure TDrawerScrim.Tapped(X, Y: Integer);
begin
  FDrawer.Close;
end;

{$IFDEF ANDROID}
{ Material's scrim: the form under it dimmed by a black of 32 % }
procedure TDrawerScrim.UpdateView;
begin
  inherited UpdateView;
  if View <> nil then View.setBackgroundColor($52000000);
end;
{$ENDIF}

constructor TNavigationDrawer.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FItems := TNavigationItems.Create(Self);
  FSwipeOpen := True;
  {$IFDEF ANDROID}
  if not Assigned(BackHook) then
  begin
    BackHook := DrawerBack;
    TouchEventHook := EdgeTouch;
  end;
  {$ENDIF}
  ReserveEdge;
end;

procedure TNavigationDrawer.SetSwipeOpen(Value: Boolean);
begin
  FSwipeOpen := Value;
  ReserveEdge;
end;

procedure TNavigationDrawer.ReserveEdge;
{$IFDEF ANDROID}
var
  L: JArrayList;
  F: TControl;
  Density: Single;
  Mid: Integer;
{$ENDIF}
begin
  {$IFDEF ANDROID}
  if (AndroidSdkLevel < 29) or not (Owner is TControl) then Exit;
  F := TControl(Owner);
  if F.View = nil then Exit;
  L := JArrayList.Create;
  if FSwipeOpen then
  begin
    Density := AndroidActivity.getResources.getDisplayMetrics.density;
    Mid := AndroidActivity.getResources.getDisplayMetrics.heightPixels div 2;
    L.add(JRect.Create(0, Mid - Round(100 * Density), Round(20 * Density), Mid + Round(100 * Density)));
  end;
  F.View.setSystemGestureExclusionRects(L);
  {$ENDIF}
end;

destructor TNavigationDrawer.Destroy;
begin
  {$IFDEF ANDROID}
  if EdgeDrawer = Self then EdgeDrawer := nil;
  {$ENDIF}
  Close;
  FItems.Free;
  inherited Destroy;
end;

procedure TNavigationDrawer.SetItems(Value: TNavigationItems);
begin
  FItems.Assign(Value);
end;

procedure TNavigationDrawer.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
end;

{$IFNDEF ANDROID}
procedure TNavigationDrawer.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if (Operation = opRemove) and (AComponent = FImages) then FImages := nil;
end;
{$ENDIF}

{ the scrim over the form's client area, the sheet at its left - 300 px, at most 85 % of the form's width - over it; on
  Windows no scrim: a window cannot be seen through }
procedure TNavigationDrawer.Open;
var
  F: TWinControl;
  W, H: Integer;
begin
  if (FSheet <> nil) or not (Owner is TWinControl) then Exit;
  F := TWinControl(Owner);
  {$IFDEF ANDROID}
  W := F.ClientW;
  H := F.ClientH;
  {$ELSE}
  W := F.ClientWidth;
  H := F.ClientHeight;
  {$ENDIF}
  {$IFDEF ANDROID}
  FScrim := TDrawerScrim.Create(Self);
  FScrim.FDrawer := Self;
  FScrim.SetBounds(0, 0, W, H);
  FScrim.Parent := F;
  RaiseView(FScrim, 16);
  {$ENDIF}
  FSheet := TDrawerSheet.Create(Self);
  FSheet.FDrawer := Self;
  if W * 85 div 100 < 300 then FSheet.SetBounds(0, 0, W * 85 div 100, H) else FSheet.SetBounds(0, 0, 300, H);
  FSheet.Parent := F;
  RaiseView(FSheet, 17);
  {$IFNDEF ANDROID}
  FSheet.BringToFront;
  {$ENDIF}
  FOffset := 0;
  if Assigned(FOnOpen) then FOnOpen(Self);
end;

procedure TNavigationDrawer.Close;
var
  WasOpen: Boolean;
begin
  WasOpen := FSheet <> nil;
  FOffset := 0;
  if FSheet <> nil then
  begin
    FSheet.Parent := nil;
    FSheet.Free;
    FSheet := nil;
  end;
  if FScrim <> nil then
  begin
    FScrim.Parent := nil;
    FScrim.Free;
    FScrim := nil;
  end;
  if WasOpen and Assigned(FOnClose) then FOnClose(Self);
end;

function TNavigationDrawer.Opened: Boolean;
begin
  Result := FSheet <> nil;
end;

procedure TNavigationDrawer.Choose(Index: Integer);
begin
  FItemIndex := Index;
  Close;
  if Assigned(FOnChange) then FOnChange(Self);
end;

{ the sheet Value pixels from its open place (0 to minus its width), the scrim as dim as the sheet is out }
procedure TNavigationDrawer.SetOffset(Value: Integer);
begin
  if FSheet = nil then Exit;
  if Value > 0 then Value := 0;
  if Value < -FSheet.Width then Value := -FSheet.Width;
  FOffset := Value;
  {$IFDEF ANDROID}
  if FSheet.View <> nil then FSheet.View.setTranslationX(Value * FSheet.Scale);
  if (FScrim <> nil) and (FScrim.View <> nil) and (FSheet.Width > 0) then
    FScrim.View.setBackgroundColor(($52 * (FSheet.Width + Value) div FSheet.Width) shl 24);
  {$ELSE}
  FSheet.Left := Value;
  {$ENDIF}
end;

procedure TNavigationDrawer.DragStart(FormX: Integer);
begin
  FDragBase := FOffset;
  FDragStart := FormX;
  FDragX := FormX;
  FDragged := False;
  FVelocity := 0;
  FDragTime := Now;
end;

procedure TNavigationDrawer.DragMove(FormX: Integer);
var
  Ms: Double;
begin
  { a touch moves the sheet once it has moved 8 pixels: less is a tap }
  if not FDragged and (Abs(FormX - FDragStart) < 8) then Exit;
  FDragged := True;
  Ms := (Now - FDragTime) * 86400000;
  if Ms > 0 then FVelocity := (FormX - FDragX) / Ms;
  FDragX := FormX;
  FDragTime := Now;
  SetOffset(FDragBase + FormX - FDragStart);
end;

{ let go: flung (a third of a pixel a millisecond or more) the way it went, else shut past half its width, open short of it }
function TNavigationDrawer.DragEnd: Boolean;
begin
  Result := FDragged;
  FDragged := False;
  if not Result or (FSheet = nil) then Exit;
  if (FVelocity < -0.3) or ((FVelocity <= 0.3) and (FOffset < -FSheet.Width div 2)) then Close
  else SetOffset(0);
end;

procedure TSnackbar.ColorsChanged;
begin
  if FView <> nil then FView.Invalidate;
end;

procedure TNavigationDrawer.ColorsChanged;
begin
  if FSheet <> nil then FSheet.Invalidate;
end;

{ ---- TAppBarAction, TAppBarActions ---- }

constructor TAppBarAction.Create(Collection: TCollection);
begin
  inherited Create(Collection);
  FEnabled := True;
  FVisible := True;
end;

procedure TAppBarAction.SetShowAs(Value: TShowAsAction);
begin
  FShowAs := Value;
  Changed(False);
end;

procedure TAppBarAction.SetEnabled(Value: Boolean);
begin
  FEnabled := Value;
  Changed(False);
end;

procedure TAppBarAction.SetVisible(Value: Boolean);
begin
  FVisible := Value;
  Changed(False);
end;

constructor TAppBarActions.Create(AOwner: TPersistent);
begin
  CreateOf(AOwner, TAppBarAction);
end;

function TAppBarActions.GetItem(Index: Integer): TAppBarAction;
begin
  Result := TAppBarAction(inherited GetItem(Index));
end;

function TAppBarActions.Add: TAppBarAction;
begin
  Result := TAppBarAction(inherited Add);
end;

procedure TAppBarActions.Update(Item: TCollectionItem);
begin
  TAppBar(FOwner).Refresh;
end;


{ ---- TAppBar ---- }

constructor TAppBar.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FElevation := -1;
  FActions := TAppBarActions.Create(Self);
  {$IFDEF ANDROID}
  if AppBarMenuHook = nil then
  begin
    AppBarQuery := QueryAppBar;
    AppBarNavIcon := NavIconOf;
    AppBarNavigate := NavigateAppBar;
    AppBarMenuHook := TAppBarMenu.Create;
  end;
  {$ENDIF}
end;

destructor TAppBar.Destroy;
begin
  FActions.Free;
  inherited Destroy;
end;

procedure TAppBar.Refresh;
begin
  {$IFDEF ANDROID}
  if Owner is TCustomForm then TCustomForm(Owner).UpdateAppBar;
  {$ENDIF}
end;

procedure TAppBar.ColorsChanged;
begin
  Refresh;
end;

procedure TAppBar.SetElevation(Value: Integer);
begin
  FElevation := Value;
  Refresh;
end;

procedure TAppBar.SetStyle(Value: TAppBarStyle);
begin
  FStyle := Value;
  Refresh;
end;

procedure TAppBar.Navigate;
begin
  if (FNavigation = anMenu) and (FDrawer <> nil) then FDrawer.Open;
  if Assigned(FOnNavigate) then FOnNavigate(Self);
end;

procedure TAppBar.ActionClick(Action: TAppBarAction);
begin
  if Assigned(FOnActionClick) then FOnActionClick(Self, Action);
end;

procedure TAppBar.SetTitle(const Value: string);
begin
  FTitle := Value;
  Refresh;
end;

procedure TAppBar.SetSubtitle(const Value: string);
begin
  FSubtitle := Value;
  Refresh;
end;

procedure TAppBar.SetNavigation(Value: TAppBarNavigation);
begin
  FNavigation := Value;
  Refresh;
end;

procedure TAppBar.SetDrawer(Value: TNavigationDrawer);
begin
  FDrawer := Value;
  Follow(Self, Value);
end;

procedure TAppBar.SetActions(Value: TAppBarActions);
begin
  FActions.Assign(Value);
end;

procedure TAppBar.SetImages(Value: TCustomImageList);
begin
  FImages := Value;
  Follow(Self, Value);
  Refresh;
end;

{$IFNDEF ANDROID}
procedure TAppBar.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited Notification(AComponent, Operation);
  if Operation <> opRemove then Exit;
  if AComponent = FDrawer then FDrawer := nil;
  if AComponent = FImages then FImages := nil;
end;
{$ENDIF}

end.
