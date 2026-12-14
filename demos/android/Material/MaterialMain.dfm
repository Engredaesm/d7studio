object MaterialForm: TMaterialForm
  Left = 192
  Top = 107
  AutoScroll = False
  Caption = 'Material Demo'
  ClientHeight = 640
  ClientWidth = 360
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'MS Sans Serif'
  Font.Style = []
  OldCreateOrder = False
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  PixelsPerInch = 96
  TextHeight = 13
  object Pages: TPageControl
    Left = 0
    Top = 0
    Width = 360
    Height = 560
    ActivePage = TasksPage
    Align = alClient
    TabOrder = 0
    object TasksPage: TTabSheet
      Caption = 'Tasks'
      TabVisible = False
      object LabelCount: TLabel
        Left = 8
        Top = 66
        Width = 59
        Height = 13
        Caption = '0 of 0 done'
      end
      object Filter: TTabBar
        Left = 0
        Top = 0
        Width = 352
        Height = 48
        Align = alTop
        Tabs.Strings = (
          'All'
          'Open'
          'Done')
        OnChange = FilterChange
      end

      object NewTask: TTextField
        Left = 8
        Top = 96
        Width = 336
        Height = 56
        Caption = 'New task'
      end
      object TaskList: TCheckListBox
        Left = 8
        Top = 164
        Width = 336
        Height = 304
        OnClickCheck = TaskListClickCheck
        ItemHeight = 24
        TabOrder = 1
      end
      object AddButton: TFloatingActionButton
        Left = 288
        Top = 480
        Width = 56
        Height = 56
        OnClick = AddButtonClick
      end
    end
    object LabelsPage: TTabSheet
      Caption = 'Labels'
      ImageIndex = 1
      TabVisible = False
      object LabelPriority: TLabel
        Left = 8
        Top = 16
        Width = 135
        Height = 13
        Caption = 'Priority of the tasks added'
      end
      object LabelTags: TLabel
        Left = 8
        Top = 132
        Width = 26
        Height = 13
        Caption = 'Tags'
      end
      object Priority: TChipGroup
        Left = 8
        Top = 40
        Width = 336
        Height = 32
        Items.Strings = (
          'Low'
          'Normal'
          'High')
      end
      object ShowDone: TChip
        Left = 8
        Top = 84
        Width = 140
        Height = 32
        Caption = 'Show done tasks'
        Kind = chFilter
        Checked = True
        OnClick = ShowDoneClick
      end
      object TodayChip: TChip
        Left = 8
        Top = 156
        Width = 96
        Height = 32
        Caption = 'Today'
        Kind = chInput
        OnRemove = TagChipRemove
      end
      object PhoneChip: TChip
        Left = 112
        Top = 156
        Width = 96
        Height = 32
        Caption = 'Phone'
        Kind = chInput
        OnRemove = TagChipRemove
      end
      object ClearChip: TChip
        Left = 8
        Top = 208
        Width = 160
        Height = 32
        Caption = 'Clear tasks done'
        Icon = miDelete
        OnClick = ClearChipClick
      end
    end
    object SettingsPage: TTabSheet
      Caption = 'Settings'
      ImageIndex = 2
      TabVisible = False
      object LabelRemind: TLabel
        Left = 8
        Top = 104
        Width = 150
        Height = 13
        Caption = 'Remind me 15 minutes before'
      end
      object AskSwitch: TSwitch
        Left = 8
        Top = 16
        Width = 336
        Height = 32
        Caption = 'Ask before clearing'
        Checked = True
      end
      object SyncSwitch: TSwitch
        Left = 8
        Top = 56
        Width = 336
        Height = 32
        Caption = 'Sync with the cloud'
        OnClick = SyncSwitchClick
      end
      object Remind: TSlider
        Left = 8
        Top = 124
        Width = 336
        Height = 48
        Max = 60
        Position = 15
        Frequency = 5
        OnChange = RemindChange
      end
      object ColourSwitch: TSwitch
        Left = 8
        Top = 296
        Width = 336
        Height = 32
        Caption = 'Your colours'
        OnClick = ColourSwitchClick
      end
      object DoneCard: TCard
        Left = 8
        Top = 188
        Width = 336
        Height = 96
        Kind = ckFilled
        object LabelDone: TLabel
          Left = 88
          Top = 42
          Width = 59
          Height = 13
          Caption = '0 of 0 done'
        end
        object DoneProgress: TCircularProgress
          Left = 16
          Top = 24
          Width = 48
          Height = 48
        end
        object Syncing: TCircularProgress
          Left = 272
          Top = 24
          Width = 48
          Height = 48
          Visible = False
          Indeterminate = True
        end
      end
    end
  end
  object Nav: TBottomNavigation
    Left = 0
    Top = 560
    Width = 360
    Height = 80
    Align = alBottom
    Items = <
      item
        Caption = 'Tasks'
        Icon = miCheck
      end
      item
        Caption = 'Labels'
        Icon = miFavorite
      end
      item
        Caption = 'Settings'
        Icon = miSettings
      end>
    PageControl = Pages
    OnChange = NavChange
  end
  object Snack: TSnackbar
    OnAction = SnackAction
    Left = 24
    Top = 584
  end
  object AppBar: TAppBar
    Navigation = anMenu
    Drawer = Drawer
    Actions = <
      item
        Caption = 'Clear tasks done'
        Icon = miDelete
      end
      item
        Caption = 'Settings'
        Icon = miSettings
        ShowAs = saNever
      end>
    Style = asCenterAligned
    OnActionClick = AppBarActionClick
    Left = 104
    Top = 584
  end
  object Drawer: TNavigationDrawer
    Header = 'Material Demo'
    Items = <
      item
        Caption = 'Tasks'
        Icon = miCheck
      end
      item
        Caption = 'Labels'
        Icon = miFavorite
      end
      item
        Caption = 'Settings'
        Icon = miSettings
      end>
    OnChange = DrawerChange
    Left = 64
    Top = 584
  end
end