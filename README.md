# D7 Studio

An IDE for Borland Delphi 7 projects, written in Delphi 7. It builds Windows programs - 32-bit, and
64-bit with RAD Studio's compiler - and Android apps from the same Delphi 7 Pascal and forms, the latter
by its own compiler, with no Android SDK. It keeps the layout and the muscle
memory of the Delphi 7 IDE, with the look of the running Windows. Its setup also modernizes the
installed Delphi 7's RTL and VCL in place: native Unicode, per-monitor DPI awareness and the
current Windows API.

<div align="center">
<table>
<tbody><tr>
<td align="center" colspan="2"><a href="screenshots/00-default-layout-v5.png"><img src="screenshots/00-default-layout-v5.png" width="420" alt="D7 Studio in its default layout designing a small form: its components in the Object TreeView, the selected button's properties in the Object Inspector, the palette bar above the form"></a><br><sub>Default layout</sub></td>
<td align="center" colspan="2"><a href="screenshots/02-code-editor-v3.png"><img src="screenshots/02-code-editor-v3.png" width="420" alt="D7 Studio: code completion between folded routines, with the Code Explorer, the Object Inspector, the Project Manager and the Components view"></a><br><sub>Code editor</sub></td>
</tr></tbody>
<tbody><tr>
<td align="center"><a href="screenshots/01-form-designer-v3.png"><img src="screenshots/01-form-designer-v3.png" width="200" alt="The form designer at 1:1 with the form positioner open, its snap lines on the monitor the form opens on"></a><br><sub>Form designer</sub></td>
<td align="center"><a href="screenshots/03-refactorings-v3.png"><img src="screenshots/03-refactorings-v3.png" width="200" alt="A Rename refactoring previewed in the Refactorings view, with its diff, before it is applied"></a><br><sub>Refactorings</sub></td>
<td align="center"><a href="screenshots/04-file-history-v3.png"><img src="screenshots/04-file-history-v3.png" width="200" alt="The History tab: a file's versions and a side-by-side diff"></a><br><sub>File history</sub></td>
<td align="center"><a href="screenshots/05-code-metrics-v3.png"><img src="screenshots/05-code-metrics-v3.png" width="200" alt="Code metrics of the whole project, the values outside their limits in red"></a><br><sub>Code metrics</sub></td>
</tr></tbody>
<tbody><tr>
<td align="center"><a href="screenshots/06-class-diagram-v3.png"><img src="screenshots/06-class-diagram-v3.png" width="200" alt="The Diagram tab: a unit's classes with their inheritance"></a><br><sub>Class diagram</sub></td>
<td align="center"><a href="screenshots/07-dock-guides-v3.png"><img src="screenshots/07-dock-guides-v3.png" width="200" alt="Dock guides while a view is dragged, the drop marker on the editor area's left side"></a><br><sub>Docking</sub></td>
<td align="center"><a href="screenshots/08-designer-zoom-out-v3.png"><img src="screenshots/08-designer-zoom-out-v3.png" width="200" alt="The form designer zoomed out to fit a large form: the IDE's own main window with its non-visual components"></a><br><sub>Designer zoom</sub></td>
<td align="center"><a href="screenshots/09-git-v3.png"><img src="screenshots/09-git-v3.png" width="200" alt="The Git expert: the changes and the commit message, the history of the commits and a diff"></a><br><sub>Git</sub></td>
</tr></tbody>
<tbody><tr>
<td align="center"><a href="screenshots/10-ai-new-chat-v4.png"><img src="screenshots/10-ai-new-chat-v4.png" width="200" alt="A new chat of the AI assistant: commands to begin with, sub-agents among them, and under the message box the mode, the model and the effort"></a><br><sub>AI: a new chat</sub></td>
<td align="center"><a href="screenshots/11-ai-approve-v4.png"><img src="screenshots/11-ai-approve-v4.png" width="200" alt="The AI assistant asks before a change: the lines it adds to the unit, with Allow, Allow All, Deny and Edit Text in the conversation"></a><br><sub>AI: changes approved first</sub></td>
<td align="center"><a href="screenshots/12-ai-code-block-v3.png"><img src="screenshots/12-ai-code-block-v3.png" width="200" alt="The AI assistant's answer with a code block (Copy, Insert at Cursor) and its task list above the message box"></a><br><sub>AI: code and task list</sub></td>
<td align="center"><a href="screenshots/13-ai-tools-v3.png"><img src="screenshots/13-ai-tools-v3.png" width="200" alt="The AI assistant's reasoning and the tool calls that read the project, opened from their folded lines"></a><br><sub>AI: reasoning and tools</sub></td>
</tr></tbody>
</table>
</div>

## Download

The setup is on the [Releases](https://github.com/iznoguuud/d7studio/releases/latest) page:
`D7Studio-<version>-setup.exe`, with its SHA-256 in `D7Studio-<version>-setup.exe.sha256`.

It needs:
- an installed Delphi 7 Enterprise or Professional with Update 1 (Delphi 7.1: Help | About shows "Version 7.0 (Build 8.1)"),
  installed with Update 1's revised installer (`d7_pro_upd1_1.exe`, `d7_ent_upd1_1.exe`) - the first one leaves a package
  at a level Setup does not accept;
  Setup checks every file it patches and changes nothing when one is not Update 1's - it then names
  each such file with its version and SHA-256: report them in an [issue](https://github.com/iznoguuud/d7studio/issues)
  with your edition of Delphi 7, and the patch can be made for them too;
- for Win64 programs only: RAD Studio (Delphi XE2 or later) with its 64-bit compiler, in an edition that
  compiles from the command line (not the Community Edition or a trial);
- for running Android programs from the IDE only: Android's platform tools (`adb`);
- Windows 10 1903 or later, with the visual styles on;
- administrator rights.

A newer setup updates an installed D7 Studio in place and keeps its settings; D7 Studio finds a
newer release itself (*Help | Check for Updates*, and once a day at start-up), downloads its setup,
checks its SHA-256 and starts it, and shows the release notes at the new version's first start (and
from *Help | Release Notes*). Setup also installs the JetBrains Mono font, the code editor's default, and Roboto, Android's, for all users.
Uninstalling D7 Studio gives Delphi 7 its own files back (the font stays). Packages built while it was
installed keep loading in Delphi 7 unless they call the modernized RTL/VCL's own routines; those built
with 2.0.0.0 or earlier need building again in Delphi 7.

The same page has **DXTools**, `DXTools-<version>-setup.exe` (with its `.sha256`): the AI assistant, Git
and the Windows 11 components without D7 Studio, for the IDEs you choose on its *Select IDEs* page -
Delphi 7 with the modernized RTL/VCL of D7 Studio's patch (where D7 Studio itself is installed, its own
setup installs them), and the 32-bit and 64-bit IDE of the RAD Studio version they were built with, which
that page names; the W11Demo gallery comes with the components and builds with either. An IDE must have started once.
Uninstalling takes the packages and library paths out again.

## What you get

- **The IDE**: one main window with docked, tabbed views, in light and dark themes. It loads
  Delphi 7's experts and design packages.
  - **Designing**: Delphi 7's form designer with Borland's design-time packages; the Object
    Inspector and Code Explorer in Delphi 7's layout.
  - **Finding your way**: a File Explorer of the project's folders; IDE Insight (Ctrl+.), which
    finds any command, file, option page, component or desktop by name; a Markdown preview.
  - **Code editor**: Scintilla, with code insight (completion that adds the unit to the uses
    clause), names coloured by kind, Error Insight with code inspections, quick fixes and unused
    code faded, spell checking of comments, strings and captions, Code Lens reference counts, a call hierarchy, a type hierarchy with override markers
    in the gutter, Go to Symbol, Peek Definition, parameter names inside the line, a minimap, sticky
    scroll and a bookmarks view.
  - **Code tools**: refactorings (Rename, Extract Method, Change Parameters ...), code metrics, a
    unit dependency graph with its circular references and a source formatter; Find and Replace in Forms
    finds components across the forms by class, name and property and sets a property, replaces their class
    or renames them, previewed first; Structural Search and Replace find and rewrite code by patterns with
    placeholders, and a saved pattern can be a code inspection of your own.
  - **Building**: build configurations - Debug, Release or your own - for each project, switched in
    the Project Manager; pre-build and post-build commands with macros.
  - **Win64**: 64-bit programs built with RAD Studio's 64-bit compiler, then run, debugged, profiled and
    tested from the IDE as 32-bit ones are, with 64-bit checks in the editor; `d7build` builds them too.
    Within the limits [source/README.md](source/README.md#win64-programs) lists: Delphi 7's packages
    and components that come only as Delphi 7 DCUs do not carry over.
  - **Android**: Delphi 7 Pascal built into a signed Android package by D7 Studio's own compiler - no RAD
    Studio, Free Pascal or Android SDK -, its forms designed with Delphi 7's components and shown as Android's
    own views - lists, combo boxes, images, menus, trees, grids, pickers, Align and Anchors -, Material 3's own controls on a palette page of their own (switches, sliders, text fields, a search bar, cards, chips, segmented buttons, a floating action button, lists, badges, bottom navigation, tabs, a snackbar, a navigation drawer, a bottom sheet, date and time pickers, the top app bar's actions), Delphi 7's sockets and Indy's TCP and UDP components, Indy's HTTP client over http:// and https://, Delphi 7's ADO components and data-aware controls on SQLite, its XML documents, actions, tool bars, rich and masked edits, the common dialogs, a media player, a web browser, the device's sensors, location, camera, notifications and speech, a place in Android's share sheet, work in the background, Bluetooth and NFC, with a runtime of `SysUtils`, `Classes`,
    `Math`, `DateUtils`, `IniFiles` and more; installed on the device or emulator chosen and debugged there from Run
    (Evaluate/Modify and conditional breakpoints too), its forms' changes applied to it while it runs, its log in a Logcat view; a `library` builds an Android library (`.aar`) for the apps Android Studio makes; `d7build` builds it too. The language without `asm` or Windows API
    ([source/ANDROID.md](source/ANDROID.md)).
  - **Data Explorer**: your database connections and those of your forms - ADO, dbExpress, InterBase
    Express and the BDE - with their tables, fields and procedures; SQL files run on them, their rows in a Query
    Results view; a table, field or procedure dragged onto a form brings its components along.
  - **Exception reports**: the unhandled exceptions of the programs it builds reported with every
    thread's stack down to the routine and source line, the modules and the system, linked in at the
    compile without touching the sources; a Crash Reports window reads them back, the same crash's
    grouped, and names every frame from the map each build keeps in a build archive.
  - **Debugger**: Edit and Continue - code changed while the program stands applied to it, which goes
    on with the new code and its state; remote debugging of programs on other computers down to Windows XP; the values of
    a stop at the lines' ends; visualizers for dates, colours, string lists, Variants, sets, lists
    and collections, streams and files, components and controls, event handlers, exceptions,
    interfaces, fonts and pictures, threads, window handles and messages, tree and list items,
    registry keys and ini files, byte arrays, datasets, rectangles, GUIDs and HRESULTs; the
    program's memory leaks in a view, with the stacks that allocated them; heap snapshots of the running program,
    compared, to find memory that keeps growing.
  - **Diagnostic Tools**: graphs of the CPU and memory of the program it runs, with its stops,
    exceptions and counters.
  - **Profiler**: a sampling profiler with a call tree, a flame graph and the hot lines marked in
    the editor.
  - **Test Explorer**: runs the DUnit tests of your projects, debugs them and shows their code
    coverage beside the code.
- **A command-line build** for build servers: `d7build` builds a project or project group as the IDE
  does - each build configuration, sources in UTF-8 -, runs its DUnit tests with their code coverage and writes
  JUnit and Cobertura reports, its messages in the formats of MSBuild and GitHub Actions
  ([source/D7BUILD.md](source/D7BUILD.md)).
- **Help in Delphi 7's style**: a WinHelp file about the whole IDE, with F1 in every dialog, Options page and
  view; Delphi 7's own help stays for the language.
- **An AI assistant** (*View | AI Assistant*): a chat that works with your projects inside the IDE. It
  reads and searches the code, edits it in the editor, compiles it, changes forms, and builds, runs and
  debugs the program - and shows you every change in the conversation before it makes it, so nothing happens behind your back;
  its changes to code, forms and options can be put back afterwards. It sets event handlers, looks at the
  designed form and at pictures you paste, commits to the project's Git repository when you allow it (never a
  push), runs command lines with rules of your own for what may run without asking, hooks for your formatter
  and checks and tools of the project's own, keeps notes for later chats in `AGENTS.md` and reads your skills when a
  task needs one, looks at the running program's window, explains why the program stopped in the debugger, and
  searches the web and reads web pages. You can steer it with a message while it works. For larger work it hands
  independent tasks to up to four sub-agents that work at the same time - on a cheaper model if you like -, their
  changes shown to you as its own, and when
  it needs your choice it asks you with answers to click. If you like, it also suggests code as you type in D7
  Studio's editor, as VS Code does - in grey at the cursor, Tab puts it in -, with a local code model too. Its window is
  light or dark, with a dot before each answer and tool in its state's colour.
  It talks to Claude, OpenAI, OpenRouter or a model on your own computer (Ollama, LM Studio); it has slash
  commands, `@` to hand it a file (its attachments shown above the box), Ctrl+F to find in the conversation, your
  earlier messages on Up, an Ask mode that only explains and plans, and its commands in the code
  editor's menu; the files the conversation names open in the editor with a click, each change shows its lines in the
  conversation, and a code block goes into the editor with one click. It follows the project's `AGENTS.md` / `CLAUDE.md` and works in Delphi 7's own IDE too.
- **Git**: the changes, history, diffs and blame of the project's repository, as docked views of the IDE.
  The sources of both experts also build for RAD Studio's IDE, 32-bit and 64-bit, and follow its light or dark theme there.
- **The modernized RTL/VCL**: programs built with it can run with UTF-8 as their code page, scale
  per monitor (per-monitor DPI awareness V2), use the current file and folder dialogs, task
  dialogs and Windows' current look, show PNG images with their transparency (in form files as RAD
  Studio keeps them), and call the Windows API up to Windows 11. Its string and
  memory routines are the Fastcode project's, as in later Delphi versions, its message dispatch
  is faster, and long-known Delphi 7 bugs are fixed - with thanks to Synopse's Enhanced Run-Time
  Library for Delphi 7 (Arnaud Bouchez) and VCLFixPack (Andreas Hausladen), which showed which ones
  (written anew; none of their code is included). It stays binary
  compatible with Delphi 7: existing DCUs, packages and Borland's design packages still link and
  load, and programs start on Windows XP unless they opt into the newer features.
- **Windows 11 components**: VCL controls for programs with the look of a native Windows 11
  application - buttons, text fields, pickers, lists, trees, grids, a navigation pane, menus, command
  bars, dialogs, Windows' own notifications, cards, charts and more, drawn as WinUI 3 draws them, crisp at every scale - with the
  window's Mica backdrop and title bar and light and dark themes that follow Windows; they run on
  Windows XP and later, the backdrop on Windows 11. Setup installs them into the patched Delphi 7 - the
  packages on four palette pages, the units on the library path, the gallery in its `Demos\D7Studio` -, and for
  Win64 programs their run-time package and units built with RAD Studio's dcc64; their sources are in
  `source\components\W11\` and also build for RAD Studio's IDE, 32-bit and 64-bit.

Setup's Components page lists the two experts, the Windows 11 components and the Material controls of Android forms, each on by default.

## Documents

| Document | For |
|---|---|
| [source/README.md](source/README.md) | Installing D7 Studio, what Setup changes, the modernized RTL/VCL in your programs, Win64 programs, the IDE |
| [source/FEATURES.md](source/FEATURES.md) | What D7 Studio's IDE has that Delphi 7's IDE does not, area by area |
| [source/D7BUILD.md](source/D7BUILD.md) | d7build, the command-line build for build servers: its options, tests and reports, with pipeline examples |
| [source/ANDROID.md](source/ANDROID.md) | Android programs: the first program, the project's options, forms and controls, the language, debugging, releasing |
| [source/experts/aiharness/README.md](source/experts/aiharness/README.md) | The AI assistant: installing it, its providers and models, using it, its tools, adding a provider, and Delphi 7's own IDE |
| [source/experts/git/README.md](source/experts/git/README.md) | Git: installing it, its views - changes, history, diffs and blame -, the code editor's menu, and Delphi 7's own IDE |
| [RELEASE-NOTES.md](RELEASE-NOTES.md) | The release notes: what changed in each version - the IDE, its experts, the modernized RTL/VCL and Setup |
| [patch/MODERNIZATION.md](patch/MODERNIZATION.md) | The modernized RTL/VCL: its features and what a developer should know |
| [source/components/W11/README.md](source/components/W11/README.md) | The Windows 11 components: building and installing them, using them, each component, themes, and writing controls of your own |
| [patch/README.md](patch/README.md) | How the patch is made: compiled from source, no decompilation, none of Borland's files in it |
| [source/THIRD-PARTY-NOTICES.md](source/THIRD-PARTY-NOTICES.md) | The icons: made from JetBrains' IntelliJ Platform icons (Apache License 2.0) - the licence, the notice and what was changed |
| [LICENSE.txt](LICENSE.txt) | D7 Studio's license (MIT), the licenses of the parts made by others, and Delphi 7 |

Setup installs the first five, the notices and the license into Delphi 7's `Bin`, where they link to each other.

## This repository

- `source\` - D7 Studio's sources: the IDE (`ide`, `editor`, `designer`, `codeinsight`,
  `debugger`), `import`, which takes Delphi 7's settings into D7 Studio's (*Tools | Import Delphi 7
  Settings*), `bugreport`, which makes a bug
  report of D7 Studio's crash log (*Help | Create Bug Report*), `d7build`, the command-line build, `remote`, D7
  Studio Remote Debugger - the program
  that debugging on another computer runs there -, and the two
  experts (`experts\aiharness`, `experts\git`, with the code they share in `experts\kit`), and `help`, the
  topics of D7 Studio's WinHelp file;
  `README.md` and `FEATURES.md` with a copy of `patch\MODERNIZATION.md` beside them, as Setup
  installs them into Delphi 7's `Bin` with the release notes, `RELEASE-NOTES.md` at the root.
- `patch\` - the modernized RTL/VCL as Setup installs it, in two variants, `Update1\` and
  `Update1b\`, each built on a Delphi 7 Update 1 whose files differ: for each of its files that the
  patch replaces, the difference from it (`Delta\`; Delphi 7 Professional's `vcldb70.bpl` has one of its own); the new units whole (`New\`); `manifest.txt`
  with every file's SHA-256. Beside them `patch.ps1`, which applies the variant whose files an
  installed Delphi 7 has and takes the patch back.
- `demos\` - the demos: `modern` (ModernDemo), a tour of the modernized RTL/VCL - per-monitor DPI, Unicode,
  the current dialogs and look, the Windows API -, `ota`, which exercises the Open Tools API in D7 Studio and in
  Delphi 7's IDE, and `android`, a project group of fifteen Android programs and an Android library, one feature of the Android runtime each -
  the controls, the common controls, canvas, touch and keys, threads, forms and dialogs, a form that scrolls between
  its bars, more controls (buttons, trees, grids, pickers), sockets and the web, the device's sensors, location and camera, a database, actions, notes, media, a web browser, the Material controls - in
  Material 3's look. Each has its README.
- `source\components\W11\` - Windows 11 components for Delphi 7: VCL controls drawn as WinUI 3 draws them,
  with the window's Mica backdrop and title bar and light and dark themes that follow Windows, in a
  run-time and a design-time package, and `demo\`, their gallery. Setup installs them; to build them
  yourself, a patched Delphi 7 compiles the two packages
  ([source/components/W11/README.md](source/components/W11/README.md)).
- `screenshots\` - the pictures at the top of this page, full size.
- `scintilla\` - the code editor's component as Setup installs it beside `D7Studio.exe`: `Scintilla.dll`, built from
  Scintilla's source with D7 Studio's changes (texts shown inside a line: the parameter names), `Lexilla.dll`, and
  Scintilla's `License.txt`.

The patch holds none of Borland's RTL/VCL files: the ones it changes exist here only as
differences, which need the copy of Delphi 7 that you own.

> [!IMPORTANT]
> **To build D7 Studio, patch your Delphi 7 first.** D7 Studio's sources use the modernized
> RTL/VCL (`ModernMan`, `Utf8Mode`, `WindowsEx` ...), which a stock Delphi 7 does not have, so they
> do not compile against it. Patch the Delphi 7 you build with by installing D7 Studio's setup, or
> with `patch\patch.ps1` from an elevated PowerShell (see
> [patch/MODERNIZATION.md](patch/MODERNIZATION.md)). Then open `source\D7Studio.dpr` in Delphi 7's IDE
> and build it: its `D7Studio.dof` builds it with runtime packages, `designide` among them -
> `DesignIntf` and the other design-time units exist only in `designide.dcp`, so without them the
> compiler stops at "File not found: 'DesignIntf.dcu'". **Then copy `Scintilla.dll` and `Lexilla.dll`
> from `scintilla\` into the folder of the `D7Studio.exe` you built**: the build does not copy them, and
> without them D7 Studio says at its start that `Scintilla.dll` could not be loaded and has no code
> editor. Use these, not a stock `Scintilla.dll`: it lacks D7 Studio's changes, and *Show parameter
> names* then stays greyed.

## License

D7 Studio's own work - the IDE, its experts and this project's changes to Delphi 7's RTL and
VCL - is released under the MIT License: [LICENSE.txt](LICENSE.txt). Parts made by others keep
their own licenses, which it lists. Delphi 7 is not part of D7 Studio: it needs your own licensed
copy.

## A personal note

It all began in 1990, with Turbo Pascal 5.0 and a blinking cursor.

Pascal became my language, and Delphi became my craft. I used every version of it until 2015, and
most of the applications of my professional life were written in Delphi.

Of all of them, Delphi 7 stole my heart.

I did not want it to fade away, forgotten on an old CD. D7 Studio is my way of keeping it alive - a
thank-you to Delphi 7, to the people at Borland who made it, and to everyone who still opens it with
a smile.
