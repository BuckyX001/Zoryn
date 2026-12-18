//! Shared file icons. Decode only the specific sizes used by visible entries.
use std::collections::HashMap;
use std::sync::Arc;

use gpui::RenderImage;

use crate::assets::builtin_tiers;
use crate::icon_theme::MultiResIcon;
use crate::ui::icons::FileTypeIcon;

const ALL_ICONS: &[FileTypeIcon] = &[
    FileTypeIcon::Folder,
    FileTypeIcon::File,
    FileTypeIcon::Document,
    FileTypeIcon::Pdf,
    FileTypeIcon::Image,
    FileTypeIcon::Audio,
    FileTypeIcon::Video,
    FileTypeIcon::Code,
    FileTypeIcon::Python,
    FileTypeIcon::Archive,
    FileTypeIcon::Presentation,
    FileTypeIcon::Text,
    FileTypeIcon::Spreadsheet,
    FileTypeIcon::Link,
    FileTypeIcon::Font,
    FileTypeIcon::Config,
];

#[derive(Clone)]
pub(crate) struct BuiltinIconCache {
    textures: Arc<HashMap<FileTypeIcon, Arc<MultiResIcon>>>,
}

impl BuiltinIconCache {
    pub(crate) fn new() -> Self {
        let textures = ALL_ICONS
            .iter()
            .map(|&kind| {
                let pngs = builtin_tiers(kind.path()).expect("built-in icon has all tiers");
                let icon = MultiResIcon::Embedded {
                    pngs,
                    images: Default::default(),
                };
                (kind, Arc::new(icon))
            })
            .collect();
        Self { textures: Arc::new(textures) }
    }

    #[inline]
    pub(crate) fn multi_for(&self, icon: FileTypeIcon) -> Arc<MultiResIcon> {
        self.textures
            .get(&icon)
            .unwrap_or_else(|| &self.textures[&FileTypeIcon::File])
            .clone()
    }
}

pub(crate) fn decode_png(bytes: &[u8]) -> Arc<RenderImage> {
    let mut pixels = image::load_from_memory_with_format(bytes, image::ImageFormat::Png)
        .expect("validated embedded PNG")
        .into_rgba8();
    let edge = pixels.width() as usize;
    for pixel in pixels.pixels_mut() {
        pixel.0.swap(0, 2);
    }
    super::icon_loader::bleed_straight_edges(pixels.as_mut(), edge);
    Arc::new(RenderImage::new(vec![image::Frame::new(pixels)]))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn loads_only_requested_tiers_and_reuses_them_across_windows() {
        let cache = BuiltinIconCache::new();
        let other = cache.clone();
        for &kind in ALL_ICONS {
            let icon = cache.multi_for(kind);
            let MultiResIcon::Embedded { images, .. } = &*icon else {
                panic!("expected lazy icon");
            };
            for (i, edge) in [32, 64, 128, 256].into_iter().enumerate() {
                assert!(images[i].get().is_none());
                let texture = icon.for_size_at_scale(edge as f32 / 2., 1.);
                assert_eq!(texture.size(0).width.0, edge);
                assert_eq!(texture.size(0).height.0, edge);
                let again = other.multi_for(kind).for_size_at_scale(edge as f32 / 4., 2.);
                assert!(Arc::ptr_eq(&texture, &again));
            }
        }
    }
}
