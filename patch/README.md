# How the patch is made

The patch turns an installed Delphi 7 (Update 1) into the modernized RTL/VCL. It lives in
`out\Patch\`, and `build.ps1` writes it from scratch on every run. This document explains where
each of its bytes comes from. Paths are relative to the project's `modern` folder.

It comes in two **variants**, `Update1` and `Update1b`, one for each Delphi 7 Update 1 build it
installs into. Their RTL/VCL binaries, and the interfaces of some of their units, differ, so compiled
units and packages made on one do not fit the other's `Lib`: the build runs every step below once
for each, on that Delphi 7, from the same `source\`.

**There is no decompilation step.** No part of the build decompiles, disassembles or
reverse-engineers Borland's code:

- Every modernized unit, package and DLL is **compiled from source** by Delphi 7's own compiler.
- From Borland's binaries the build reads only **metadata** that Delphi itself writes for every
  package: the package's description, its list of units and required packages, and its load
  address. It reads the export and import name tables only to check that the result links.
- The units that the modernization leaves alone are **linked** from Borland's compiled units in
  Delphi 7's `Lib`, exactly as when any Delphi 7 project uses them.
- The patch then records, for each modernized file, **how it differs** from the Borland file it
  replaces. This is a binary difference used as compression: on its own it is unreadable and
  useless. It works only together with Borland's original file, which the user already has.
- **No original source is deployed.** The patch carries none of Borland's source files (see
  "No original sources" below).

You don't have to take this on trust: [PATCH-AUDIT.md](PATCH-AUDIT.md) shows how to compare
Borland's files with the patched ones on your own disk, and reports the audit made that way.

## What the patch contains

| Item | What it is |
|---|---|
| `Update1\`, `Update1b\` | The two variants, each with the three items below. |
| `<variant>\Delta\<path>.delta` | For each modernized file that replaces one of that Delphi 7's: the difference that turns its file into the modernized one. `<path>` is relative to Delphi 7's folder (`Bin\rtl70.bpl`, `Lib\Forms.dcu`, `Source\Vcl\Forms.pas` ...). `<path>.<16 digits>.delta`: the same from another Delphi 7 Update 1 build's file at that path (Delphi 7 Professional's `vcldb70.bpl`). |
| `<variant>\New\<path>` | Files Delphi 7 does not have, whole: this project's new units and include files, as sources and compiled, with the resources and DLLs built from them. None of them is part of Delphi 7. |
| `<variant>\manifest.txt` | One line per file: its kind, its path, the SHA-256 of the file of that Delphi 7 it is made from (deltas only), its own SHA-256 and its size. |
| `patch.ps1` | Applies the variant whose files the installed Delphi 7 has, and takes the patch back. |
| `README.md` | This document. |
| `MODERNIZATION.md` | What the patch installs: the modernized RTL/VCL's features and what a developer should know. D7 Studio's Setup installs it into Delphi 7's `Bin`. |
| `PATCH-AUDIT.md` | How to check the patch yourself: since it cannot carry Borland's code, you compare Borland's files with the patched ones on your own disk, with an AI agent and a ready-made prompt; then the report of the audit made that way. D7 Studio's Setup installs it into Delphi 7's `Bin`. |

**No file of Borland's is in the patch**, not even in part. A delta holds only what the
modernized file has that Borland's does not, plus the instructions for putting it together.

## No original sources

The patch deploys no original sources: none of Borland's RTL/VCL source files, changed or
unchanged, travels with it.

- **Borland's sources that the modernization changes are not deployed either.** For each of
  them (`Forms.pas`, `Classes.pas` ...) the patch carries only this project's own
  edits to it, as a delta. It carries no Borland text: the parts of the file that stay the same are
  only referred to, by their place in Borland's file. The edits are applied on the user's machine,
  to the copy of that source that the user's own Delphi 7 installed. Without that copy, the patch
  has no source to apply them to.
- **The sources that the modernization does not change** are not in the patch at all. Delphi 7's
  copies stay where they are.
- **The sources in `New\` are new units and include files.** They are this project's own work, plus
  open-source code - the FastMM4 memory manager, and the Fastcode project's string and memory
  routines (FastMove 3.03, zlib license; the Fastcode Libraries 0.6.4, MPL 1.1), copied unchanged
  from their published sources with each file's license notice - and they are not part of Delphi
  7's original sources: Borland's Delphi 7 source tree has no file of the same name. The build enforces this: a file whose path Delphi 7
  already has can never go into `New\`. It either becomes a delta of Borland's file, or the build
  stops (step 6).
- **Ideas from others, without their code.** Synopse's Enhanced Run-Time Library for Delphi 7
  (Arnaud Bouchez) and VCLFixPack (Andreas Hausladen) showed which Delphi 7 bugs to fix and which
  RTL routines to speed up. None of their code is in the patch: each of those fixes and speed-ups is
  written anew against Delphi 7 Update 1's sources. They are credited with thanks in
  `MODERNIZATION.md`.

The same holds for the compiled files. Every modernized package, compiled unit and `.dcp` that
replaces one of Borland's is a delta from the user's own copy. The patch carries none of Borland's
compiled units, packages or DLLs.

## Delphi 7's licensing is left alone

The patch does not crack, bypass or otherwise get around Borland's serial numbers, authorization
keys, registration or licensing, and it is no way to obtain Delphi 7.

- It works only on top of a Delphi 7 (Update 1) that is already installed. A Delphi 7 whose files
  are not exactly the ones it expects is refused and left unchanged.
- It changes nothing that Delphi 7's registration or licensing uses: not the IDE (`delphi32.exe`
  and its packages), the compiler, or any file or registry entry holding Delphi 7's serial number,
  key or registration. What it replaces is listed in each variant's `manifest.txt`: the six runtime
  packages, `borlndmm.dll`, and the RTL/VCL's compiled units and sources.
- From the registry it only reads where Delphi 7 is installed (`RootDir`). It writes nothing there.
- Applying it is the user's own act under their Delphi 7 license. The patch gives no rights to
  Delphi 7 itself.

## The inputs

1. **`source\`**: the modernized source files: Borland's Delphi 7 Update 1 RTL/VCL sources,
   changed, and new units and include files - among them the Fastcode project's routines, taken
   from its published archives (checked by SHA-256) by a script of this project. The same for both
   variants.
2. **Each variant's installed Delphi 7**: its compiler (`dcc32`, run with a `dcc32.cfg` of the
   build's own that names that installation's `Lib`), its resource compiler (`brcc32`), its
   compiled units and resources in `Lib`, and the source of `SysInit`
   (`Source\Rtl\Sys\SysInit.pas`), which `System` must be compiled with.
3. **`original\<variant>\`**: that Delphi 7's own copies of the files that the build replaces,
   kept so that the deltas are always made against the same files. A list per variant names them
   with their SHA-256.
4. **Other builds' files** (`original\Update1-Pro\`, listed in `update1-pro.sha256`): files that
   another Delphi 7 Update 1 has at a path where the variant has its own. So far one: the
   `vcldb70.bpl` of Delphi 7 Professional with Update 1, which differs from Borland's Enterprise
   one only in the time stamps of its resource directories. It was made from Embarcadero's
   published files alone, with Borland's own tools: the Professional Update 1 installer
   (`d7_pro_upd1_1.exe`) carries a Windows Installer patch whose binary delta for `vcldb70.bpl`
   was applied with Windows' `mspatcha.dll` to the Professional release's `vcldb70.bpl` of
   Embarcadero's Delphi 7 Professional CD image, exactly as that installer applies it. Nothing was
   decompiled; the file itself is not published.

## The steps

### 1. Check the originals

Every file in a variant's list must be in `original\<variant>\` with exactly its listed SHA-256. A
missing file is copied from that installation first. The six runtime packages (`rtl70.bpl`,
`vcl70.bpl`, `vclx70.bpl`, `dbrtl70.bpl`, `vcldb70.bpl`, `vclactnband70.bpl`) must also carry
Borland's version information with Update 1's file versions. The other builds' files are checked
the same way. If any check fails, the build stops before anything is written.

### 2. Compile the units

Delphi 7's compiler compiles `source\` twice: once without debug information (into
`out\<variant>\Lib`) and once with it (into `out\<variant>\Lib\Debug`). It uses the same switches as Borland's own RTL makefile, with
assertions off as in Borland's shipped units. `System` is compiled first, together with `SysInit`'s
source. The other units follow, and the units that `source\` does not change come from the
installation's `Lib`, already compiled. The resource scripts (the manifests) are compiled into
`.res` files.

### 3. Build the runtime packages

Delphi 7 does not ship the project files (`.dpk`) of its six runtime packages, so the build writes
them. A Delphi package carries two resources that describe it:

- `PACKAGEINFO`: its flags, the packages it requires and the names of the units it contains. This
  is the data Delphi's own `SysUtils.GetPackageInfo` reads at run time.
- `DESCRIPTION`: its description text.

Together with the load address in the file header, that is everything a `.dpk` declares. The build
reads these values from the installation's package in `original\<variant>\Bin` and writes a `.dpk`
that lists the same units in the same order, and adds some of the new units to the `rtl` package.

The compiler then builds each package from the units compiled in step 2. The installation's compiled
units are used for the units that `source\` does not change. Borland's Delphi 7 ships two units of
its `rtl70.bpl`, `VarHlpr` and `StrHlpr` (helpers for C++Builder), neither compiled nor as source:
they exist there only inside the package. Where a variant's Delphi 7 lacks them, they are compiled
from Borland's sources of them that the other variant's Delphi 7 ships, into the package and its
`.dcp` only, as Borland's package holds them.

Two checks follow:

- No package may take in a unit that belongs to another package.
- Every other package of the installation (the IDE's `designide70.bpl`, the `dcl*70.bpl` design
  packages and so on) must find every routine it imports from the six packages. For this check the
  build reads the names in the packages' import and export tables. It reads names only, no code.

### 4. Build the DLLs

`borlndmm.dll` (the shared memory manager, FastMM4) and `FastMM_FullDebugMode.dll` are compiled
from their project files in `source\Rtl\Sys`; `FastMM_FullDebugMode64.dll`, the FullDebugMode DLL of Win64 programs, from
the same project by RAD Studio's 64-bit compiler.

### 5. Copy the sources

`source\` is copied to `out\Source\` (once, for both variants), so that the sources installed in
Delphi 7's `Source` are the ones the compiled units were made from.

### 6. Make the deltas and the manifest

For each variant, every file in `out\<variant>\Bin`, `out\<variant>\Lib` and `out\Source` is
handled in one of four ways, into `out\Patch\<variant>\`:

- **It replaces a file listed in the variant's list.** Windows' delta compression (`msdelta.dll`)
  records how it differs from that Delphi 7's file in `original\<variant>\`. For packages and DLLs it uses its
  executable mode, which allows for addresses that shift between two builds of a program, so that
  a routine that moved does not make every reference to it a difference. The result is a smaller
  delta, not a description of the code. The delta is then applied to Borland's file at once, and
  the result must equal the compiled file byte for byte. If it does not, the build fails. For each
  other build's file at that path, a second delta is made and checked the same way
  (`Delta\<path>.<the first 16 digits of that file's SHA-256>.delta`, an `alt` line in the manifest).
- **It is new to Delphi 7.** It is copied whole to `New\`.
- **It would replace a Borland file that the list does not name.** The build stops, because the
  patch would otherwise contain a Borland file's replacement whole. With `-CopyOriginal`, that
  Borland file is taken into `original\<variant>\` and the list, and the file gets a delta like the
  others.
- **It is the compiled unit of a Borland unit that this Delphi 7 ships as source only** (`Ole2` in
  Borland's Delphi 7). It is left out: no whole file compiled from Borland's sources goes into the
  patch.

Last, each variant's `manifest.txt` is written, and `patch.ps1`, this `README.md`,
`MODERNIZATION.md` and `PATCH-AUDIT.md` are copied beside the variants' folders.

## Why a rebuild does not give the same bytes

The `Source` the patch installs is the source its compiled files were made from (step 5): what they
do can be read there. What cannot be done is compiling that source again and comparing the result
with the patch's files byte for byte, because Delphi 7's compiler does not reproduce its output
exactly:

- A compiled unit records the date of the source file it was compiled from. The same source with
  another date gives other bytes.
- With the same source and the same dates, two compiles in one session give the same file, and no
  compile time is stored. Compiles in separate sessions can still differ in a few bytes of a table
  near the end of the unit (measured on `ActnList.dcu`: two or three bytes of about 26 KB).

So the patch is checked in other ways: the SHA-256 of every file before and after it is applied
(`manifest.txt`), the source installed with the compiled files, and the comparison of Borland's
files with the patched ones that [PATCH-AUDIT.md](PATCH-AUDIT.md) describes.

## Applying it

`patch.ps1` runs on the user's machine, and D7 Studio's installer runs the same script. Before it
changes anything, it:

- checks that the six packages have Update 1's versions;
- picks the variant whose manifest names, for every file it applies a delta to, the SHA-256 that
  Delphi 7's file has (its own build's or another's), and takes that file's delta;
- applies every delta of that variant in a temporary folder and checks each result's SHA-256.

Only then does it back up the Borland files into `<Delphi 7>\D7Studio\Backup` and write the new
ones. The six runtime packages are also replaced in the 32-bit system folder (`SysWOW64`) when
Delphi 7's installer put them there, as Windows looks for packages in that folder before the
`PATH`; their originals go to `Backup\System`. `patch.ps1 -Restore` puts the backup back.

A Delphi 7 whose files are not exactly those of one of the variants' Delphi 7 is refused and left
unchanged. A delta made
against one file cannot rebuild another.
