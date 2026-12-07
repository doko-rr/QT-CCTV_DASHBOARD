use std::collections::HashMap;
use std::path::{Path, PathBuf};

use serde::Deserialize;

#[derive(Debug, Default, Deserialize)]
struct StreamsManifest {
    #[serde(default)]
    cameras: HashMap<String, StreamOverride>,
}

#[derive(Debug, Default, Clone, Deserialize)]
pub struct StreamOverride {
    #[serde(default)]
    pub use_rtsp: bool,
    #[serde(default)]
    pub rtsp_main: String,
    #[serde(default)]
    pub rtsp_sub: String,
}

/// Discovers local demo video files in `videos/` and optional RTSP overrides in `videos/streams.json`.
#[derive(Debug, Clone)]
pub struct VideoMediaCatalog {
    videos_dir: PathBuf,
    files_by_stem: HashMap<String, String>,
    ordered_urls: Vec<String>,
    rtsp_overrides: HashMap<String, StreamOverride>,
}

impl VideoMediaCatalog {
    const SUPPORTED_EXTENSIONS: &'static [&'static str] = &["mp4", "mkv", "webm", "avi", "mov"];

    pub fn load_default() -> Self {
        let videos_dir = resolve_workspace_subdir("videos");
        Self::from_dir(videos_dir)
    }

    pub fn from_dir(videos_dir: PathBuf) -> Self {
        let mut files_by_stem = HashMap::new();
        let mut ordered_urls = Vec::new();

        if let Ok(entries) = std::fs::read_dir(&videos_dir) {
            let mut paths: Vec<PathBuf> = entries
                .filter_map(|e| e.ok().map(|item| item.path()))
                .filter(|p| p.is_file() && has_video_extension(p))
                .collect();
            paths.sort();

            for path in paths {
                let url = path_to_file_url(&path);
                if let Some(stem) = path.file_stem().and_then(|s| s.to_str()) {
                    let normalized = normalize_key(stem);
                    files_by_stem.insert(normalized.clone(), url.clone());
                    if let Some(stripped) = normalized.strip_prefix("cam") {
                        files_by_stem.insert(stripped.to_string(), url.clone());
                    }
                }
                ordered_urls.push(url);
            }
        }

        let rtsp_overrides = load_streams_manifest(&videos_dir.join("streams.json"));

        Self {
            videos_dir,
            files_by_stem,
            ordered_urls,
            rtsp_overrides,
        }
    }

    pub fn videos_dir_display(&self) -> String {
        self.videos_dir.to_string_lossy().to_string()
    }

    pub fn resolve_local_video_url(&self, camera_id: &str, fallback_index: usize) -> String {
        let key = normalize_key(camera_id);
        if let Some(exact) = self.files_by_stem.get(&key) {
            return exact.clone();
        }
        if self.ordered_urls.is_empty() {
            return String::new();
        }
        self.ordered_urls[fallback_index % self.ordered_urls.len()].clone()
    }

    pub fn rtsp_override(&self, camera_id: &str) -> Option<&StreamOverride> {
        self.rtsp_overrides.get(camera_id)
    }
}

pub fn ensure_snapshots_dir_url() -> String {
    let dir = resolve_workspace_subdir("snapshots");
    let _ = std::fs::create_dir_all(&dir);
    path_to_file_url(&dir)
}

fn resolve_workspace_subdir(name: &str) -> PathBuf {
    if let Ok(cwd) = std::env::current_dir() {
        let candidate = cwd.join(name);
        if candidate.exists() {
            return candidate;
        }
    }
    if let Ok(exe) = std::env::current_exe() {
        for ancestor in exe.ancestors().skip(1).take(4) {
            let candidate = ancestor.join(name);
            if candidate.exists() {
                return candidate;
            }
        }
    }
    std::env::current_dir()
        .unwrap_or_else(|_| PathBuf::from("."))
        .join(name)
}

fn has_video_extension(path: &Path) -> bool {
    path.extension()
        .and_then(|ext| ext.to_str())
        .map(|ext| {
            let lower = ext.to_ascii_lowercase();
            VideoMediaCatalog::SUPPORTED_EXTENSIONS.contains(&lower.as_str())
        })
        .unwrap_or(false)
}

fn normalize_key(input: &str) -> String {
    input
        .chars()
        .filter(|c| c.is_ascii_alphanumeric())
        .map(|c| c.to_ascii_lowercase())
        .collect()
}

fn load_streams_manifest(path: &Path) -> HashMap<String, StreamOverride> {
    let Ok(content) = std::fs::read_to_string(path) else {
        return HashMap::new();
    };
    serde_json::from_str::<StreamsManifest>(&content)
        .map(|m| m.cameras)
        .unwrap_or_default()
}

fn path_to_file_url(path: &Path) -> String {
    let abs = std::fs::canonicalize(path).unwrap_or_else(|_| path.to_path_buf());
    let raw = abs.to_string_lossy().replace('\\', "/");
    let clean = raw.strip_prefix("//?/").unwrap_or(&raw);
    if clean.starts_with('/') {
        format!("file://{clean}")
    } else {
        format!("file:///{clean}")
    }
}
