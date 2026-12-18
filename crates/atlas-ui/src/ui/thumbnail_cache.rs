//! Byte-budgeted LRU. Reads promote entries, including reads from canvas paint.
use std::cell::RefCell;
use std::path::{Path, PathBuf};

use super::thumbs::ThumbState;

pub(crate) struct ThumbnailCache {
    inner: RefCell<Cache<ThumbState>>,
    retired: RefCell<Vec<std::sync::Arc<gpui::RenderImage>>>,
}

struct Cache<V> {
    entries: lru::LruCache<PathBuf, (V, usize)>,
    bytes: usize,
    budget: usize,
}

impl<V> Cache<V> {
    fn new(budget: usize) -> Self {
        Self {
            entries: lru::LruCache::unbounded(),
            bytes: 0,
            budget,
        }
    }

    fn insert(&mut self, key: PathBuf, value: V, bytes: usize, mut retire: impl FnMut(V)) {
        if let Some((old, previous)) = self.entries.pop(&key) {
            retire(old);
            self.bytes = self.bytes.saturating_sub(previous);
        }
        // An image larger than the entire budget must not flush the hot cache.
        if bytes > self.budget {
            return;
        }
        while self.bytes.saturating_add(bytes) > self.budget {
            let Some((_, (old, evicted))) = self.entries.pop_lru() else {
                break;
            };
            retire(old);
            self.bytes = self.bytes.saturating_sub(evicted);
        }
        self.bytes += bytes;
        self.entries.put(key, (value, bytes));
    }
}

impl ThumbnailCache {
    pub(crate) fn new(megabytes: usize) -> Self {
        Self {
            inner: RefCell::new(Cache::new(megabytes.clamp(1, 4096) * 1024 * 1024)),
            retired: RefCell::default(),
        }
    }

    pub(crate) fn contains_key(&self, path: &Path) -> bool {
        self.inner.borrow_mut().entries.get(path).is_some()
    }

    pub(crate) fn set_budget_mb(&self, megabytes: usize) {
        let mut cache = self.inner.borrow_mut();
        cache.budget = megabytes.clamp(1, 4096) * 1024 * 1024;
        while cache.bytes > cache.budget {
            let Some((_, (old, bytes))) = cache.entries.pop_lru() else {
                break;
            };
            self.retire_state(old);
            cache.bytes = cache.bytes.saturating_sub(bytes);
        }
    }

    pub(crate) fn get(&self, path: &Path) -> Option<ThumbState> {
        self.inner
            .borrow_mut()
            .entries
            .get(path)
            .map(|(value, _)| value.clone())
    }

    pub(crate) fn insert(&self, path: PathBuf, state: ThumbState) {
        let bytes = match &state {
            ThumbState::Ready(image) => {
                let size = image.size(0);
                (u32::from(size.width) as usize)
                    .saturating_mul(u32::from(size.height) as usize)
                    .saturating_mul(4)
            }
            _ => 0,
        };
        // Charge keys and failed/loading sentinels too, to bound non-image entries.
        let cost = bytes
            .saturating_add(path.as_os_str().len().saturating_mul(2))
            .saturating_add(128);
        self.inner.borrow_mut().insert(path, state, cost, |old| self.retire_state(old));
    }

    fn retire_state(&self, old: ThumbState) {
        if let ThumbState::Ready(image) = old {
            self.retire(image);
        }
    }

    pub(crate) fn retire(&self, image: std::sync::Arc<gpui::RenderImage>) {
        self.retired.borrow_mut().push(image);
    }

    /// The renderer owns a separate sprite atlas. Release its entries before
    /// painting the next frame, while the window is available.
    pub(crate) fn release_retired(&self, window: &mut gpui::Window) {
        for image in self.retired.borrow_mut().drain(..) {
            let _ = window.drop_image(image);
        }
    }

    pub(crate) fn remove(&self, path: &Path) {
        let mut cache = self.inner.borrow_mut();
        if let Some((old, bytes)) = cache.entries.pop(path) {
            self.retire_state(old);
            cache.bytes = cache.bytes.saturating_sub(bytes);
        }
    }

    pub(crate) fn clear(&self) {
        let mut cache = self.inner.borrow_mut();
        while let Some((_, (old, _))) = cache.entries.pop_lru() {
            self.retire_state(old);
        }
        cache.bytes = 0;
    }
}

#[cfg(test)]
mod tests {
    use super::Cache;

    #[test]
    fn evicts_cold_entries_by_bytes_and_preserves_promoted_entries() {
        let mut cache = Cache::new(10);
        let mut evicted = Vec::new();
        cache.insert("a".into(), 1, 4, |v| evicted.push(v));
        cache.insert("b".into(), 2, 4, |v| evicted.push(v));
        cache.entries.get(std::path::Path::new("a"));
        cache.insert("c".into(), 3, 5, |v| evicted.push(v));
        assert!(cache.entries.contains(std::path::Path::new("a")));
        assert!(!cache.entries.contains(std::path::Path::new("b")));
        assert_eq!(cache.bytes, 9);
        cache.insert("oversized".into(), 4, 11, |v| evicted.push(v));
        assert_eq!(cache.entries.len(), 2);
        cache.insert("a".into(), 5, 2, |v| evicted.push(v));
        assert_eq!(evicted, [2, 1]);
        assert_eq!(cache.bytes, 7);
    }
}
