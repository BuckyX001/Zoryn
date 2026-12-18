//! Home is a virtual location. All disk I/O belongs to the shared drive worker.
use crate::app::App;
use crate::ui::icons::{duotone_icon, icon, AtlasIcon};
use crate::ui::rem_px as unit;
use atlas_core::fs::mounts::{self, DriveInfo};
use atlas_core::util::display::format_size;
use atlas_model::pane::TabId;
use gpui::prelude::*;
use gpui::{div, px, relative, AnyElement, ColorExt as _, Context, FontWeight, SharedString, Window};
use gpui_component::{h_flex, v_flex, ActiveTheme, ElementExt};

fn drive_title(drive: &DriveInfo) -> String {
    let path = drive.mount_point.to_string_lossy();
    let root = path.trim_end_matches('\\');
    if drive.label.is_empty() || drive.label.trim_end_matches('\\') == root {
        let kind = if drive.is_system {
            "Windows"
        } else if drive.is_removable {
            "USB drive"
        } else if drive.total_bytes == 0 {
            "Drive"
        } else {
            "Local Disk"
        };
        format!("{kind} ({root})")
    } else {
        format!("{} ({root})", drive.label)
    }
}

fn card_width(width: f32, min: f32, max_cols: usize) -> f32 {
    let columns = (((width + 12.) / (min + 12.)).floor() as usize).clamp(1, max_cols);
    ((width + 12.) / columns as f32 - 13.).floor().max(1.)
}

impl App {
    pub(crate) fn render_home(
        &self,
        pane: TabId,
        window: &mut Window,
        cx: &mut Context<Self>,
    ) -> AnyElement {
        let theme = cx.theme();
        let (fg, muted, border, accent, danger) = (
            theme.foreground, theme.muted_foreground, theme.border, theme.accent, theme.danger,
        );
        let chrome = self.render_crumb_strip(
            pane, &cx.entity(), fg, muted, border, theme.secondary.opacity(0.18), cx,
        );
        let scale = f32::from(window.rem_size()) / crate::ui::BASE_PX;
        let width = self.state.tab_states.get(&pane)
            .map_or(960., |state| state.last_pane_width / scale.max(0.1));
        let pad = if width < 480. { 12. } else { 28. };
        let available = (width - 2. * pad - 10.).max(1.);
        let drives = mounts::list_drives();
        let drive_w = card_width(available, 270., drives.len().clamp(1, 3));
        let folder_w = card_width(available, 176., 3);
        let hover = fg.opacity(0.075);
        let surface = fg.opacity(0.035);
        let subhead = |title: &'static str| {
            div().flex_none().text_size(unit(15.)).font_weight(FontWeight::SEMIBOLD)
                .text_color(fg).child(title)
        };

        let mut header = h_flex().w_full().flex_none().items_center().gap(unit(10.))
            .child(div().flex_1().min_w(px(0.)).overflow_hidden().whitespace_nowrap()
                .text_size(unit(25.)).font_weight(FontWeight::SEMIBOLD).child("This PC"));
        if let Some(user) = dirs::home_dir().filter(|_| available >= 350.) {
            header = header.child(h_flex().id("home-user").items_center().gap(unit(7.))
                .px_3().h(unit(32.)).rounded(unit(8.)).cursor_pointer().text_size(unit(13.))
                .hover(move |s| s.bg(hover))
                .child(icon(AtlasIcon::UserSwitch, 16., muted)).child("User folder")
                .on_click(cx.listener(move |app, _, _, cx| {
                    app.navigate(pane, user.clone());
                    app.flush_dirty_panes(cx);
                })));
        }
        header = header.child(h_flex().id("home-refresh").items_center().justify_center()
            .h(unit(32.)).px_2().rounded(unit(8.)).gap(unit(7.)).border_1()
            .border_color(border).cursor_pointer().text_size(unit(13.))
            .hover(move |s| s.bg(hover))
            .child(icon(AtlasIcon::ArrowClockwise, 16., fg))
            .when(available >= 230., |row| row.child("Refresh"))
            .on_click(cx.listener(move |app, _, _, cx| {
                app.state.focused_tile = pane;
                mounts::refresh_drives();
                cx.notify();
            })));

        let count = drives.len();
        let mut tiles = h_flex().items_start().w_full().flex_none().flex_wrap().gap(unit(12.));
        if drives.is_empty() {
            let message = if mounts::drive_revision() == 0 {
                "Looking for drives…"
            } else {
                "No drives found. Connect a drive and refresh."
            };
            tiles = tiles.child(div().text_color(muted).child(message));
        }
        for drive in drives {
            let fraction = drive.used_fraction();
            let bar = if fraction > 0.90 { danger } else { accent };
            let path = drive.mount_point.clone();
            let title = drive_title(&drive);
            let kind = crate::ui::sidebar::drive_icon(&drive);
            let usage = if drive.total_bytes > 0 {
                format!("{} free of {}", format_size(drive.available_bytes), format_size(drive.total_bytes))
            } else {
                "Capacity unavailable".to_owned()
            };
            let tile = v_flex().id(SharedString::from(format!("drive-card-{}", path.display())))
                .w(unit(drive_w)).flex_none().p(unit(16.)).rounded(unit(12.))
                .bg(surface).border_1().border_color(border).gap(unit(14.))
                .cursor_pointer().hover(move |s| s.bg(hover).border_color(accent.opacity(0.65)))
                .child(h_flex().w_full().items_center().gap(unit(12.))
                    .child(h_flex().size(unit(42.)).flex_none().items_center().justify_center()
                        .rounded(unit(10.)).bg(bar.opacity(0.13)).child(duotone_icon(kind, 27., bar)))
                    .child(v_flex().min_w(px(0.)).flex_1().gap(unit(3.))
                        .child(div().truncate().text_size(unit(15.)).font_weight(FontWeight::SEMIBOLD).child(title))
                        .child(div().truncate().text_color(muted).text_size(unit(12.)).child(usage))))
                .child(div().w_full().h(unit(6.)).rounded_full().overflow_hidden().bg(fg.opacity(0.11))
                    .child(div().h_full().rounded_full().bg(bar).w(gpui::DefiniteLength::Relative(relative(fraction)))))
                .when(drive.total_bytes > 0, |tile| {
                    tile.child(h_flex().w_full().items_center().justify_between()
                        .text_color(muted).text_size(unit(12.))
                        .child(format!("{} used", format_size(drive.total_bytes.saturating_sub(drive.available_bytes))))
                        .child(div().text_color(bar).font_weight(FontWeight::SEMIBOLD)
                            .child(format!("{:.0}%", 100. * fraction))))
                })
                .on_click(cx.listener(move |app, _, _, cx| {
                    app.navigate(pane, path.clone());
                    app.flush_dirty_panes(cx);
                }));
            tiles = tiles.child(tile);
        }

        let mut folders = h_flex().w_full().flex_none().flex_wrap().gap(unit(12.));
        for (label, path, glyph, color) in [
            ("Desktop", dirs::desktop_dir(), AtlasIcon::Monitor, 0x438AF4),
            ("Downloads", dirs::download_dir(), AtlasIcon::Download, 0x12AF8B),
            ("Documents", dirs::document_dir(), AtlasIcon::TextFile, 0x6089EA),
            ("Pictures", dirs::picture_dir(), AtlasIcon::Image, 0x9B71ED),
            ("Music", dirs::audio_dir(), AtlasIcon::Audio, 0xEC548B),
            ("Videos", dirs::video_dir(), AtlasIcon::Video, 0x7573ED),
        ] {
            let Some(path) = path else { continue };
            let tint = gpui::rgb_to_hsla(gpui::rgb(color));
            folders = folders.child(h_flex().id(SharedString::from(format!("home-{label}")))
                .w(unit(folder_w)).h(unit(64.)).flex_none().items_center().gap(unit(11.))
                .px(unit(14.)).border_1().border_color(border).rounded(unit(10.))
                .cursor_pointer().hover(move |s| s.bg(hover))
                .child(h_flex().size(unit(34.)).flex_none().items_center().justify_center()
                    .bg(tint.opacity(0.12)).rounded(unit(8.)).child(duotone_icon(glyph, 21., tint)))
                .child(div().flex_1().min_w(px(0.)).truncate().font_weight(FontWeight::MEDIUM).child(label))
                .child(icon(AtlasIcon::CaretRight, 13., muted))
                .on_click(cx.listener(move |app, _, _, cx| {
                    app.navigate(pane, path.clone());
                    app.flush_dirty_panes(cx);
                })));
        }

        let body = v_flex().id(SharedString::from(format!("home-body-{}", pane.0)))
            .w_full().flex_1().min_h(px(0.)).overflow_y_scroll().p(unit(pad))
            .gap(unit(24.)).text_size(unit(14.)).text_color(fg)
            .child(header)
            .child(v_flex().flex_none().w_full().gap(unit(12.))
                .child(h_flex().items_center().gap(unit(8.)).child(subhead("Devices and drives"))
                    .child(div().rounded_full().px_2().text_size(unit(12.)).text_color(muted)
                        .bg(fg.opacity(0.075)).child(count.to_string())))
                .child(tiles))
            .child(v_flex().flex_none().w_full().gap(unit(12.)).pb_4()
                .child(subhead("Folders")).child(folders));

        v_flex().size_full().overflow_hidden().child(chrome).child(body)
            .on_prepaint_child(crate::ui::root::pane_bounds_recorder(pane, &cx.entity()))
            .into_any_element()
    }
}
