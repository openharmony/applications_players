# 媒体播放器（PC）

## 简介

**媒体播放器**（包名：`com.ohos.players`，product：`pc`）是 OpenHarmony 标准系统中面向 2in1 设备的**系统应用**，提供媒体列表浏览、播放列表管理与音视频播放能力。

本应用为系统预置应用，用户可从桌面图标、文件管理器「打开方式」进入，也可直接把音视频文件拖拽到播放窗口或列表区域。

### 核心能力

**媒体列表**

- 左侧列表区提供「播放列表 / 媒体列表」两个 Tab。
- 媒体列表支持刷新扫描（用户文件/媒体库）与导入文件（系统文件选择器），扫描结果按音频、视频分类入库，源文件消失时清理失效记录。
- 列表项展示类型图标、文件名与大小；媒体列表中已加入播放列表的项带角标；当前播放项文件名滚动显示。
- 支持全选与多选、删除（可选择仅从列表移除或删除源文件）、添加到播放列表。
- 播放列表支持拖拽排序、删除、失效文件清理。
- 拖拽文件到列表区域可加入播放列表或媒体列表。

**音视频播放**

- 视频通过 XComponent 渲染，按视频宽高比等比适配窗口；音频播放展示旋转唱片动画。
- 播放模式：顺序播放、单曲循环、列表循环。
- 倍速播放：0.25x、0.5x、1x、1.5x、2x。
- 底部控制栏：进度拖动、上一首/播放暂停/下一首、倍速、循环模式、音量（弹框调节与静音）、全屏/退出全屏，按钮带 hover 提示气泡。
- 单击播放区切换控制栏显隐，双击切换全屏；全屏下控制栏自动隐藏，播放时保持屏幕常亮。
- 播控中心（AVSession）同步播放状态，并接收播放、暂停、切歌、倍速、循环模式等命令。
- 记住最近播放：开启后恢复上次播放列表与播放进度，关闭后清空播放列表。
- 支持从文件管理器「打开方式」唤起并播放，拖拽音视频文件到播放窗口直接播放。

**设置**

- 设置弹框提供「记住最近播放」开关，并展示应用名称与版本号。

## 架构说明

pc product 由入口模块与公共模块组成，结构如图：
![架构说明](figures/Player_pc.png)

入口模块负责页面与交互，公共模块负责播放、文件、数据库与公共弹框。

| 层次  | 模块                                       | 说明                                     |
| --- | ---------------------------------------- | -------------------------------------- |
| 产品层 | `product/pc/entry`（模块名 `pc`）             | 应用入口、主页面、列表与播放组件、页面级 ViewModel         |
| 公共层 | `product/pc/common`（模块名 `pc_common`，HAR） | 播放控制、文件访问、数据库与持久化、AVSession、权限、公共弹框与工具 |

入口模块通过 `product/pc/entry/oh-package.json5` 依赖 `@ohos/pc_common`（`file:../common`），公共模块对外 API 由 `product/pc/common/Index.ets` 导出。

**产品层模块说明**

| 目录 / 组件               | 说明                                                              |
| --------------------- | --------------------------------------------------------------- |
| `entryability/`       | `EntryAbility` 入口，承载 UIAbility 生命周期与外部 URI 接收                   |
| `entrybackupability/` | `EntryBackupAbility` 备份扩展                                       |
| `pages/`              | `Index`（列表与播放区左右布局）、`VideoList`（列表页）、`Player`（播放页）              |
| `components/`         | 标题导航、列表工具栏、列表项、播放区、底部控制栏、气泡提示等组件                                |
| `vm/`                 | `IndexVM`（权限弹框状态）、`VideoListVM`（列表与播放列表业务）、`PlayerVM`（播放状态与控制栏） |
| `utils/`              | 弹框位置计算                                                          |

**公共层模块说明**

| 核心能力   | 关键类                                                                                    | 说明                                   |
| ------ | -------------------------------------------------------------------------------------- | ------------------------------------ |
| 播放控制   | MediaPlayerController、AVPlayerService                                                  | 播放、暂停、切歌、seek、倍速、音量、循环模式，对外以事件回调通知页面 |
| 媒体会话   | AVSessionServices                                                                      | 注册媒体会话、同步播放状态、接收播控命令                 |
| 文件访问   | FileManager、FileAccessServices、UserFileManagerServices                                 | 统一封装公共目录与用户文件（媒体库）的扫描、导入、删除、拖拽解析     |
| 数据与持久化 | DatabaseHelper、MediaFileDao、PlayListFileDao、PlaybackStatusDao、UserPreferenceDao        | 媒体列表、播放列表、播放进度、用户偏好的数据库读写            |
| 业务控制器  | MediaFileController、PlayListFileController、UserPreferenceController                    | 面向页面的业务接口，屏蔽 DAO 与服务细节               |
| 公共弹框   | SettingDialog、VolumeDialog、SpeedDialog、DeleteDialog、WarningDialog、PermissionJumpDialog | 设置、音量、倍速、删除、提示、权限引导弹框                |
| 工具     | AppUtils、FileUtils、MediaFileUtils、PermissionUtils、Log                                  | 窗口亮屏、文件与媒体工具、权限申请、日志                 |

### 媒体文件来源与存储

| 来源        | 实现                                                                | 说明                                                  |
| --------- | ----------------------------------------------------------------- | --------------------------------------------------- |
| 用户文件（媒体库） | `UserFileManagerServices`（`@ohos.filemanagement.userFileManager`） | 扫描系统用户文件管理器注册的音频与视频资产，URI 形如 `file://media/`        |
| 公共目录      | `FileAccessServices`（`@ohos.file.fileAccess`）                     | 文件选择器导入、公共目录文件信息读取与删除                               |
| 拖拽        | `FileManager.dropFile()`                                          | 解析 UDMF 拖拽数据中的 `general.file-uri`，按 URI 前缀分流到上述两类来源 |
| 外部唤起      | `EntryAbility.onCreate` / `onNewWant`                             | 接收 Want 中的 `uri`，加入播放列表并起播                          |

扫描与导入按扩展名白名单筛选（见 `product/pc/common/src/main/ets/default/config/MediaFileConfig.ts`），实际解码能力取决于系统。

文件元数据、播放列表、播放进度与用户偏好存储在本地关系型数据库，表定义见 `config/CreateTableSql.ts` 与 `config/DatabaseConfig.ts`。

### 与其它应用的关系

| 场景          | 说明                                                                                                                                    |
| ----------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| 文件管理器「打开方式」 | 文件管理器通过 Want 携带文件 URI 拉起 `EntryAbility`（`file` scheme，`general.video` / `general.audio`，`linkFeature: FileOpen`），播放器解析 URI 后加入播放列表并播放 |
| 播控中心控制播放    | 播放器通过 AVSession 向系统注册媒体会话，播控中心读取会话信息并下发播放、暂停、切歌、倍速、循环模式等命令                                                                            |
| 拖拽播放        | 用户从文件管理器等应用拖拽音视频文件到播放窗口或列表区域，播放器通过 UDMF 获取文件 URI 后播放或入库                                                                               |

## 编译构建

本工程为多 product 工程，pc product 由 `pc`（HAP）与 `pc_common`（HAR）两个模块组成，使用 Hvigor 构建。

### 环境要求

- OpenHarmony SDK：pc product 的 `compileSdkVersion`、`compatibleSdkVersion`、`targetSdkVersion` 均为 23
- DevEco Studio 或命令行 Hvigor 工具链
- 系统签名证书（见工程根目录 `signature/`）

### 编译命令

在工程根目录执行：

```bash
# 构建 pc product（产物为 .app）
hvigorw assembleApp -p product=pc
```

也可使用 DevEco Studio 打开工程，选择 `pc` product 后执行 Build。

构建产物：

- `build/outputs/pc/applications_players-pc-signed.app`
- `product/pc/entry/build/pc/outputs/default/pc-default-signed.hap`

## 播放器开发

pc product 采用 **ArkTS** 语言开发，UI 基于 ArkUI Stage 模型，通过 `EntryAbility` 承载主界面，页面逻辑由 `vm/` 下的 ViewModel 编排，播放、文件与数据库能力由 `pc_common` 提供。开发可参考：[ArkUI 开发概述](https://gitcode.com/openharmony/docs/blob/master/zh-cn/application-dev/ui/arkts-ui-development-overview.md)。

### 基于已有模块的开发

适用场景：对已有能力做功能定制，例如调整扫描策略、扩展播放控制、修改列表工具栏、调整控制栏样式等。

明确改动点：按业务边界定位到 `product/pc/entry`（入口、页面、组件、ViewModel）或 `product/pc/common`（播放、文件、数据库、弹框、工具）。

**场景1：修改扫描链路**

- 扫描入口位于 `product/pc/entry/src/main/ets/vm/VideoListVM.ets` 的 `scanMediaLibrary()`
- 文件来源位于 `product/pc/common/src/main/ets/default/controller/FileManager.ets`

```typescript
// VideoListVM.ets — 媒体库扫描入口
async scanMediaLibrary(context: common.UIAbilityContext): Promise<number> {
  Log.showInfo(TAG, ` scanMediaLibrary `);
  // 启动时可能未申请媒体库权限，扫描前需等待授权结果。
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
  // 本次已弹系统授权框时不再追加提示；无法再次弹出授权框时保留设置入口。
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

**场景2：修改播放控制**

- 页面状态与控制栏交互位于 `product/pc/entry/src/main/ets/vm/PlayerVM.ets`
- 播放器控制位于 `product/pc/common/src/main/ets/default/controller/MediaPlayerController.ets`

例如，需调整倍速下发逻辑，修改 `MediaPlayerController.setPlaybackRate()`：

```typescript
// MediaPlayerController.ets — 倍速控制
setPlaybackRate(speed: PlaySpeed) {
  this.speed = playSpeedToRate(speed)
  this.playerService.setPlaybackRate(toMediaSpeed(speed))
}
```

**场景3：修改 UI 组件**

- 播放区与控制栏位于 `product/pc/entry/src/main/ets/components/`
- 公共弹框位于 `product/pc/common/src/main/ets/default/dialog/`

例如，需调整音量图标档位，直接修改 `BottomPlayerTool.getSoundRes()`：

```typescript
// BottomPlayerTool.ets — 音量图标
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

常用修改入口：

| 目标       | 路径                                                                                 |
| -------- | ---------------------------------------------------------------------------------- |
| 主页面布局    | `product/pc/entry/src/main/ets/pages/Index.ets`                                    |
| 列表页      | `product/pc/entry/src/main/ets/pages/VideoList.ets`                                |
| 播放页      | `product/pc/entry/src/main/ets/pages/Player.ets`                                   |
| 列表业务     | `product/pc/entry/src/main/ets/vm/VideoListVM.ets`                                 |
| 播放状态与控制栏 | `product/pc/entry/src/main/ets/vm/PlayerVM.ets`                                    |
| 底部控制栏    | `product/pc/entry/src/main/ets/components/BottomPlayerTool.ets`                    |
| 列表项与列表   | `product/pc/entry/src/main/ets/components/FileItemComponent.ets`、`FileList.ets`    |
| 标题导航与工具栏 | `product/pc/entry/src/main/ets/components/TitleNav.ets`、`ToolBarList.ets`          |
| 播放控制     | `product/pc/common/src/main/ets/default/controller/MediaPlayerController.ets`      |
| 文件访问     | `product/pc/common/src/main/ets/default/controller/FileManager.ets`                |
| 数据库      | `product/pc/common/src/main/ets/default/dao/`、`config/CreateTableSql.ts`           |
| 公共弹框     | `product/pc/common/src/main/ets/default/dialog/`                                   |
| 模块配置     | `product/pc/entry/src/main/module.json5`、`product/pc/common/src/main/module.json5` |

### 新特性能力的开发

新增业务能力一般按 **先业务 → 再入口 → 后 UI** 的顺序推进。

**步骤1：扩展业务能力**

| 要解决的问题 | 说明                                                                                                  |
| ------ | --------------------------------------------------------------------------------------------------- |
| 需要持久化  | 在 `product/pc/common/src/main/ets/default/config/CreateTableSql.ts` 扩展表或字段，并经对应 DAO / Controller 暴露 |
| 需要播放控制 | 在 `MediaPlayerController` / `AVPlayerService` 中扩展，并通过 `PlayerEventState` 事件通知页面                     |
| 需要文件能力 | 在 `FileManager` 及对应 Service 中扩展                                                                     |

**步骤2：配置 / 确认 Ability 入口**

业务逻辑在 HAR 内时，外部仍只会拉起 `product/pc/entry` 中声明的 Ability，因此需核对 `product/pc/entry/src/main/module.json5`：

1. **Ability 是否覆盖**：现有 `EntryAbility` 是否覆盖新场景；若需新的 Ability、skills 或 Want 过滤器，在此声明。
2. **权限是否足够**：新能力可能需要额外权限，在 `requestPermissions` 中补充。

**步骤3：定制 UI**

在业务数据与 Ability 可达之后，再改页面把能力暴露给用户：

1. 页面级状态与交互写在 `product/pc/entry/src/main/ets/vm/` 下的 ViewModel；
2. 页面与组件写在 `product/pc/entry/src/main/ets/pages/`、`components/`；
3. 可复用的弹框放在 `product/pc/common/src/main/ets/default/dialog/`，并在 `product/pc/common/Index.ets` 导出。

## 目录

```text
applications_players
├─AppScope                              # 应用级配置与多语言资源（default product 使用）
├─product/pc                            # pc product
│  ├─entry                              # 产品层，模块名 pc（HAP）
│  │  ├─src/main/ets/
│  │  │  ├─entryability/                # EntryAbility 入口与 UIAbility 生命周期
│  │  │  ├─entrybackupability/          # EntryBackupAbility 备份扩展
│  │  │  ├─pages/                       # Index、VideoList、Player 页面
│  │  │  ├─components/                  # 标题导航、工具栏、列表项、播放区、底部控制栏、气泡
│  │  │  ├─vm/                          # IndexVM、VideoListVM、PlayerVM
│  │  │  └─utils/                       # 弹框位置计算
│  │  ├─src/main/resources/             # 模块资源（base、dark）
│  │  ├─src/mock/、src/ohosTest/、src/test/   # 模拟数据与测试
│  │  ├─build-profile.json5
│  │  ├─hvigorfile.ts
│  │  ├─obfuscation-rules.txt
│  │  └─oh-package.json5                # 依赖 @ohos/pc_common
│  └─common                             # 公共层，模块名 pc_common（HAR）
│     ├─src/main/ets/default/
│     │  ├─Interface/                   # 文件、媒体项、播放列表接口定义
│     │  ├─bean/                        # MediaFile、PlayListFile、PlaybackStatus、UserPreference
│     │  ├─config/                      # 数据库配置、建表语句、媒体扩展名配置
│     │  ├─constants/                   # 播放状态、播放模式、倍速、样式等常量
│     │  ├─controller/                  # 播放、文件、媒体、播放列表、用户偏好控制器
│     │  ├─dao/                         # 数据库访问层
│     │  ├─dialog/                      # 设置、音量、倍速、删除、提示、权限引导弹框
│     │  ├─model/                       # MediaItem 列表项模型
│     │  ├─services/                    # AVPlayer、AVSession、文件访问、数据库服务
│     │  └─utils/                       # 窗口、文件、媒体、权限、日志等工具
│     ├─src/main/resources/             # 模块资源（base、en_US、zh_CN）
│     ├─Index.ets                       # 公共模块对外导出
│     ├─BuildProfile.ets
│     ├─build-profile.json5
│     ├─hvigorfile.ts
│     ├─obfuscation-rules.txt
│     └─oh-package.json5
├─build-profile.json5                   # 工程级配置：products、signingConfigs、modules
├─signature                             # 签名证书与 profile
└─...
```

## 约束

- **语言版本**：ArkTS

- **运行形态**：系统预置应用（`com.ohos.players`），依赖媒体播放、文件访问等系统能力

- **设备类型**：2in1（见 `product/pc/entry/src/main/module.json5`），窗口最小尺寸 960 × 640

- **SDK 版本**：compileSdkVersion、compatibleSdkVersion、targetSdkVersion 均为 23

- **形态适配**：窗口缩放、侧边列表展开/收起、全屏会改变布局，修改 UI 时需覆盖这些形态验证

- **权限**：pc 所需权限如下（见 `product/pc/entry/src/main/module.json5`）
  
  | 权限                                         | 授权方式 | 使用场景                                 |
  | ------------------------------------------ | ---- | ------------------------------------ |
  | ohos.permission.READ_AUDIO                 | 用户授权 | 读取音频文件元数据与内容，供扫描与播放                  |
  | ohos.permission.WRITE_AUDIO                | 用户授权 | 删除音频文件                               |
  | ohos.permission.READ_IMAGEVIDEO            | 用户授权 | 读取视频文件元数据与内容，供扫描与播放                  |
  | ohos.permission.WRITE_IMAGEVIDEO           | 用户授权 | 删除视频文件                               |
  | ohos.permission.FILE_ACCESS_MANAGER        | 系统授权 | 公共目录文件访问、文件选择器导入                     |
  | ohos.permission.GET_BUNDLE_INFO_PRIVILEGED | 系统授权 | 设置弹框读取应用版本号                          |
  | ohos.permission.KEEP_BACKGROUND_RUNNING    | 系统授权 | 后台音频播放保活（`AVSessionServices` 启动后台任务） |

- **支持的媒体格式**（扫描与导入的扩展名白名单）：音频 mp3、aac、m4a、ogg、wav、amr、flac、ape、wma；视频 mp4、mkv、ts、fmp4、flv、ps、avi、3gp、3g2、m4v、wmv、vob、mpg、mpeg

- **不支持的功能**：搜索、歌单管理、随机播放、画中画、手势调节亮度与音量、在线流媒体播放、分布式/跨设备播放

## 参与贡献

欢迎广大开发者贡献代码、文档等，具体的贡献流程和方式请参见[参与贡献](https://gitcode.com/openharmony/docs/blob/master/zh-cn/contribute/%E5%8F%82%E4%B8%8E%E8%B4%A1%E7%8C%AE.md)。
