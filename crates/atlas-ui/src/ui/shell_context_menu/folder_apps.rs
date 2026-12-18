use super::{App, AtlasIcon, Context, CtxRow, UiNativeItem};
use std::path::{Path, PathBuf};
use std::sync::LazyLock;

pub(super) const FOLDER_APPS_GROUP: u32 = u32::MAX - 6;

static CODE: LazyLock<Option<PathBuf>> = LazyLock::new(|| {
    [
        ("LOCALAPPDATA", "Programs/Microsoft VS Code/Code.exe"),
        ("ProgramFiles", "Microsoft VS Code/Code.exe"),
        ("ProgramFiles(x86)", "Microsoft VS Code/Code.exe"),
        ("LOCALAPPDATA", "Programs/Microsoft VS Code Insiders/Code - Insiders.exe"),
    ]
    .into_iter()
    .filter_map(|(root, suffix)| std::env::var_os(root).map(|v| PathBuf::from(v).join(suffix)))
    .find(|p| p.is_absolute() && p.is_file())
});

pub(super) fn eligible(path: &Path) -> bool {
    path.is_absolute()
        && !atlas_core::vault::is_private_path(path)
        && !atlas_core::vault::live::is_private(path)
}

pub(super) fn duplicate_code(item: &UiNativeItem) -> bool {
    CODE.is_some() && (item.verb.as_deref().is_some_and(|v| v.eq_ignore_ascii_case("VSCode"))
        || matches!(item.title.replace('&', "").trim(), "Open with Code" | "Open with VS Code"))
}

fn valid_exe(path: &Path) -> bool {
    path.is_absolute() && path.extension().is_some_and(|ext| ext.eq_ignore_ascii_case("exe"))
}

fn same_app(left: &Path, right: &Path) -> bool {
    left == right || left.to_string_lossy().replace('/', "\\")
        .eq_ignore_ascii_case(&right.to_string_lossy().replace('/', "\\"))
}

#[derive(Clone)]
pub(super) enum FolderAction {
    Open(PathBuf),
    Add,
    Remove(PathBuf),
}

impl FolderAction {
    pub(super) fn label(&self) -> String {
        let name = |p: &Path| p.file_stem().unwrap_or_default().to_string_lossy().into_owned();
        match self {
            Self::Open(p) if CODE.as_ref() == Some(p) => "Open with VS Code".into(),
            Self::Open(p) => format!("Open with {}", name(p)),
            Self::Add => "Add app…".into(),
            Self::Remove(p) => format!("Remove {}", name(p)),
        }
    }

    pub(super) fn icon(&self) -> AtlasIcon {
        match self {
            Self::Open(_) => AtlasIcon::AppWindow,
            Self::Add => AtlasIcon::Plus,
            Self::Remove(_) => AtlasIcon::Minus,
        }
    }
}

impl App {
    pub(super) fn folder_actions(&self, manage: bool) -> impl Iterator<Item = FolderAction> + '_ {
        let first = if manage {
            Some(FolderAction::Add)
        } else {
            CODE.clone().map(FolderAction::Open)
        };
        first.into_iter().chain(self.state.settings.folder_apps.iter().filter_map(move |app| {
            if manage {
                Some(FolderAction::Remove(app.clone()))
            } else if valid_exe(app) && !CODE.as_ref().is_some_and(|code| same_app(code, app)) {
                Some(FolderAction::Open(app.clone()))
            } else {
                None
            }
        }))
    }

    pub(super) fn append_folder_apps(&self, rows: &mut Vec<CtxRow>, active: Option<u32>) {
        rows.extend(self.folder_actions(false).map(CtxRow::FolderAction));
        rows.push(CtxRow::Native {
            id: FOLDER_APPS_GROUP,
            title: "Folder apps".into(),
            icon: None,
            depth: 0,
            submenu: true,
            expanded: active == Some(FOLDER_APPS_GROUP),
            disabled: false,
            is_default: false,
        });
    }

    pub(super) fn run_folder_action(&mut self, action: FolderAction, cx: &mut Context<Self>) {
        let Some(folder) = self.ctx_menu.as_ref().filter(|m| m.folder_target)
            .and_then(|m| m.paths.first()).filter(|p| eligible(p)).cloned() else { return };
        self.close_ctx_menu(cx);
        match action {
            FolderAction::Add => {
                cx.spawn(async move |this, cx| {
                    let Some(file) = rfd::AsyncFileDialog::new()
                        .set_title("Choose an application that opens folders")
                        .add_filter("Windows application", &["exe"]).pick_file().await else { return };
                    let path = file.path().to_path_buf();
                    let _ = this.update(cx, |app, cx| {
                        if !valid_exe(&path) || !eligible(&path) {
                            app.toast_error("Choose a Windows application (.exe) outside a vault.".into());
                        } else if CODE.iter().chain(&app.state.settings.folder_apps)
                            .any(|existing| same_app(existing, &path)) {
                            app.toast_info("This app is already on the folder menu.".into());
                        } else {
                            app.state.settings.folder_apps.push(path);
                            app.commit_settings();
                            app.toast_info("Added to the folder menu.".into());
                        }
                        cx.notify();
                    });
                }).detach();
            }
            FolderAction::Remove(path) => {
                self.state.settings.folder_apps.retain(|p| p != &path);
                self.commit_settings();
                cx.notify();
            }
            FolderAction::Open(exe) if valid_exe(&exe) => {
                cx.spawn(async move |this, cx| {
                    let result = cx.background_executor().spawn(async move {
                        // A single literal folder argument, without shell interpretation.
                        let mut cmd = std::process::Command::new(&exe);
                        if CODE.as_ref() == Some(&exe) {
                            cmd.env_remove("ELECTRON_RUN_AS_NODE").env_remove("VSCODE_CWD");
                        }
                        cmd.arg(folder).spawn().map(|_| ())
                    }).await;
                    if let Err(error) = result {
                        let _ = this.update(cx, |app, cx| {
                            app.toast_error(format!("Could not open folder · {error}"));
                            cx.notify();
                        });
                    }
                }).detach();
            }
            _ => {}
        }
    }
}
