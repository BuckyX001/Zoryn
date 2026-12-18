# Zoryn

A Windows x64 file manager written in Rust with GPUI. Browse drives, work in tabs and split panes, preview documents and open folders in your preferred editor.

![Zoryn icon](crates/atlas-ui/assets/icons/zoryn.png)

## Start

Run Zoryn-Setup.exe for a per-user installation or extract the entire portable archive. Press Ctrl+, to customize the workspace and Ctrl+Shift+P to search commands. Right-click a folder and choose **Folder apps** to add an application that accepts directory paths.

## Build on Windows

Use Rust 1.97.1 MSVC, Visual Studio C++ Build Tools, Windows SDK, LLVM and Inno Setup 6.7. See [the build guide](ZORYN.md) for details, tests, integrations and optional components.

~~~powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts/build-zoryn.ps1 -Installer
~~~

## Attribution

Zoryn is an independent modification of [Atlas 0.3.1](https://github.com/neondeex/atlas-filemanager/tree/80bb23883a68a55ded885fcf7a9c16ffaf686110), modified on 2026-12-18. It is licensed under AGPL-3.0-or-later. See [LICENSE](LICENSE), [NOTICE](NOTICE) and [third-party notices](legal/THIRD-PARTY-NOTICES.txt). Third-party assets retain their respective licenses. Keep corresponding source available alongside distributed binaries.
