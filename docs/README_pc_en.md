# Player (PC)

## Introduction

**Player** (bundle name: `com.ohos.players`, product: `pc`) is a pre-installed **system application** in OpenHarmony standard system for 2in1 devices, providing media list browsing, playlist management, and audio/video playback capabilities.

This is a system pre-installed application. Users can enter it from the desktop icon or File Manager's "Open with" action, and can also drag audio/video files directly onto the playback window or the list area.

### Core Capabilities

**Media List**

- The list area on the left provides two tabs: Playlist / Media List.
- The media list supports refresh scanning (user files / media library) and importing files (system file picker); scan results are stored by audio and video category, and invalid records are cleaned up when the source file disappears.
- List items show the type icon, file name, and size; items already added to a playlist carry a badge in the media list; the file name of the currently playing item scrolls.
- Supports select-all and multi-select, deletion (remove from the list only or delete the source file), and adding to a playlist.
- Playlists support drag-to-reorder, deletion, and invalid file cleanup.
- Dragging files onto the list area adds them to a playlist or to the media list.

**Audio / Video Playback**

- Video is rendered through XComponent and scaled to the window by aspect ratio; audio playback shows a rotating record animation.
- Playback modes: Sequential, Single Loop, List Loop.
- Multi-speed playback: 0.25x, 0.5x, 1x, 1.5x, 2x.
- Bottom control bar: progress dragging, previous / play-pause / next, speed, loop mode, volume (dialog adjustment and mute), fullscreen / exit fullscreen; buttons show hover tooltips.
- Single tap on the playback area toggles the control bar; double tap toggles fullscreen; the control bar hides automatically in fullscreen, and the screen stays on during playback.
- The control center (AVSession) syncs playback state and receives play, pause, track switch, speed, loop mode, and other commands.
- Remember recent playback: when enabled, the last playlist and playback progress are restored; when disabled, the playlist is cleared.
- Supports being launched from File Manager's "Open with" action, and playing directly when audio/video files are dragged onto the playback window.

**Settings**

- The settings dialog provides a "Remember recent playback" switch and shows the application name and version.

## Architecture

The pc product consists of the entry module and the common module, as illustrated below:
![Architecture](figures/Player_pc_en.png)

The entry module handles pages and interaction; the common module handles playback, files, database, and common dialogs.

| Layer         | Module                                             | Description                                                                                                 |
| ------------- | -------------------------------------------------- | ----------------------------------------------------------------------------------------------------------- |
| Product Layer | `product/pc/entry` (module name `pc`)              | Application entry, main pages, list and playback components, page-level ViewModels                          |
| Common Layer  | `product/pc/common` (module name `pc_common`, HAR) | Playback control, file access, database & persistence, AVSession, permissions, common dialogs and utilities |

The entry module depends on `@ohos/pc_common` (`file:../common`) through `product/pc/entry/oh-package.json5`; the public APIs of the common module are exported by `product/pc/common/Index.ets`.

**Product Layer Module Details**

| Directory / Component | Description                                                                                                                  |
| --------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| `entryability/`       | `EntryAbility` entry; hosts the UIAbility lifecycle and receives external URIs                                               |
| `entrybackupability/` | `EntryBackupAbility` backup extension                                                                                        |
| `pages/`              | `Index` (list and playback area side by side), `VideoList` (list page), `Player` (playback page)                             |
| `components/`         | Title navigation, list toolbar, list item, playback area, bottom control bar, tooltip, and other components                  |
| `vm/`                 | `IndexVM` (permission dialog state), `VideoListVM` (list and playlist business), `PlayerVM` (playback state and control bar) |
| `utils/`              | Dialog position calculation                                                                                                  |

**Common Layer Module Details**

| Core Capability        | Key Classes                                                                                 | Description                                                                                                                 |
| ---------------------- | ------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| Playback Control       | MediaPlayerController, AVPlayerService                                                      | Play, pause, track switch, seek, speed, volume, loop mode; notifies pages through event callbacks                           |
| Media Session          | AVSessionServices                                                                           | Registers the media session, syncs playback state, and receives control commands                                            |
| File Access            | FileManager, FileAccessServices, UserFileManagerServices                                    | Uniformly wraps scanning, import, deletion, and drag-and-drop parsing for public directories and user files (media library) |
| Database & Persistence | DatabaseHelper, MediaFileDao, PlayListFileDao, PlaybackStatusDao, UserPreferenceDao         | Database read/write for the media list, playlists, playback progress, and user preferences                                  |
| Business Controllers   | MediaFileController, PlayListFileController, UserPreferenceController                       | Page-facing business APIs that hide DAO and service details                                                                 |
| Common Dialogs         | SettingDialog, VolumeDialog, SpeedDialog, DeleteDialog, WarningDialog, PermissionJumpDialog | Settings, volume, speed, delete, warning, and permission guidance dialogs                                                   |
| Utilities              | AppUtils, FileUtils, MediaFileUtils, PermissionUtils, Log                                   | Window keep-on, file and media utilities, permission requests, logging                                                      |

### Media File Sources & Storage

| Source                     | Implementation                                                     | Description                                                                                             |
| -------------------------- | ------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------- |
| User files (media library) | `UserFileManagerServices` (`@ohos.filemanagement.userFileManager`) | Scans audio and video assets registered by the system user file manager; URIs look like `file://media/` |
| Public directories         | `FileAccessServices` (`@ohos.file.fileAccess`)                     | File picker import, public directory file info reading and deletion                                     |
| Drag and drop              | `FileManager.dropFile()`                                           | Parses `general.file-uri` in the UDMF drag data and routes it to the two sources above by URI prefix    |
| External launch            | `EntryAbility.onCreate` / `onNewWant`                              | Receives the `uri` in the Want, adds it to the playlist, and starts playback                            |

Scanning and import filter files by an extension whitelist (see `product/pc/common/src/main/ets/default/config/MediaFileConfig.ts`); the actual decoding capability depends on the system.

File metadata, playlists, playback progress, and user preferences are stored in a local relational database; see `config/CreateTableSql.ts` and `config/DatabaseConfig.ts` for the table definitions.

### Relationship with Other Applications

| Scenario                        | Description                                                                                                                                                                                                          |
| ------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| File Manager "Open with"        | File Manager launches `EntryAbility` with a Want carrying the file URI (`file` scheme, `general.video` / `general.audio`, `linkFeature: FileOpen`); the Player parses the URI, adds it to the playlist, and plays it |
| Control center playback control | The Player registers a media session with the system via AVSession; the control center reads the session info and sends play, pause, track switch, speed, loop mode, and other commands                              |
| Drag-and-drop playback          | The user drags audio/video files from File Manager or other apps onto the playback window or the list area; the Player obtains the file URI through UDMF and plays or stores it                                      |

## Build

This project is a multi-product project. The pc product consists of the `pc` (HAP) and `pc_common` (HAR) modules and is built with Hvigor.

### Environment Requirements

- OpenHarmony SDK: the pc product uses 23 for `compileSdkVersion`, `compatibleSdkVersion`, and `targetSdkVersion`
- DevEco Studio or command-line Hvigor toolchain
- System signing certificate (see `signature/` in the project root directory)

### Build Commands

Run in the project root directory:

```bash
# Build the pc product (output: .app)
hvigorw assembleApp -p product=pc
```

You can also open the project in DevEco Studio, select the `pc` product, and run Build.

Build artifacts:

- `build/outputs/pc/applications_players-pc-signed.app`
- `product/pc/entry/build/pc/outputs/default/pc-default-signed.hap`

## Player Development

The pc product is developed in **ArkTS**, with the UI built on the ArkUI Stage model. `EntryAbility` hosts the main interface, page logic is orchestrated by the ViewModels under `vm/`, and playback, file, and database capabilities are provided by `pc_common`. Reference: [ArkUI Development Overview](https://gitcode.com/openharmony/docs/blob/master/en/application-dev/ui/arkts-ui-development-overview.md).

### Development Based on Existing Modules

Applicable scenarios: customizing existing capabilities, such as adjusting scan strategies, extending playback control, modifying the list toolbar, or adjusting control bar styles.

Identify the change target: locate by business boundary in `product/pc/entry` (entry, pages, components, ViewModels) or `product/pc/common` (playback, files, database, dialogs, utilities).

**Scenario 1: Modifying the Scan Flow**

- The scan entry is `scanMediaLibrary()` in `product/pc/entry/src/main/ets/vm/VideoListVM.ets`
- The file source is `product/pc/common/src/main/ets/default/controller/FileManager.ets`

```typescript
// VideoListVM.ets — media library scan entry
async scanMediaLibrary(context: common.UIAbilityContext): Promise<number> {
  Log.showInfo(TAG, ` scanMediaLibrary `);
  // The media library permission may not be granted at startup; wait for the authorization result before scanning.
  const dialogShown = await new Promise<boolean>((resolve) => {
    reqPermissionsFromUser(context, (stat: PermissionsStat, shown: boolean): void => {
      resolve(shown);
    });
  });
  const scanResult = await this.fileManager.scanMediaFiles();
  let permissionsStat = PermissionsStat.ALL_PERMISSIONS_GRANTED;
  if (!scanResult.audioPermission && !scanResult.videoPermission) {
    permissionsStat = PermissionsStat.NONE_GRANTED;
  } else if (!scanResult.audioPermission) {
    permissionsStat = PermissionsStat.VIDEO_PERMISSIONS_GRANTED;
  } else if (!scanResult.videoPermission) {
    permissionsStat = PermissionsStat.AUDIO_PERMISSIONS_GRANTED;
  }
  this.indexVM.permissionsStat = permissionsStat;
  // Do not show an extra prompt when the system authorization dialog was shown this time; keep the settings entry when the dialog can no longer be shown.
  if (!dialogShown && permissionsStat !== PermissionsStat.ALL_PERMISSIONS_GRANTED) {
    this.indexVM.showPermissionDialog = true;
  }
  if (permissionsStat === PermissionsStat.NONE_GRANTED) {
    return -1;
  }
  await this.updateMediaFiles(scanResult);
  return await this.importFiles([...scanResult.videoFiles, ...scanResult.audioFiles]);
}
```

**Scenario 2: Modifying Playback Control**

- Page state and control bar interaction are in `product/pc/entry/src/main/ets/vm/PlayerVM.ets`
- Player control is in `product/pc/common/src/main/ets/default/controller/MediaPlayerController.ets`

For example, to adjust the speed dispatch logic, modify `MediaPlayerController.setPlaybackRate()`:

```typescript
// MediaPlayerController.ets — speed control
setPlaybackRate(speed: PlaySpeed) {
  this.speed = playSpeedToRate(speed)
  this.playerService.setPlaybackRate(toMediaSpeed(speed))
}
```

**Scenario 3: Modifying UI Components**

- The playback area and control bar are in `product/pc/entry/src/main/ets/components/`
- Common dialogs are in `product/pc/common/src/main/ets/default/dialog/`

For example, to adjust the volume icon levels, modify `BottomPlayerTool.getSoundRes()`:

```typescript
// BottomPlayerTool.ets — volume icon
getSoundRes() {
  if (this.playerVM.volumeIsMute || this.playerVM.volumeValue <= 0) {
    return $r('app.media.ic_mute')
  }
  if (this.playerVM.volumeValue <= 33) {
    return $r('app.media.ic_sound_low')
  }
  if (this.playerVM.volumeValue <= 66) {
    return $r('app.media.ic_sound_medium')
  }
  return $r('app.media.ic_sound_high')
}
```

Common modification entry points:

| Target                         | Path                                                                                |
| ------------------------------ | ----------------------------------------------------------------------------------- |
| Main page layout               | `product/pc/entry/src/main/ets/pages/Index.ets`                                     |
| List page                      | `product/pc/entry/src/main/ets/pages/VideoList.ets`                                 |
| Playback page                  | `product/pc/entry/src/main/ets/pages/Player.ets`                                    |
| List business                  | `product/pc/entry/src/main/ets/vm/VideoListVM.ets`                                  |
| Playback state and control bar | `product/pc/entry/src/main/ets/vm/PlayerVM.ets`                                     |
| Bottom control bar             | `product/pc/entry/src/main/ets/components/BottomPlayerTool.ets`                     |
| List item and list             | `product/pc/entry/src/main/ets/components/FileItemComponent.ets`, `FileList.ets`    |
| Title navigation and toolbar   | `product/pc/entry/src/main/ets/components/TitleNav.ets`, `ToolBarList.ets`          |
| Playback control               | `product/pc/common/src/main/ets/default/controller/MediaPlayerController.ets`       |
| File access                    | `product/pc/common/src/main/ets/default/controller/FileManager.ets`                 |
| Database                       | `product/pc/common/src/main/ets/default/dao/`, `config/CreateTableSql.ts`           |
| Common dialogs                 | `product/pc/common/src/main/ets/default/dialog/`                                    |
| Module configuration           | `product/pc/entry/src/main/module.json5`, `product/pc/common/src/main/module.json5` |

### New Feature Capability Development

New business capabilities generally follow the order **business first → then entry → then UI**.

**Step 1: Extend business capabilities**

| Problem to solve          | Description                                                                                                                                           |
| ------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| Persistence required      | Extend a table or field in `product/pc/common/src/main/ets/default/config/CreateTableSql.ts` and expose it through the corresponding DAO / Controller |
| Playback control required | Extend `MediaPlayerController` / `AVPlayerService` and notify pages through `PlayerEventState` events                                                 |
| File capability required  | Extend `FileManager` and the corresponding Service                                                                                                    |

**Step 2: Configure / Verify the Ability entry**

When the business logic lives in the HAR, externals still only launch Abilities declared in `product/pc/entry`, so verify `product/pc/entry/src/main/module.json5`:

1. **Ability coverage**: Whether the existing `EntryAbility` covers the new scenario; if a new Ability, skills, or Want filter is needed, declare it here.
2. **Permission sufficiency**: The new capability may require additional permissions; add them to `requestPermissions`.

**Step 3: Customize the UI**

After the business data and Ability reachability are in place, modify pages to expose the capability to users:

1. Page-level state and interaction go into the ViewModels under `product/pc/entry/src/main/ets/vm/`;
2. Pages and components go into `product/pc/entry/src/main/ets/pages/`, `components/`;
3. Reusable dialogs go into `product/pc/common/src/main/ets/default/dialog/` and are exported in `product/pc/common/Index.ets`.

## Directory Structure

```text
applications_players
├─AppScope                              # Application-level config and multi-language resources (used by the default product)
├─product/pc                            # pc product
│  ├─entry                              # Product Layer, module name pc (HAP)
│  │  ├─src/main/ets/
│  │  │  ├─entryability/                # EntryAbility entry and UIAbility lifecycle
│  │  │  ├─entrybackupability/          # EntryBackupAbility backup extension
│  │  │  ├─pages/                       # Index, VideoList, Player pages
│  │  │  ├─components/                  # Title navigation, toolbar, list item, playback area, bottom control bar, tooltip
│  │  │  ├─vm/                          # IndexVM, VideoListVM, PlayerVM
│  │  │  └─utils/                       # Dialog position calculation
│  │  ├─src/main/resources/             # Module resources (base, dark)
│  │  ├─src/mock/, src/ohosTest/, src/test/   # Mock data and tests
│  │  ├─build-profile.json5
│  │  ├─hvigorfile.ts
│  │  ├─obfuscation-rules.txt
│  │  └─oh-package.json5                # Depends on @ohos/pc_common
│  └─common                             # Common Layer, module name pc_common (HAR)
│     ├─src/main/ets/default/
│     │  ├─Interface/                   # File, media item, and playlist interface definitions
│     │  ├─bean/                        # MediaFile, PlayListFile, PlaybackStatus, UserPreference
│     │  ├─config/                      # Database config, table creation SQL, media extension config
│     │  ├─constants/                   # Playback state, playback mode, speed, style, and other constants
│     │  ├─controller/                  # Playback, file, media, playlist, and user preference controllers
│     │  ├─dao/                         # Database access layer
│     │  ├─dialog/                      # Settings, volume, speed, delete, warning, and permission guidance dialogs
│     │  ├─model/                       # MediaItem list item model
│     │  ├─services/                    # AVPlayer, AVSession, file access, and database services
│     │  └─utils/                       # Window, file, media, permission, logging, and other utilities
│     ├─src/main/resources/             # Module resources (base, en_US, zh_CN)
│     ├─Index.ets                       # Public exports of the common module
│     ├─BuildProfile.ets
│     ├─build-profile.json5
│     ├─hvigorfile.ts
│     ├─obfuscation-rules.txt
│     └─oh-package.json5
├─build-profile.json5                   # Project-level configuration: products, signingConfigs, modules
├─signature                             # Signing certificate and profile
└─...
```

## Constraints

- **Language**: ArkTS

- **Runtime**: System pre-installed application (`com.ohos.players`), dependent on media playback, file access, and other system capabilities

- **Device Type**: 2in1 (see `product/pc/entry/src/main/module.json5`), minimum window size 960 × 640

- **SDK Version**: compileSdkVersion, compatibleSdkVersion, and targetSdkVersion are all 23

- **Form Adaptation**: Window scaling, side list expand/collapse, and fullscreen change the layout; these forms must be covered when modifying UI

- **Permissions**: The permissions required by pc are as follows (see `product/pc/entry/src/main/module.json5`)
  
  | Permission                                 | Authorization | Scenario                                                                              |
  | ------------------------------------------ | ------------- | ------------------------------------------------------------------------------------- |
  | ohos.permission.READ_AUDIO                 | User grant    | Read audio file metadata and content for scanning and playback                        |
  | ohos.permission.WRITE_AUDIO                | User grant    | Delete audio files                                                                    |
  | ohos.permission.READ_IMAGEVIDEO            | User grant    | Read video file metadata and content for scanning and playback                        |
  | ohos.permission.WRITE_IMAGEVIDEO           | User grant    | Delete video files                                                                    |
  | ohos.permission.FILE_ACCESS_MANAGER        | System grant  | Public directory file access, file picker import                                      |
  | ohos.permission.GET_BUNDLE_INFO_PRIVILEGED | System grant  | Read the application version in the settings dialog                                   |
  | ohos.permission.KEEP_BACKGROUND_RUNNING    | System grant  | Background audio playback keep-alive (`AVSessionServices` starts the background task) |

- **Supported Media Formats** (extension whitelist for scanning and import): Audio (mp3, aac, m4a, ogg, wav, amr, flac, ape, wma), Video (mp4, mkv, ts, fmp4, flv, ps, avi, 3gp, 3g2, m4v, wmv, vob, mpg, mpeg)

- **Unsupported Features**: Search, song list management, shuffle playback, picture-in-picture, gesture brightness and volume control, online streaming playback, distributed/cross-device playback

## Contributing

Contributions of code, documentation, and more are welcome. For the specific contribution process and methods, please refer to [Contributing](https://gitcode.com/openharmony/docs/blob/master/en/contribute/contributing.md).
