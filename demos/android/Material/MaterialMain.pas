{**********************************************************}
{                                                          }
{     D7 Studio                                            }
{                                                          }
{     Copyright (c) 2026 iznoguuud                         }
{     Licensed under the MIT License: see LICENSE.txt      }
{     https://github.com/iznoguuud/d7studio                }
{                                                          }
{**********************************************************}
unit MaterialMain;

{ The Material controls on one phone-sized form, as a small task list. The app bar shows the count of the tasks done
  under the title - centred by the project's options (Project | Options | Android | Appearance) -, its menu icon opens the navigation drawer and its actions clear the tasks done or show the settings.
  The bottom navigation turns the pages of a page control whose tabs are hidden, and the drawer's items do the same.
  The drawer also follows a drag and comes out with a swipe from the form's left edge; Your colours on the Settings page
  gives the app bar and the floating action button colours of the program's own (Colors). On the Tasks page the tab bar filters
  the tasks, the floating action button adds the one typed into the text field, with the priority chosen on the Labels
  page, and the snackbar takes it back. The Labels page has the chips: a chip group, a filter chip, input chips that
  are removed and an assist chip that clears the tasks done. The Settings page has switches, a slider and the progress
  circles. }

interface

uses
  SysUtils, Classes, Graphics, Controls, Forms, Dialogs, StdCtrls, ComCtrls, CheckLst, MaterialCtrls;

type
  TMaterialForm = class(TForm)
    Pages: TPageControl;
    TasksPage: TTabSheet;
    Filter: TTabBar;
    LabelCount: TLabel;
    NewTask: TTextField;
    TaskList: TCheckListBox;
    AddButton: TFloatingActionButton;
    LabelsPage: TTabSheet;
    LabelPriority: TLabel;
    Priority: TChipGroup;
    ShowDone: TChip;
    LabelTags: TLabel;
    TodayChip: TChip;
    PhoneChip: TChip;
    ClearChip: TChip;
    SettingsPage: TTabSheet;
    AskSwitch: TSwitch;
    SyncSwitch: TSwitch;
    ColourSwitch: TSwitch;
    LabelRemind: TLabel;
    Remind: TSlider;
    DoneCard: TCard;
    DoneProgress: TCircularProgress;
    LabelDone: TLabel;
    Syncing: TCircularProgress;
    Nav: TBottomNavigation;
    Snack: TSnackbar;
    Drawer: TNavigationDrawer;
    AppBar: TAppBar;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FilterChange(Sender: TObject);
    procedure AppBarActionClick(Sender: TObject; Action: TAppBarAction);
    procedure AddButtonClick(Sender: TObject);
    procedure TaskListClickCheck(Sender: TObject);
    procedure ShowDoneClick(Sender: TObject);
    procedure TagChipRemove(Sender: TObject);
    procedure ClearChipClick(Sender: TObject);
    procedure SyncSwitchClick(Sender: TObject);
    procedure ColourSwitchClick(Sender: TObject);
    procedure RemindChange(Sender: TObject);
    procedure SnackAction(Sender: TObject);
    procedure DrawerChange(Sender: TObject);
    procedure NavChange(Sender: TObject);
  private
    FTasks: TStringList;
    FDone: array of Boolean;
    FShown: array of Integer;
    procedure AddTask(const Text: string; Done: Boolean);
    procedure DeleteTask(Index: Integer);
    procedure ShowTasks;
    procedure Say(const Text: string);
  end;

var
  MaterialForm: TMaterialForm;

implementation

{$R *.dfm}

procedure TMaterialForm.FormCreate(Sender: TObject);
begin
  FTasks := TStringList.Create;
  AddTask('Buy milk', False);
  AddTask('Call the plumber (High)', False);
  AddTask('Water the plants', True);
  RemindChange(nil);
  ShowTasks;
end;

procedure TMaterialForm.FormDestroy(Sender: TObject);
begin
  FTasks.Free;
end;

procedure TMaterialForm.AddTask(const Text: string; Done: Boolean);
begin
  FTasks.Add(Text);
  SetLength(FDone, FTasks.Count);
  FDone[FTasks.Count - 1] := Done;
end;

procedure TMaterialForm.DeleteTask(Index: Integer);
var
  I: Integer;
begin
  FTasks.Delete(Index);
  for I := Index to FTasks.Count - 1 do FDone[I] := FDone[I + 1];
  SetLength(FDone, FTasks.Count);
end;

{ the tasks the tab bar's filter - all, open, done - and the Show done chip let through; the progress circle and the
  count follow }
procedure TMaterialForm.ShowTasks;
var
  I, Done: Integer;
  Take: Boolean;
begin
  TaskList.Items.BeginUpdate;
  try
    TaskList.Items.Clear;
    SetLength(FShown, 0);
    Done := 0;
    for I := 0 to FTasks.Count - 1 do
    begin
      if FDone[I] then Inc(Done);
      case Filter.TabIndex of
        1: Take := not FDone[I];
        2: Take := FDone[I];
      else
        Take := ShowDone.Checked or not FDone[I];
      end;
      if not Take then Continue;
      TaskList.Items.Add(FTasks[I]);
      TaskList.Checked[TaskList.Items.Count - 1] := FDone[I];
      SetLength(FShown, Length(FShown) + 1);
      FShown[High(FShown)] := I;
    end;
  finally
    TaskList.Items.EndUpdate;
  end;
  LabelCount.Caption := Format('%d of %d done', [Done, FTasks.Count]);
  AppBar.Subtitle := LabelCount.Caption;
  LabelDone.Caption := LabelCount.Caption;
  if FTasks.Count = 0 then DoneProgress.Position := 0
  else DoneProgress.Position := Done * 100 div FTasks.Count;
end;

{ a message in the snackbar, without its Undo }
procedure TMaterialForm.Say(const Text: string);
begin
  Snack.ActionCaption := '';
  Snack.ShowText(Text);
end;

procedure TMaterialForm.FilterChange(Sender: TObject);
begin
  ShowTasks;
end;

{ the app bar's actions: Clear tasks done, Settings (in its overflow menu) }
procedure TMaterialForm.AppBarActionClick(Sender: TObject; Action: TAppBarAction);
begin
  case Action.Index of
    0: ClearChipClick(Sender);
    1: Nav.ItemIndex := 2;
  end;
end;

{ the new task, with the priority chosen on the Labels page; the snackbar's Undo takes it back }
procedure TMaterialForm.AddButtonClick(Sender: TObject);
var
  S: string;
begin
  S := Trim(NewTask.Text);
  if S = '' then
  begin
    Say('Type the task first');
    Exit;
  end;
  if Priority.ItemIndex >= 0 then S := S + ' (' + Priority.Items[Priority.ItemIndex] + ')';
  AddTask(S, False);
  NewTask.Text := '';
  ShowTasks;
  Snack.Text := 'Task added';
  Snack.ActionCaption := 'Undo';
  Snack.Show;
end;

procedure TMaterialForm.SnackAction(Sender: TObject);
begin
  if FTasks.Count > 0 then DeleteTask(FTasks.Count - 1);
  ShowTasks;
end;

procedure TMaterialForm.TaskListClickCheck(Sender: TObject);
var
  I: Integer;
begin
  for I := 0 to TaskList.Items.Count - 1 do FDone[FShown[I]] := TaskList.Checked[I];
  ShowTasks;
end;

procedure TMaterialForm.ShowDoneClick(Sender: TObject);
begin
  ShowTasks;
end;

procedure TMaterialForm.TagChipRemove(Sender: TObject);
begin
  (Sender as TChip).Visible := False;
  Say((Sender as TChip).Caption + ' removed');
end;

{ the tasks done taken out, after a question when Ask before clearing is on }
procedure TMaterialForm.ClearChipClick(Sender: TObject);
var
  I: Integer;
begin
  if AskSwitch.Checked and
    (MessageDlg('Clear the tasks done?', mtConfirmation, [mbYes, mbNo], 0) <> mrYes) then Exit;
  for I := FTasks.Count - 1 downto 0 do
    if FDone[I] then DeleteTask(I);
  ShowTasks;
  Say('Tasks done cleared');
end;

procedure TMaterialForm.SyncSwitchClick(Sender: TObject);
begin
  Syncing.Visible := SyncSwitch.Checked;
end;

{ colours of the program's own over the phone's: the app bar's ground, the floating action button's accent; clDefault
  gives the phone's back }
procedure TMaterialForm.ColourSwitchClick(Sender: TObject);
begin
  if ColourSwitch.Checked then
  begin
    AppBar.Colors.Surface := $00663300;
    AddButton.Colors.Accent := $000066CC;
  end
  else
  begin
    AppBar.Colors.Surface := clDefault;
    AddButton.Colors.Accent := clDefault;
  end;
end;

procedure TMaterialForm.RemindChange(Sender: TObject);
begin
  LabelRemind.Caption := Format('Remind me %d minutes before', [Remind.Position]);
end;

procedure TMaterialForm.DrawerChange(Sender: TObject);
begin
  Nav.ItemIndex := Drawer.ItemIndex;
end;

{ the drawer shows the page the bottom navigation chose as its chosen item }
procedure TMaterialForm.NavChange(Sender: TObject);
begin
  Drawer.ItemIndex := Nav.ItemIndex;
end;

end.