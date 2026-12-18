# Zoryn for Windows x64

Modified on 2026-12-18 from [Atlas v0.3.1](https://github.com/neondeex/atlas-filemanager/tree/80bb23883a68a55ded885fcf7a9c16ffaf686110) by the Atlas contributors. This is an independent personal build. The source and changes use AGPL-3.0-or-later. Keep LICENSE, NOTICE, notices and the matching modified source together if sharing. Upstream branding and excluded artwork remain with their owners. Zoryn uses its own folder, watermark and vault artwork.

## Start

### Windows installer

Run **Zoryn-Setup.exe** and select an empty folder. Setup defaults to `%LOCALAPPDATA%\Programs\Zoryn` for the current account. Start menu access is included. Desktop shortcut, folder context menus, Win+E and background search are optional. Leave Win+E off if another file manager uses it. The search option sets the initial preference for a fresh profile and starts a per-user helper with the app. Existing profiles can change this in Settings under Performance. Setup does not register a system service.

Installed copies store profiles, bookmarks and extension data in `%APPDATA%\Zoryn`. Finish file transfers, close Zoryn, then run a newer setup to upgrade in place. There is no online update feed for this local build. Windows Settings → Apps → Installed apps → Zoryn → Uninstall removes the installed program and shortcuts. User settings and extension data remain available for a future installation. The installer is unsigned.

### Portable ZIP

Extract the complete ZIP to a writable folder. Run **zoryn.exe**. Keep the portable marker next to it. Settings and profiles live in data/config, and caches and extensions live in data/local. Back up your own data before upgrading. Keep that directory private. Windows integrations, OS credentials and resources installed separately can persist outside it.

Open **Zoryn-Guide.html** for the Sinhala guide and searchable English command list. F1 opens interactive lessons. Ctrl+Shift+P searches commands. Ctrl+, opens settings. The source checkout contains the same guide in docs/.

## What changed

- Version 0.3.1-zoryn.7 uses a dark setup with location and integration choices. The titlebar controls sit at the top right. The sidebar has a full-width profile row with a tooltip. The first Default profile displays the Windows account name without changing its saved identity. User-defined names take priority.
- Right-click a folder or its background to open it with VS Code. Zoryn detects common Windows installations. For other locations or programs, choose **Folder apps → Add app…** and select a trusted executable that accepts a folder as an argument. Remove a custom shortcut from that submenu. These are Zoryn preferences. They do not register Windows shell commands.
- The thumbnail slider now applies immediately. Fewer simultaneous image decodes reduce peak allocations. Eco mode uses compact Windows icons and clears inactive preview and thumbnail caches after 45 seconds. Existing preferences are retained.
- The grid scales image decodes to the cache budget and the number of thumbnails across panes. Eco mode preloads one extra row on each side. Thumbnails may look softer at high zoom. Original files stay unchanged.

- Version 0.3.1-zoryn.6 opens the workspace without a welcome overlay. Getting Started is still available from the command palette. The settings categories are General, Appearance, Files, Layout and Performance. Press Ctrl+Shift+P and search for Third-party licenses to read notices offline.
- Right-click files or folders to hide or unhide them. Use View → Show hidden files in a folder or press Ctrl+. to reveal hidden items. The context menu uses the available window height.
- Ctrl+Alt+C puts PDF, DOCX, TXT and HTML first where supported. Chrome or Edge in Program Files can print extracted text to PDF in a temporary profile. The text export omits styles and images. Reading PDF text needs Windows OCR.

- Version 0.3.1-zoryn.5 opens Home in fresh sessions and new tabs. Click **Home** in Places or press **Ctrl+T** to see This PC, drives and common folders. Click **User folder** to open the previous Home directory. A saved session or an explicit launch path still takes priority. Select a specific folder or drive before pasting files.
- Use Refresh or F5 after connecting a device. Storage data comes from the Windows account running the app. Some drives can appear without capacity information. A usage bar turns red above 90% full.
- Zoryn lets Windows manage buffering on the same drive, including files of 4 GiB or larger. It checks the destination volume for block cloning support before attempting a clone. Large file copies still check cancellation at every native callback, with progress notifications limited to about 20 per second plus the final update.
- Copying a new folder reuses its preflight file list when possible. Multi-selection checks for selected parent folders using an index. Renaming, merging, moving and resolving conflicts retain their usual behavior.
- Zoryn uses a monochrome folder without lettering for the Windows app, installer and onboarding. The 16 file and folder icons keep their colors. Zoryn now decodes each icon size on first use and shares it across windows and themes. Windows shell icons, custom folder icons, previews and downloaded icon themes still take precedence when selected. To see the new defaults, use Zoryn Graphite and **Settings → Appearance → File icons → Follow theme**.
- Native Rust and GPUI with the default upstream feature set, including provider host, RAR, 7z and Windows cleanup. The launcher and search process have separate Windows identities. Internal crate names and provider filenames are retained for protocol compatibility.
- Fresh profiles use Zoryn Graphite. The file list has blue folders. The extension manager remains available on demand.
- New profiles start with Eco mode enabled, animations off and a 16 MB thumbnail cache. Total memory also includes the UI, file lists, previews and other work. Windows can manage background power use. A smaller cache may need to reload thumbnails during long scrolling sessions.
- Automatic recursive folder sizing starts off. To restore it, enable **Settings → Files → Show folder sizes**. With the indexer unavailable, this option can cause large directory scans. Upgrades preserve existing settings. For the same defaults on an existing profile, turn off Show folder sizes and set the thumbnail cache to 32 MB under Performance.
- First use of Goto builds a local index. The two unconditional startup walks were removed. The first Ctrl+K query can therefore take longer. A separate drive indexer ships with the app. Enable **Start search indexer on launch** under Performance and restart to use it. An already running helper may continue until sign-out. Raw NTFS features can require privileges. Normal folder search works without it.
- The app does not register a service, take over folders or change Win+E during packaging. Those shell choices affect all of Windows. Leave them off when another manager owns them. Reverse them before moving the app folder.
- Portable builds do not receive Microsoft Store updates or Store activation. This uses the standard local Cargo build described in the upstream build-editions documentation. No Store licensing data is copied. The unsigned executable may trigger Windows reputation warnings.
- Cloud and icon providers are included. The optional remote service, codecs, WinFsp mounts and format engines still need the relevant access or software. The driver is not installed by this package. Full functionality depends on the environment. Test vaults and cleanup with disposable copies before using them on important files.

## Rebuild

The repository root contains the modified source. The Git base is 80bb23883a68a55ded885fcf7a9c16ffaf686110. Build on x64 Windows with Rust 1.97.1 MSVC, Visual Studio 2022 C++ Build Tools, Windows 11 SDK 26100 and LLVM with libclang. Use the following from PowerShell in the repository root.

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\scripts\build-zoryn.ps1
```

For the installer, install Inno Setup 6.7 and use the same command with `-Installer`. This produces `dist\Zoryn-Setup.exe` from a clean stage, excluding the portable marker and any saved profiles. Keep the stable AppId in `packaging/windows/zoryn.iss` for upgrades. The optional `scripts/test-zoryn-installer.ps1` performs a real current-user install, reinstall and uninstall on a clean test account. It checks the desktop and Start shortcuts, folder context menus and search preference. It leaves Win+E untouched.

The script uses the local Rust toolchain in target/rustup when present, or cargo on PATH. Initial downloads need network access. Use -Offline once Cargo and the pinned rclone archive are cached. The first build can take several minutes and several GB of scratch space. The release profile preserves size optimization for UI code and speed optimization for NTFS, image and core code. It omits debug symbols and uses eight code generation units without cross-crate LTO to limit linker memory. The output goes under dist. Each build creates a clean ZIP and a new extracted folder so previously used portable data is never packaged.

Recreate the vector artwork and Windows ICO with `powershell.exe -STA -File scripts/zoryn-icon.ps1`. Then run `node scripts/zoryn-guide.cjs` to regenerate the offline guide with the matching logo. The generated assets are included. Run `scripts/preview-zoryn-icons.ps1` to check the icons against both backgrounds and inspect the embedded small sizes. Upstream scripts and store packaging use upstream names. Use build-zoryn.ps1 for this fork.

## Check performance locally

Run `scripts/test-zoryn.ps1 -Zip dist/Zoryn-0.3.1-zoryn.7-x64.zip -InspectUI` to exercise a small sample folder, the guide and a light-theme restart. For a larger directory, run the command below from PowerShell with two local release archives and no existing app windows.

```powershell
.\scripts\measure-zoryn.ps1 -Archives @('dist\Zoryn-0.3.1-zoryn.6-x64.zip','dist\Zoryn-0.3.1-zoryn.7-x64.zip') -Rounds 2
```

The comparison opens the same Cargo registry folder with fresh portable profiles and onboarding dismissed. Supply `-Folder` to change the directory. It alternates launch order and measures CPU time across all logical processors for the first eight seconds and a subsequent six seconds. Each memory sample is the private working set in MiB for the main process. Window size, GPU drivers, other activity, caching, file types and folder contents can affect results. The test leaves isolated copies under target.

Add `-ScrollGrid -Folder 'D:\Samples\Pictures'` with your own image directory to test thumbnail loading. This mode opens a 150 px grid and sends 22 wheel events to the test window. It measures the opening and scrolling interval together, then samples CPU and memory for six more seconds after scrolling stops.
