# Player

## Introduction

**Player** (bundle name: `com.ohos.players`) is a pre-installed **system application** in OpenHarmony standard system, providing media list browsing, audio/video playback, playlist management, and search capabilities across phone and tablet devices.

This is a system pre-installed application. Users can enter the Player from the desktop icon, File Manager's "Open with" action, and other entry points.

This project is a multi-product project. Both products share the bundle name, signing material, and the `AppScope` application-level configuration:

| product   | Device form   | Source directories            | Documentation                                |
| --------- | ------------- | ----------------------------- | -------------------------------------------- |
| `default` | Phone, Tablet | `product/default/`, `common/` | This document                                |
| `pc`      | 2in1          | `product/pc/`                 | [docs/README_pc_en.md](docs/README_pc_en.md) |

Unless otherwise stated, the rest of this document describes the `default` product.

### Core Capabilities

**Media List Browsing**
- Automatically scans audio and video files on the device, supporting media library, public storage, and user file scanning strategies.
- Real-time progress bar during batch import; progress notifications in background and lock-screen scenarios.
- Category tabs (All / Music / Video) with switchable grid and list layouts; sorting by size, time, or name.
- Thumbnail display for audio/video (video first frame / audio cover art); font and scaling follow system settings.
- Single-item deletion, multi-selection deletion, and swipe-to-select deletion.

**Audio / Video Playback**
- Local path playback with auto-play; tap an audio/video file to enter the corresponding playback page.
- Playback modes: Sequential, List Loop, Single Loop, Shuffle.
- Multi-speed playback with audio-video sync for video and noise-free audio.
- Automatic landscape/portrait adaptation for video without interruption; audio page supports collapsing to a mini-player bar.
- Gesture controls for brightness and volume; long-press for temporary speed boost.
- Control center (AVSession) displays cover art and playback controls, supporting background audio playback with notification bar.
- Picture-in-Picture (PiP) floating window for video playback, supporting split-screen mode.
- Auto-pause/resume on incoming calls; auto-pause/resume video on screen lock.
- Supports direct playback from File Manager's "Open with" action.

**Playlist Management**
- Create multiple named playlists with independent track maintenance.
- Multi-selection deletion and long-press drag-to-reorder within playlists.
- Playlist resume: audio playback progress is preserved after process termination.

**Search**
- Home page search entry; search scope covers all scanned media files in the library, with fuzzy keyword matching by file name and artist name (with pinyin-initial support for Chinese) via in-memory inverted index for efficient retrieval.
- Results sorted by relevance score with highlighted matches; tap to navigate to the corresponding playback page.

## Architecture

The Player adopts a layered and modular design, organizing code by product form, business features, and common capabilities, as illustrated below:
![Architecture](docs/figures/Player_en.png)

The figure shows the architecture of the `default` product; for the `pc` product, see [docs/README_pc_en.md](docs/README_pc_en.md).

### Application Layer Design

The overall structure is divided into three layers: Product Layer, Feature Layer, and Common Layer:

| Layer | Key Directories | Responsibilities                                     |
|------| -------------- |----------------------------------------|
| Product Layer | `product/default/entry` | Phone and tablet share the same HAP entry: hosts the application entry, main pages, Ability lifecycle, and page navigation.     |
| Feature Layer | `product/default/feature/media`, `product/default/feature/player`, `product/default/feature/search`, `product/default/feature/playlist` | Media List Browsing, Audio/Video Playback, Search, Playlist Management.     |
| Common Layer | `common` | Media scanning & monitoring, system context, permission management, database & persistence, playback engine, data source & model, search index, notifications, common UI components, utilities. |

**Module Layout Across Products**

| product   | Product Layer                                 | Feature Layer                                                   | Common Layer                                  |
| --------- | --------------------------------------------- | --------------------------------------------------------------- | --------------------------------------------- |
| `default` | `product/default/entry` (module name `phone`) | `product/default/feature/media`, `player`, `search`, `playlist` | `common` (module name `common`)               |
| `pc`      | `product/pc/entry` (module name `pc`)         | —                                                               | `product/pc/common` (module name `pc_common`) |

The mapping between modules and products is declared in `modules[].targets[].applyToProducts` of `build-profile.json5`.

**Product Layer Module Details**

| Directory / Component | Description |
|-------------|------|
| `abilities/` | `MainAbility` entry; hosts UIAbility lifecycle |
| `pages/` | Main page, default index page, playlist page, and other main pages |
| `pages/nav/` | NavDestination sub-pages, including audio/video/search/settings, etc. |
| `navigation/` | NavPathStack route table and page registration |
| `components/` | Home page components, including header, category tabs, floating tab bar, etc. |
| `viewmodel/` | Page-level business orchestration, including home and playlist ViewModels |
| `constants/` | Route name, view size, and other constants |
| `utils/` | External Want resolution, navigation, and other utilities |

**Feature Layer Module Details**

| Core Capability   | Key Classes       | Description                      |
|--------|----------------|-------------------------|
| Media List Browsing | MediaAggregateView, MediaAggregateViewModel, MediaViewArrayDataSource    | Media list/grid view, multi-strategy scan orchestration, filtering & sorting, multi-select delete         |
| Audio / Video Playback | AudioPage/VideoPlayPage, AVPlayerController/AudioPlayerController/VideoPlayerController, AudioPlaybackSession/VideoPlaybackSession, PlaybackCallInterruptGuard/PlaybackVideoScreenLockGuard | Audio/video playback pages, AVSession bridge, gesture interaction, PiP, call/screen-lock monitoring |
| Playlist Management | PlaylistView/PlaylistDetailView/PlaylistEditView, PlaylistAddAudioView | Playlists are user-created via UI and persisted to local RDB (playlist/playlist_item tables); tracks reference URIs of scanned media files (from the media_metadata table). Supports playlist list/detail/edit, track add/remove/reorder, playback resume         |
| Search | SearchBar/SearchOverlay, SearchViewModel, SearchIndexCoordinator | Inverted index, relevance scoring, result highlighting              |

**Common Layer Module Details**

| Core Capability | Key Classes | Description |
|--------|------|------|
| Media Scanning & Monitoring | MediaFileScanner, ScanStateManager, ScanTaskPool, FileListenerManager, FileSyncEngine | Scans on-device media files (see "Media Scanning & Storage" below); file listeners watch media-library/user-file changes and sync to the database in real time |
| System Context | AppContext, IMediaListAccess | Global singleton holding the ability context; provides a DI bridge (IMediaListAccess) so feature modules can access the media list without cross-module dependencies |
| Permission Management | MediaPermissionManager | Wraps READ_AUDIO / READ_IMAGEVIDEO and other permission requests; maintains global authorization state to ensure consistent prompts across scan and playback scenarios |
| Database & Persistence | MediaDbManager, Rdb, PlaybackHistoryManager, AppLocalStorage | Unifies the media.db handle and table access layer (media_metadata, playlist, playlist_item, play_history); includes playback history & resume progress tracking and player page UI state storage |
| Playback Engine | PlaybackQueueManager, PlaybackResumeContext | The playback queue and resume state are cross-page global runtime state; centralized so that track switching and resume stay consistent across entry points (playlist, search, File Manager) |
| Data Source & Model | MediaDataSource, IMediaDataSource, FileInfo, AudioItem, VideoItem, MediaCacheManager | Defines data models shared by all features and the media list data source abstraction; includes a 5-min TTL in-memory cache to avoid redundant scans |
| Search Index | SearchIndexManager | Builds in-memory inverted index over scanned media files (file name + artist name, with pinyin-initial support for Chinese); index is rebuilt from the media list on each app launch |
| Notifications | MediaProgressNotificationHelper, MediaProgressBackgroundHelper, MediaProgressLiveViewHelper | Unifies scan progress and playback progress notification channels and styles, covering notification bar, background, and lock-screen live cards |
| Common UI Components | EmptyStateView, SearchBar, NavBackButton, SwipeDeleteEndAction | Stateless presentational widgets: empty-state page, search bar, back button, swipe-delete action; composable by any page |
| Utilities | MediaMetadataResolver, SearchScorer, ThumbnailManager, DeviceConfigUtil, AppThemeConstants | Stateless pure-function utilities: media metadata parsing, search scoring, thumbnail loading, device config, theme constants |

### Media Scanning & Storage

The player discovers on-device media files through three scanning strategies:

| Strategy | API | Scan Scope |
|---------|-----|------------|
| Media library scan | @ohos.file.photoAccessHelper | System gallery video assets |
| User file scan | @ohos.filemanagement.userFileManager | Queries audio and video assets on the device by type (duration > 0) |
| Public storage scan | @ohos.file.fileAccess | Traverses `file://docs` directory tree to supplement files not covered by user file scan |

Scan results store only file metadata (not file content) to the local RDB `media_metadata` table, persisted across restarts. When a source file is deleted or moved, its record is soft-deleted (`is_valid=0`) and can be restored if the file reappears. In-memory cache and search index are rebuilt from the database on each launch.

### Relationship with Other Applications

System apps can invoke this app. The prerequisite is that the app is installed, and playing audio/video requires the user to grant the corresponding media permissions.

By scenario:

| Scenario | Description |
|------|---------------------------|
| User plays audio/video via File Manager "Open with" | When the user selects an audio/video file in File Manager and chooses "Open with → Player", File Manager launches this app's MainAbility via Want carrying the file URI; Player parses the URI, enters the corresponding playback page, and starts playing |
| Control center playback control | While Player is playing, the user pulls down the control center from the status bar; Player has registered a media session with the system via AVSession beforehand, and the control center reads that session's playback info and sends play, pause, and skip commands back to this app via session callbacks |
| Lock screen card playback control | While Player is playing, the user locks the screen; the lock screen app also reads this app's session info via AVSession, showing playback buttons, and the user's actions are passed back to this app via session callbacks for execution |
| Background audio playback | After the user plays audio and switches to another app, this app continues outputting audio in the background using a background keep-alive permission; it also continuously reports playback state via AVSession, and the notification bar shows a playback notification that the user can tap to return to the playback page |

## Build

This project is a multi-product, multi-module HAR + HAP application project built with Hvigor, producing the `com.ohos.players` system application package.

### Environment Requirements
- OpenHarmony SDK: the `default` product uses compileSdkVersion "26.0.0" with compatibleSdkVersion and targetSdkVersion 23; the `pc` product uses 23 for all three
- DevEco Studio or command-line Hvigor toolchain
- System signing certificate (see `signature/`)

### Build Commands

Run in the project root directory:

```bash
# Build the default product (phone, tablet)
hvigorw assembleApp -p product=default

# Build the pc product (2in1)
hvigorw assembleApp -p product=pc
```

You can also open the project in DevEco Studio, select the product, and run Build.

### Build Artifacts

| product   | Application package                                             | Entry HAP                                                         |
| --------- | --------------------------------------------------------------- | ----------------------------------------------------------------- |
| `default` | `build/outputs/default/applications_players-default-signed.app` | `product/default/entry/build/default/outputs/default/Players.hap` |
| `pc`      | `build/outputs/pc/applications_players-pc-signed.app`           | `product/pc/entry/build/pc/outputs/default/pc-default-signed.hap` |

## Player Development

Player is developed using **ArkTS**, with the UI built on the ArkUI Stage model. The application hosts the main interface through `MainAbility`, completes media browsing and playback through `product/default/feature/media` / `product/default/feature/player`, and maintains data, scanning, and playback engine capabilities through `common`. Reference: [ArkUI Development Overview](https://gitcode.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-ui-development-overview.md)

### Development Based on Existing Modules

Applicable scenarios: customizing existing capabilities, such as adjusting scan strategies, extending playback page interactions, modifying playlist sorting, or optimizing search experience.

Identify the change target: locate by business boundary in `product/default/entry` (entry & home), `product/default/feature/media` (media list), `product/default/feature/player` (playback), `product/default/feature/playlist` (playlists), `product/default/feature/search` (search), or `common` (common capabilities).

Some common modification scenarios are listed below:

**Scenario 1: Modifying the Media List Flow**
   - Page entry: `product/default/feature/media/src/main/ets/components/MediaAggregateView.ets`
   - Business logic: `product/default/feature/media/src/main/ets/manager/MediaAggregateViewModel.ets`

For example, to add custom processing after media list loading completes, add logic after the callback in `MediaAggregateViewModel.loadMediaFiles()`:
```typescript
// MediaAggregateViewModel.ets — loadMediaFiles is the media list loading entry
public async loadMediaFiles(mediaType: MediaType, forceRefresh: boolean = false) {
  if (!this.isReady()) {
    return;
  }
  this.isLoading = true;
  try {
    // Original flow: permission check → data source load → callback notification
    await this.mediaDataSource.loadMediaFiles(mediaType, forceRefresh);
    // [Add custom processing]
    this.onMediaLoadComplete(mediaType);
  } finally {
    this.isLoading = false;
  }
}
```
**Scenario 2: Modifying the Playback Flow**

   - Page entry: `product/default/feature/player/src/main/ets/pages/AudioPage.ets` (audio), `product/default/feature/player/src/main/ets/pages/VideoPlayPage.ets` (video)
   - Playback control: `product/default/feature/player/src/main/ets/controller/AVPlayerController.ets`
   - Session management: `product/default/feature/player/src/main/ets/session/AudioPlaybackSession.ets` / `VideoPlaybackSession.ets`

For example, to adjust speed control logic, extend `AVPlayerController.setSpeed()`:
```typescript
// AVPlayerController.ets — speed control
setSpeed(speed: number): void {
  const playbackRate = this.resolvePlaybackRate(speed);
  HiLog.i(TAG, `setSpeed: ${speed} playbackRate=${playbackRate}`);
  // [Modify] Add custom speed validation
  if (speed > this.maxSpeed) {
    HiLog.w(TAG, `Speed ${speed} exceeds limit ${this.maxSpeed}`);
    return;
  }
  this.speed = speed;
  if (this.avPlayer !== null && AVPLAYER_PREPARED_STATE.has(this.avPlayer.state as string)) {
    this.avPlayer.setPlaybackRate(playbackRate);
  }
  this.setPlayingSpeed(playbackRate);
}
```
**Scenario 3: Modifying the Playlist Flow**
   - Page entry: `product/default/feature/playlist/src/main/ets/components/PlaylistDetailView.ets`
   - Business orchestration: `product/default/entry/src/main/ets/viewmodel/PlaylistViewModel.ets`
   - Data persistence: `common/src/main/ets/persistence/rdb/MediaDbManager.ets`

For example, to add name validation when creating a playlist, modify `PlaylistViewModel.submitNameDialog()`:
```typescript
// PlaylistViewModel.ets — submit playlist name
public async submitNameDialog(name: string): Promise<void> {
  // [Modify] Add name length validation
  if (name.length === 0 || name.length > 30) {
    HiLog.w(TAG, `Invalid playlist name length: ${name.length}`);
    return;
  }
  // Original flow: create/rename → database write → list refresh
  await this.executeNameAction(name);
  await this.loadPlaylists();
  this.closeNameDialog();
}
```
**Scenario 4: Modifying the Search Flow**
   - Page entry: `product/default/feature/search/src/main/ets/components/SearchOverlay.ets`
   - Business logic: `product/default/feature/search/src/main/ets/viewmodel/SearchViewModel.ets`
   - Search index: `common/src/main/ets/search/SearchIndexManager.ets`

For example, to adjust search result scoring weights, modify the scoring logic in `SearchScorer`:
```typescript
// SearchScorer.ets — search scoring algorithm
public static scoreFile(file: FileInfo, keywords: string[]): MatchResult {
  const fileName: string = PinyinConverter.getFileNameWithoutSuffix(file.fileName || '');
  // ...
  let totalScore: number = 0;
  const matchedKeywords: string[] = [];
  const highlightRanges: HighlightRange[] = [];

  for (const keyword of keywords) {
    // [Modify] Increase file name match weight
    const nameMatch = SearchMatchEngine.matchText(fileName, keyword.toLowerCase());
    if (nameMatch.matched && nameMatch.score > 0) {
      totalScore += nameMatch.score * SearchScorer.FIELD_WEIGHT_FILE_NAME / 100;
      matchedKeywords.push(keyword);
      // ...
    }
  }
  return { score: totalScore, matchedKeywords: matchedKeywords, highlightRanges: highlightRanges };
}
```
**Scenario 5: Modifying UI Components**
   - Home page components: `product/default/entry/src/main/ets/components/`.
   - Shared components: `common/src/main/ets/component/`.

For example, to globally adjust empty state styles, modify `EmptyStateView`:
```typescript
// EmptyStateView.ets — global empty state component
@Component
export struct EmptyStateView {
  @Prop icon: Resource = $r('app.media.ic_empty_state');
  @Prop title: ResourceStr = '';
  @Prop description: ResourceStr = '';
  @Prop fullHeight: boolean = false;

  build() {
    Column({ space: 16 }) {
      Image(this.icon)
        .width(200)
        .height(200)
      Text(this.title)
        .fontSize(16)
        .fontColor($r('sys.color.ohos_id_color_text_secondary'))
      Text(this.description)
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_tertiary'))
    }
    .width('100%')
    .height(this.fullHeight ? '100%' : 300)
    .justifyContent(FlexAlign.Center)
  }
}
```

Common modification entry points:

| Target     | Path                                                                                                  |
|--------|-----------------------------------------------------------------------------------------------------|
| App Entry   | `product/default/entry/src/main/ets/pages/MainPage.ets`                                                        |
| Media List   | `product/default/feature/media/src/main/ets/components/MediaAggregateView.ets`                                             |
| Media List ViewModel | `product/default/feature/media/src/main/ets/manager/MediaAggregateViewModel.ets`                                        |
| Audio Playback Page  | `product/default/feature/player/src/main/ets/pages/AudioPage.ets`                                            |
| Video Playback Page | `product/default/feature/player/src/main/ets/pages/VideoPlayPage.ets`, `product/default/feature/player/src/main/ets/controller/VideoPlayerController.ets` |
| Playlist Management | `product/default/feature/playlist/src/main/ets/components/PlaylistDetailView.ets` |
| Search Page   | `product/default/feature/search/src/main/ets/components/SearchOverlay.ets`                                    |
| Playback Engine (queue/history/resume) | `common/src/main/ets/player/`, `common/src/main/ets/persistence/` |
| Scanners | `common/src/main/ets/scan/` |
| Database | `common/src/main/ets/persistence/rdb/MediaDbManager.ets` |
| Thumbnails | `common/src/main/ets/thumbnail/ThumbnailManager.ets` |
| UI Components   | `product/default/entry/src/main/ets/components/`, `common/src/main/ets/component/`                          |

### New Feature Capability Development

The following uses **"Adding a playback-related business capability (illustrative: sleep-timer stop playback)"** to walk through the complete steps and their dependencies.

> **Note**:
>
> The `default` product uses an `entry + feature + common` multi-module structure with `product/default/entry` as the product entry. New business generally lands in an existing feature; if a new product form HAP is needed, register the corresponding product and module in `app.products` and `modules` of `build-profile.json5`.

#### Target Business (example)

Users should be able to: set "stop playback after 30 minutes" on the playback page → the app automatically pauses and exits playback at the appointed time. This requires three capability chains simultaneously: **business data & playback control**, **the entry exposed to users**, and **the UI users operate**. The three steps correspond to these three chains; the typical order is **business first → then entry → then UI**.

**Step 1: Extend business capabilities**

| Problem to solve | Description |
|--------------|----------------|
| Timer setting must persist | Extend a table or field in `common`'s `persistence/rdb` and expose it via `MediaDbManager`; otherwise the setting is lost after restart |
| Must stop playback at the appointed time | Extend the timed-stop logic in `product/default/feature/player`'s controller (e.g. `AVPlayerController`), and coordinate with `PlaybackQueueManager` and AVSession state |
| For a new Feature HAR | Split View / ViewModel by MVVM; declare the dependency on `@ohos/common` in `product/default/feature/<module>/oh-package.json5`; export public APIs in `product/default/feature/<module>/Index.ets`; and add the dependency in `product/default/entry/oh-package.json5` |

Suggested development flow:

1. Implement persistence and playback control logic in the feature layer (`product/default/feature/player`, `common/persistence`).
2. If the capability is independent enough, create a new `product/default/feature/xxx` HAR and declare dependencies in `build-profile.json5` and `product/default/entry/oh-package.json5`.
3. Add corresponding UT / DT test cases in `product/default/entry/src/ohosTest`.

**Step 2: Configure / Verify Ability entry (so the system can "find" this capability)**

Even if the business logic lives in a HAR, **externals still only launch Abilities declared in `product/default/entry`**. Therefore verify two key points in `product/default/entry/src/main/module.json5`:

1. **Ability coverage**: Whether the existing `MainAbility` covers the new scenario; if a new Ability / skills / Want filter is needed, declare it here, otherwise external Wants **cannot launch** it.
2. **Permission sufficiency**: The new capability may require additional permissions.

**Sleep-timer example**: This capability is triggered internally from the playback page — no new Ability or skills are needed. The existing `MainAbility` already covers the playback page entry, and `ohos.permission.KEEP_BACKGROUND_RUNNING` (background timer keep-alive) and `ohos.permission.NOTIFICATION_CONTROLLER` (expiry notification) permissions are already declared. Therefore Step 2 only requires **confirming** the existing configuration — no changes needed.

If the new capability needs to be launched directly by external apps (e.g. a desktop shortcut), add the corresponding action filter to the `skills` array in `module.json5` and add any missing permissions to `requestPermissions`:

```json
// module.json5 — add a new skills entry (illustrative)
{
  "actions": ["ohos.want.action.sleepTimer"],
  "entities": ["entity.system.default"]
}
```

**Step 3: Customize the UI**

After business data and Ability reachability are in place, modify pages to expose the capability to users, e.g.:

| UI | Location | Purpose |
|----|------|------|
| Add a "Sleep timer" entry on the playback page | `product/default/feature/player/src/main/ets/pages/AudioPage.ets` / `VideoPlayPage.ets` | Pop up timer options |
| Timer options half-modal | New NavDestination under `product/default/entry/src/main/ets/pages/nav/` | Select a duration and write it to Step 1's persistence |
| Playback queue panel state sync | `product/default/feature/player/src/main/ets/datasource/` | Show remaining time |

To add an independent page:

1. Add a NavDestination wrapper page under `product/default/entry/src/main/ets/pages/nav/`, placing business UI in the corresponding Feature;
2. Register the route in `product/default/entry/src/main/ets/navigation/AppNavPageMap.ets`;
3. Add a route name constant in `product/default/entry/src/main/ets/constants/AppNavRoutes.ets`;
4. Use `NavRouterHelper` for unified navigation.

## Directory Structure
```text
applications_players
├─AppScope                              # Application-level config and resources
│  ├─app.json5                          # bundleName, version, etc.
│  └─resources/                         # Global strings / icons
├─product                               # Source directories of all products
│  ├─default                            # default product: phone, tablet
│  │  ├─entry                           # Product Layer, module name phone; hosts app entry, main pages, and navigation
│  │  │  └─src/main/ets/
│  │  │     ├─abilities/                # Ability entry and UIAbility lifecycle management
│  │  │     ├─pages/                    # Home page, default index page, playlist page, and other main pages
│  │  │     ├─pages/nav/                # NavDestination sub-pages, including audio/video/search/settings, etc.
│  │  │     ├─navigation/               # NavPathStack route table and page registration
│  │  │     ├─components/               # Home page components, including header, category tabs, floating tab bar, etc.
│  │  │     ├─viewmodel/                # Page-level business orchestration, including home and playlist ViewModels
│  │  │     ├─constants/                # Route name, view size, and other constants
│  │  │     └─utils/                    # External Want parsing (File Manager "Open with"), unified NavPathStack navigation, playlist cover resolution
│  │  └─feature                         # Feature Layer
│  │     ├─media/                       # Media List Browsing
│  │     │  └─src/main/ets/
│  │     │     ├─components/            # List and grid view components
│  │     │     ├─manager/               # Media list business orchestration and state management
│  │     │     ├─constants/             # Layout mode, sort rule, UI size, and other constants
│  │     │     └─datasource/            # Media list LazyForEach data source adapter
│  │     ├─player/                      # Audio / Video Playback
│  │     │  └─src/main/ets/
│  │     │     ├─pages/                 # Audio playback page, video playback page
│  │     │     ├─component/             # Video player and other player components
│  │     │     ├─controller/            # Playback control, including audio/video/common playback controllers
│  │     │     ├─session/               # AVSession media session and background playback management
│  │     │     ├─viewmodel/             # Video playback and PiP business orchestration
│  │     │     ├─view/                  # Player app bar: TitleBar (back + title + action buttons) and ToolButton
│  │     │     ├─datasource/            # Playback queue half-modal LazyForEach data source with drag-reorder and current-track highlighting
│  │     │     ├─utils/                 # Window mode detection (split/floating/PC), video aspect ratio & PiP size calculation, media title parsing
│  │     │     └─constants/             # Playback control, PiP, UI size, and other constants
│  │     ├─playlist/                    # Playlist Management
│  │     │  └─src/main/ets/
│  │     │     ├─components/            # Playlist list, detail, edit, and other components
│  │     │     ├─datasource/            # LazyForEach data sources for playlist grid cards and playlist tracks with drag-reorder
│  │     │     ├─model/                 # Playlist card data model (id, name, track count, cover URI)
│  │     │     ├─constants/             # Playlist UI constants, including card style, grid layout, name input dialog, etc.
│  │     │     └─utils/                 # Playlist name input validation (strips invalid chars, enforces max length)
│  │     └─search/                      # Search
│  │        └─src/main/ets/
│  │           ├─components/            # Search overlay, search result item, and other components
│  │           ├─viewmodel/             # Search business orchestration
│  │           ├─manager/               # Search index coordinator: builds inverted index from media cache, provides typed search (audio/video)
│  │           ├─utils/                 # Search history and quick-search keyword persistence (Preferences-based)
│  │           └─constants/             # Search UI, preference, and other constants
│  └─pc                                 # pc product: 2in1, see docs/README_pc_en.md
│     ├─entry                           # Product Layer, module name pc
│     │  └─src/main/ets/                # Entry, pages, components, ViewModels
│     └─common                          # Common Layer, module name pc_common (HAR)
│        └─src/main/ets/default/        # Playback, files, database, dialogs, utilities
├─common                                # Common Capability Layer of the default product, module name common
│  └─src/main/ets/
│     ├─bridge/                         # DI bridge interface for feature modules to access media list data
│     ├─cache/                          # In-memory media list cache (5-min TTL, keyed by MediaType) to avoid redundant scans
│     ├─component/                      # Shared UI components, including empty state, search bar, back button, etc.
│     ├─constants/                      # Theme, player, supported media formats, and other constants
│     ├─context/                        # Global context holder
│     ├─datasource/                     # Data source abstraction and implementation
│     ├─listener/                       # File change monitoring (media-library/user-file) and DB sync engine
│     ├─model/                          # Data models, including audio item, video item, file info, etc.
│     ├─notification/                   # Notification management, including progress notification, etc.
│     ├─permission/                     # Permission management
│     ├─persistence/                    # Persistence, including database management, playback history, display settings, etc.
│     ├─player/                         # Playback engine, including playback queue management, AVPlayer management, etc.
│     ├─scan/                           # Scan task scheduling, including scanner, state management, task pool, etc.
│     ├─search/                         # Inverted index and search index management
│     ├─storage/                        # Global LocalStorage for player page UI state (fullscreen, safe area, background flag, etc.)
│     ├─thumbnail/                      # Multi-level thumbnail cache, including disk cache and memory cache
│     └─utils/                          # Utilities, including logging, metadata parsing, device config, etc.
├─hvigor                                # Build tool configuration
├─signature                             # Signing certificate and profile
├─bundle.json                           # Component description: name, source path, system type, and build entry
├─docs                                  # Documentation
│  ├─figures/                           # Architecture/build documentation images
│  ├─README_pc.md                       # pc product documentation (Chinese)
│  └─README_pc_en.md                    # pc product documentation (English)
├─build-profile.json5                   # Project-level configuration: products, signingConfigs, modules
├─oh-package.json5
├─README.md                             # Chinese documentation
└─README_en.md                          # English documentation
```

## Constraints
- **Language**: ArkTS
- **Runtime**: System pre-installed application (`com.ohos.players`), dependent on media playback, file access, and other system capabilities
- **Device Types**: `default` is Phone and Tablet (see `product/default/entry/src/main/module.json5`); `pc` is 2in1 (see `product/pc/entry/src/main/module.json5`)
- **Form Adaptation**: Landscape/portrait, PiP, and split-screen modes change page layout; multi-form validation is required when modifying UI
- **Permissions**: The main permissions required by the Player are as follows (see `product/default/entry/src/main/module.json5`); for the `pc` product, see [docs/README_pc_en.md](docs/README_pc_en.md)

  | Permission | Authorization | Scenario |
  |------|---------|------|
  | ohos.permission.READ_AUDIO | User grant | Read audio file metadata and content for media list scanning and playback |
  | ohos.permission.WRITE_AUDIO | User grant | Create/manage audio files |
  | ohos.permission.READ_IMAGEVIDEO | User grant | Read video file metadata and content |
  | ohos.permission.WRITE_IMAGEVIDEO | User grant | Create/manage video files |
  | ohos.permission.KEEP_BACKGROUND_RUNNING | System grant | Background audio playback and media scanning task keep-alive, preventing the process from being suspended |
  | ohos.permission.NOTIFICATION_CONTROLLER | System grant | Playback notification and scan progress notification for control center and lock screen card display |

- **Supported Media Formats**: Audio (m4a, aac, mp3, ogg, wav, amr), Video (mp4, mkv, ts)
- **Unsupported Features**: Distributed/cross-device playback, lyrics import and display, online streaming playback


## Contributing

Contributions of code, documentation, and more are welcome. For the specific contribution process and methods, please refer to [Contributing](https://gitcode.com/openharmony/docs/blob/master/en/contribute/contributing.md).
