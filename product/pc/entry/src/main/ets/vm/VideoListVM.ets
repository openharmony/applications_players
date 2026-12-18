/*
* Copyright (c) 2026 SwanLink (Jiangsu) Technology Development Co., LTD.
* Licensed under the Apache License, Version 2.0 (the "License");
* you may not use this file except in compliance with the License.
* You may obtain a copy of the License at
*
*     http://www.apache.org/licenses/LICENSE-2.0
*
* Unless required by applicable law or agreed to in writing, software
* distributed under the License is distributed on an "AS IS" BASIS,
* WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
* See the License for the specific language governing permissions and
* limitations under the License.
*/

import {
  FileManager,
  Log,
  LoopPlayState,
  MediaFile,
  MediaFileController,
  PlayListFileController,
  MediaItem,
  MediaPlayerController,
  PlayerEventState,
  SelectState,
  PlayListFile,
  ErrorMsg,
  AVPlayerState,
  UserPreferenceController,
  fromPlaybackState,
  isMediaFileUri,
  PermissionsStat,
  MediaScanResult,
  FileType,
  reqPermissionsFromUser,
} from '@ohos/pc_common';
import { HashMap } from '@kit.ArkTS';
import { unifiedDataChannel } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { IndexVM } from './IndexVM';

const TAG = 'VideoListVM'

@ObservedV2
export class VideoListVM {
  private static instance: VideoListVM;
  private indexVM: IndexVM = IndexVM.getInstance();
  @Trace public mediaResList: MediaItem[] = [];
  @Trace public playerResList: MediaItem[] = [];
  @Trace public isMediaResListAllSelect: SelectState = SelectState.NOT_SELECTED;
  @Trace public isPlayerResListAllSelect: boolean = false;
  @Trace public currentPlayUri: string = '';
  @Trace public currentPlayIndex: number = -1;
  @Trace public selectState: SelectState = SelectState.NOT_SELECTED;
  @Trace public isPlayList: boolean = true;
  @Trace public showErrorDialog: boolean = false
  public errorMsg: ErrorMsg | null = null
  public fileManager: FileManager = FileManager.getInstance();
  public mediaPlayerController: MediaPlayerController;
  private isSwitchingMedia: boolean = false
  private mediaSelectedMap: HashMap<string, MediaItem> = new HashMap();
  private playerSelectedMap: HashMap<string, MediaItem> = new HashMap();
  private selectUpdateCallback: Callback<void> = () => {
  };

  static getInstance(): VideoListVM {
    if (!VideoListVM.instance) {
      VideoListVM.instance = new VideoListVM();
    }
    return VideoListVM.instance;
  }

  private constructor() {
    Log.showInfo(TAG, ` constructor `);
    this.mediaPlayerController = MediaPlayerController.getInstance();
    this.mediaPlayerController.on(TAG, (state, param) => {
      switch (state) {
        case PlayerEventState.COMPLETED: {
          this.playMediaByMode()
          break
        }
        case PlayerEventState.PLAY_PREVIOUS: {
          this.playPreviousMedia()
          break
        }
        case PlayerEventState.PLAY_NEXT: {
          this.playNextMedia()
          break
        }
        case PlayerEventState.ERROR: {
          Log.showError(TAG, ` ERROR : ${JSON.stringify(param)}`);
          this.errorMsg = param as ErrorMsg
          this.showErrorDialog = true
          break
        }
        case PlayerEventState.DROP_MEDIA: {
          const mediaUris: string[] = param as string[]
          this.addDroppedToPlaylist(mediaUris, true)
          break
        }
        case PlayerEventState.EXTERNAL_MEDIA: {
          this.handleExternalMediaUri()
          break
        }
        case PlayerEventState.PLAY_MODE: {
          this.updateBottomPlayerToolStat()
          break
        }
      }
    })
  }

  @Monitor('currentPlayIndex', 'playerResList.length')
  currentPlayIndexChange() {
    this.updateBottomPlayerToolStat()
  }

  updateBottomPlayerToolStat() {
    let mode = this.mediaPlayerController.getLoopPlayMode()
    const size = this.playerResList.length
    const index = this.currentPlayIndex

    // 空列表
    if (size <= 0) {
      this.indexVM.isPreviousEnabled = false
      this.indexVM.isNextEnabled = false
      this.indexVM.isPlayEnabled = false
      return
    }

    // 只有一项
    if (size === 1) {
      this.indexVM.isPreviousEnabled = false
      this.indexVM.isNextEnabled = false
      return
    }

    // 索引越界
    if (index < 0 || index >= size) {
      this.indexVM.isPreviousEnabled = false
      this.indexVM.isNextEnabled = false
      return
    }

    // 列表循环模式
    if (mode === LoopPlayState.LIST_LOOP) {
      this.indexVM.isPreviousEnabled = true
      this.indexVM.isNextEnabled = true
      return
    }

    // 普通顺序播放
    this.indexVM.isPreviousEnabled = index > 0
    this.indexVM.isNextEnabled = index < size - 1
  }


  async initPlayerResList(): Promise<void> {
    Log.showInfo(TAG, `initPlayerResList start`)
    let enabled = false
    try {
      enabled = await UserPreferenceController.getInstance().initRememberRecentMedia()
      Log.showInfo(TAG, `rememberRecentMedia enabled=${enabled}`)
    } catch (err) {
      Log.showError(TAG, `initRememberRecentMedia failed, err=${err}`)
    }
    this.playerResList = []
    if (enabled) {
      try {
        const fileList = await PlayListFileController.getInstance().getFileList()
        Log.showInfo(TAG, `getFileList size=${fileList ? fileList.length : 0}`)
        if (fileList && fileList.length > 0) {
          for (let res of fileList) {
            try {
              this.playerResList.push(new MediaItem({
                name: res.fileName,
                uri: res.filePath,
                size: res.fileSize,
                type: res.fileType,
                sourceType: res.sourceType
              }, res.sortOrder))
            } catch (err) {
              Log.showError(TAG, `build MediaItem failed, res=${JSON.stringify(res)}, err=${err}`)
            }
          }
        }
      } catch (err) {
        Log.showError(TAG, `getFileList failed, err=${err}`)
      }
    } else {
      try {
        await PlayListFileController.getInstance().clearPlaylist()
        Log.showInfo(TAG, `remember disabled, clearPlaylist done`)
      } catch (err) {
        Log.showError(TAG, `clearPlaylist failed, err=${err}`)
      }
    }
    Log.showInfo(TAG, `playlist init done, size=${this.playerResList.length}`)
    // 外部 URI 优先处理
    const handled = await this.handleExternalMediaUri()
    if (handled) {
      Log.showInfo(TAG, `externalMediaUri handled, skip resume`)
      return
    }
    if (enabled) {
      Log.showInfo(TAG, `no externalMediaUri, resumePlaybackMediaRes`)
      this.resumePlaybackMediaRes()
    }
    Log.showInfo(TAG, `initPlayerResList end`)
  }

  private async handleExternalMediaUri(): Promise<boolean> {
    const externalMediaUri = this.mediaPlayerController.getExternalMediaUri()
    this.mediaPlayerController.setExternalMediaUri(undefined)
    // 如果播放的文件时当前文件 则不处理
    if (this.currentPlayUri == externalMediaUri) {
      const playerState = this.mediaPlayerController.getPlayerState()
      if (playerState == AVPlayerState.PLAYING || playerState == AVPlayerState.PAUSED) {
        return true
      }
    }
    Log.showInfo(TAG, `externalMediaUri=${externalMediaUri}`)
    if (!externalMediaUri) {
      Log.showInfo(TAG, `externalMediaUri is empty`)
      return false
    }
    const index = this.playerResList.findIndex(res => res.uri === externalMediaUri)
    Log.showInfo(TAG, `findIndex externalMediaUri => index=${index}`)
    if (index !== -1) {
      Log.showInfo(TAG, `externalMediaUri exists, playMediaByIndex(${index})`)
      this.playMediaByIndex(index)
      return true
    }
    Log.showInfo(TAG, `externalMediaUri not in list, loading file info: ${externalMediaUri}`)
    try {
      const item = await this.fileManager.getFileInfo(externalMediaUri)
      Log.showInfo(TAG, `getFileInfo success: name=${item.fileName}, size=${item.fileSize}`)
      let lastSort = 1
      if (this.playerResList.length > 0) {
        lastSort = this.playerResList[this.playerResList.length - 1].sort + 1
      }
      const mediaItem = new MediaItem({
        name: item.fileName,
        uri: externalMediaUri,
        size: item.fileSize,
        type: item.fileType,
        sourceType: item.sourceType
      }, lastSort * 1.0)
      this.playerResList.push(mediaItem)
      const newIndex = this.playerResList.length - 1
      Log.showInfo(TAG, `push external media success, newIndex=${newIndex}`)
      this.playMediaByIndex(newIndex)
      PlayListFileController.getInstance().addFiles([new PlayListFile({
        filePath: mediaItem.uri,
        fileName: mediaItem.name,
        fileSize: mediaItem.size,
        fileType: mediaItem.type,
        sourceType: mediaItem.sourceType,
        sortOrder: mediaItem.sort
      })])
      this.updateSelect()
      return true
    } catch (err) {
      Log.showError(TAG, `getFileInfo failed, uri=${externalMediaUri}, err=${err}`)
      return true // 外部URI存在，但处理失败，也算“已处理”
    }
  }

  async initMediaResList(): Promise<void> {
    Log.showInfo(TAG, ` initMediaResList `);
    const fileList = await MediaFileController.getInstance().getFileList();
    const mediaItems: MediaItem[] = [];
    if (fileList) {
      for (const res of fileList) {
        mediaItems.push(new MediaItem({
          name: res.fileName,
          uri: res.filePath,
          size: res.fileSize,
          type: res.fileType,
          sourceType: res.sourceType,
        }));
      }
    }
    this.mediaResList = mediaItems;
    await this.updateMediaResInPlaylist();
  }

  async updateMediaResInPlaylist() {
    let pathSet = new Set<string>();
    for (let i = 0; i < this.playerResList.length; i++) {
      pathSet.add(this.playerResList[i].uri);
    }
    for (let mediaRes of this.mediaResList) {
      mediaRes.inPlaylist = pathSet.has(mediaRes.uri)
    }
  }

  async resumePlaybackMediaRes() {
    const info = await this.mediaPlayerController.getLastPlaybackInfo()
    Log.showInfo(TAG, ` resumePlaybackMediaRes :  ${JSON.stringify(info)}`);
    if (!info) {
      return
    }
    const index = this.playerResList.findIndex(item => item.uri == info.itemUri)
    if (index == -1) {
      return
    }
    // 确认能恢复播放后再清除记录，避免列表尚未就绪时丢失续播信息。
    this.mediaPlayerController.clearLastPlaybackInfo()
    const playState = fromPlaybackState(info.playState)
    this.playMediaByUri(index, this.playerResList[index], playState == AVPlayerState.PAUSED, info.playPosition)
  }

  // 列表增删或换位后索引会失效，按当前播放的 uri 重新定位。
  private syncCurrentPlayIndex() {
    const index = this.playerResList.findIndex(item => item.uri === this.currentPlayUri)
    if (index >= 0) {
      this.currentPlayIndex = index
    }
  }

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

  async updateMediaFiles(scanResult: MediaScanResult): Promise<void> {
    const audioUris = new Set<string>(scanResult.audioFiles.map(item => item.filePath));
    const videoUris = new Set<string>(scanResult.videoFiles.map(item => item.filePath));
    const staleItems = this.mediaResList.filter((item: MediaItem): boolean => {
      if (!item.uri.startsWith('file://media/')) {
        return false;
      }
      return (item.type === FileType.AUDIO && scanResult.audioPermission && !audioUris.has(item.uri)) ||
        (item.type === FileType.VIDEO && scanResult.videoPermission && !videoUris.has(item.uri));
    });
    const deletedUris = new Set<string>();
    const mediaFileController = MediaFileController.getInstance();
    // 数据库及缓存删除成功后再移除列表项，避免重启恢复失效记录。
    for (const item of staleItems) {
      if (await mediaFileController.deleteFile(item)) {
        deletedUris.add(item.uri);
        this.mediaSelectedMap.remove(item.uri);
      }
    }
    if (deletedUris.size === 0) {
      return;
    }
    this.mediaResList = this.mediaResList.filter(item => !deletedUris.has(item.uri));
    this.updateSelect();
  }

  async playMediaByUri(index: number, mediaItem: MediaItem, pauseOnInit?: boolean, position?: number) {
    Log.showInfo(TAG, ` playMediaByUri index : ${index} `);
    this.currentPlayUri = mediaItem.uri
    this.currentPlayIndex = index
    this.indexVM.isPlayEnabled = true
    await this.mediaPlayerController.playMedia(mediaItem, pauseOnInit, position)
  }

  playMediaByMode() {
    let mode = this.mediaPlayerController.getLoopPlayMode()
    Log.showInfo(TAG, ` playMediaByMode : ${mode} `);

    let len = this.playerResList.length
    if (len === 0) {
      return
    }

    let nextIndex = this.currentPlayIndex + 1

    if (mode === LoopPlayState.SEQUENCE) {
      if (nextIndex >= len) {
        this.mediaPlayerController.markPlaylistCompleted()
        return
      }
    } else if (mode === LoopPlayState.LIST_LOOP) {
      if (nextIndex >= len) {
        nextIndex = 0
      }
    }
    this.playMediaByUri(nextIndex, this.playerResList[nextIndex])
  }

  async playMediaByIndex(index: number): Promise<void> {
    if (this.playerResList.length === 0) {
      return
    }
    let mode = this.mediaPlayerController.getLoopPlayMode()
    // 顺序播放、单曲循环
    if (
      mode == LoopPlayState.SEQUENCE ||
        mode == LoopPlayState.SINGLE_REPEAT
    ) {
      if (index < 0 || index >= this.playerResList.length) {
        return
      }
    } else {
      // 列表循环
      if (index < 0) {
        index = this.playerResList.length - 1
      }

      if (index >= this.playerResList.length) {
        index = 0
      }
    }
    // 禁用按钮
    this.indexVM.isPreviousEnabled = false
    this.indexVM.isNextEnabled = false
    const media = this.playerResList[index]
    await this.playMediaByUri(index, media)
  }

  async playPreviousMedia(): Promise<void> {
    if (this.isSwitchingMedia) {
      return
    }
    this.isSwitchingMedia = true
    try {
      this.currentPlayIndex =
        this.playerResList.findIndex(
          item => item.uri == this.currentPlayUri
        )
      await this.playMediaByIndex(this.currentPlayIndex - 1)
    } finally {
      this.isSwitchingMedia = false
      this.updateBottomPlayerToolStat()
    }
  }

  async playNextMedia(): Promise<void> {
    if (this.isSwitchingMedia) {
      return
    }
    this.isSwitchingMedia = true
    try {
      this.currentPlayIndex =
        this.playerResList.findIndex(
          item => item.uri == this.currentPlayUri
        )
      await this.playMediaByIndex(this.currentPlayIndex + 1)
    } finally {
      this.isSwitchingMedia = false
      this.updateBottomPlayerToolStat()
    }
  }

  async deleteMediaRes(isRealDelete: boolean) {
    if (this.mediaSelectedMap.length === 0) {
      return;
    }
    try {
      const itemsToDelete: MediaItem[] = [];
      this.mediaSelectedMap.forEach((item: MediaItem) => {
        itemsToDelete.push(item);
      });

      const isClear = this.mediaResList.length === itemsToDelete.length;

      this.mediaResList = this.mediaResList.filter(item => !this.mediaSelectedMap.hasKey(item.uri));
      this.mediaSelectedMap.clear();
      this.updateSelect();

      if (isClear && !isRealDelete) {
        MediaFileController.getInstance().clearFiles();
        return
      }

      const deletePromises = itemsToDelete.map(async (item: MediaItem) => {
        try {
          if (isRealDelete) {
            await this.fileManager.deleteFile(item.sourceType, item.uri);
          }
          await MediaFileController.getInstance().deleteFile(item);

        } catch (error) {
          Log.showError(TAG, `Failed to delete file ${item.uri}: ${JSON.stringify(error)}`);
        }
      });
      await Promise.all(deletePromises);
    } catch (error) {
      Log.showError(TAG, `Failed to delete media resources: ${JSON.stringify(error)}`);
    }
  }

  findNextPlayableIndex(currentIndex: number, deleteMediaItems: MediaItem[]): number {
    const list = this.playerResList
    if (list.length === 0) {
      return -1
    }
    const deleteUriSet = new Set(deleteMediaItems.map(i => i.uri))
    for (let i = currentIndex + 1; i < list.length; i++) {
      if (!deleteUriSet.has(list[i].uri)) {
        return i
      }
    }
    const mode = this.mediaPlayerController.getLoopPlayMode()
    if (mode === LoopPlayState.LIST_LOOP) {
      for (let i = 0; i < list.length; i++) {
        if (!deleteUriSet.has(list[i].uri)) {
          return i
        }
      }
    }
    return -1
  }

  async deletePlayList() {
    if (this.playerSelectedMap.length === 0) {
      return;
    }
    try {
      let deleteCurrent: boolean = false
      const itemsToDelete: MediaItem[] = [];
      this.playerSelectedMap.forEach((item: MediaItem) => {
        itemsToDelete.push(item);
        if (item.uri == this.currentPlayUri) {
          deleteCurrent = true
        }
      });

      const isClearPlaylist = this.playerResList.length === itemsToDelete.length;

      // 删除前先算 nextUri（不要直接存对象引用）
      let nextPlayUri: string | null = null
      if (deleteCurrent) {
        const nextIndex = this.findNextPlayableIndex(this.currentPlayIndex, itemsToDelete)
        if (nextIndex >= 0 && nextIndex < this.playerResList.length) {
          nextPlayUri = this.playerResList[nextIndex].uri
        }
      }
      this.playerResList = this.playerResList.filter(item => !this.playerSelectedMap.hasKey(item.uri));
      this.syncCurrentPlayIndex()

      this.playerSelectedMap.clear();
      this.updateSelect();

      // 删的是当前播放，则播放 next
      if (deleteCurrent) {
        if (!nextPlayUri) {
          this.mediaPlayerController.stopPlay()
          this.currentPlayIndex = -1
          this.currentPlayUri = ''
        } else {
          const newIndex = this.playerResList.findIndex(item => item.uri === nextPlayUri)
          if (newIndex >= 0) {
            const playStat = this.mediaPlayerController.getPlayerState()
            this.playMediaByUri(newIndex, this.playerResList[newIndex], playStat === AVPlayerState.PAUSED)
          } else {
            this.mediaPlayerController.stopPlay()
            this.currentPlayIndex = -1
            this.currentPlayUri = ''
          }
        }
      }

      if (isClearPlaylist) {
        PlayListFileController.getInstance().clearPlaylist();
        this.updateMediaResInPlaylist()
        return
      }
      const deletePromises = itemsToDelete.map(async (item: MediaItem) => {
        try {
          await PlayListFileController.getInstance().deleteFile(item);
        } catch (error) {
          Log.showError(TAG, `Failed to delete file ${item.uri}: ${JSON.stringify(error)}`);
        }
      });
      await Promise.all(deletePromises);
      this.updateMediaResInPlaylist()
    } catch (error) {
      Log.showError(TAG, `Failed to delete media resources: ${JSON.stringify(error)}`);
    }
  }

  async deleteErrorPlayList() {
    if (this.playerResList.length === 0) {
      return;
    }
    let index = this.playerResList.findIndex((data) => data.uri == this.errorMsg?.path)
    if (index == -1) {
      return
    }
    try {
      await PlayListFileController.getInstance().deleteFile(this.playerResList[index]);
      this.playerResList.splice(index, 1)
      this.syncCurrentPlayIndex()
    } catch (error) {
      Log.showError(TAG, `Failed to delete file ${this.playerResList[index].uri}: ${JSON.stringify(error)}`);
    } finally {
      this.updateSelect();
    }
  }

  async deleteErrorMediaList() {
    if (this.mediaResList.length === 0) {
      return
    }
    let index = this.mediaResList.findIndex((data) => data.uri == this.errorMsg?.path)
    if (index == -1) {
      return
    }
    try {
      await MediaFileController.getInstance().deleteFile(this.mediaResList[index])
      this.mediaResList.splice(index, 1)
    } catch (error) {
      Log.showError(TAG, `Failed to delete file ${this.mediaResList[index].uri}: ${JSON.stringify(error)}`)
    } finally {
      this.updateSelect();
    }
  }


  addToPlayList() {
    if (this.mediaSelectedMap.length === 0) {
      return 0;
    }

    const existingUris = new Set<string>(this.playerResList.map(item => item.uri));
    const newItems: MediaItem[] = [];
    const newFiles: PlayListFile[] = [];

    let lastSort: number = 1;
    if (this.playerResList.length > 0) {
      lastSort = this.playerResList[this.playerResList.length - 1].sort + 1;
    }

    // 遍历 mediaResList 而不是 Map，以保证添加顺序与媒体库显示顺序一致
    this.mediaResList.forEach((item: MediaItem, index) => {
      if (item.isSelected && !existingUris.has(item.uri)) {
        item.inPlaylist = true
        const file = new MediaItem(item, (lastSort + index) * 1.0);
        newItems.push(file);
        newFiles.push(new PlayListFile({
          filePath: file.uri,
          fileName: file.name,
          fileSize: file.size,
          fileType: file.type,
          sourceType: file.sourceType,
          sortOrder: file.sort
        }));
        existingUris.add(item.uri);
      }
    })

    if (newItems.length > 0) {
      this.playerResList = [...this.playerResList, ...newItems];
      PlayListFileController.getInstance().addFiles(newFiles);
    }

    this.clearSelect();

    return newItems.length
  }

  getSelectAllState() {
    if (this.isPlayList) {
      let count = this.playerResList.filter(item => item.isSelected == true).length;
      if (count == this.playerResList.length) {
        return SelectState.SELECT_ALL
      } else if (count == 0) {
        return SelectState.NOT_SELECTED
      } else {
        return SelectState.SELECT_SOME
      }
    } else {
      let count = this.mediaResList.filter(item => item.isSelected == true).length;
      if (count == this.mediaResList.length) {
        return SelectState.SELECT_ALL
      } else if (count == 0) {
        return SelectState.NOT_SELECTED
      } else {
        return SelectState.SELECT_SOME
      }
    }
  }

  stateSelect(state: SelectState) {
    if (state === SelectState.SELECT_ALL) {
      this.isMediaResListAllSelect = SelectState.NOT_SELECTED;
      this.clearSelect();
    } else {
      this.isMediaResListAllSelect = SelectState.SELECT_ALL;
      this.allSelect();
    }
  }

  allSelect() {
    const targetList = this.isPlayList ? this.playerResList : this.mediaResList;
    const targetMap = this.isPlayList ? this.playerSelectedMap : this.mediaSelectedMap;
    targetList.forEach((item: MediaItem) => {
      item.isSelected = true;
      targetMap.set(item.uri, item);
    });
    this.updateSelect();
  }

  clearSelect() {
    const targetList = this.isPlayList ? this.playerResList : this.mediaResList;
    const targetMap = this.isPlayList ? this.playerSelectedMap : this.mediaSelectedMap;

    targetList.forEach((item: MediaItem) => {
      item.isSelected = false;
    });
    targetMap.clear();

    this.updateSelect();
  }

  isSelect(uri: string) {
    return this.currentPlayUri == uri && this.isPlayList;
  }

  isShowTool() {
    if (this.isPlayList) {
      return this.playerResList.length > 0
    } else {
      return this.mediaResList.length > 0
    }
  }

  async selectAndImportFile(): Promise<number> {
    Log.showInfo(TAG, ` selectAndImportFile `);
    const mediaFiles: MediaFile[] = await this.fileManager.selectFile(100);
    if (mediaFiles.length <= 0) {
      return -1
    }
    return await this.importFiles(mediaFiles);
  }

  setIsPlayList(isPlayList: boolean) {
    this.isPlayList = isPlayList;
    this.clearSelect();
    this.updateSelect();
  }

  checkFile(item: MediaItem) {
    try {
      const targetMap = this.isPlayList ? this.playerSelectedMap : this.mediaSelectedMap;
      if (item.isSelected) {
        targetMap.set(item.uri, item);
      } else {
        targetMap.remove(item.uri);
      }
      this.updateSelect();
    } catch (error) {
      Log.showError(TAG, `checkFile error: ${JSON.stringify(error)}`);
    }
  }

  setSelectUpdateCallback(callback: Callback<void>) {
    this.selectUpdateCallback = callback;
  }

  getSelectText() {
    return this.isPlayList ? `（${this.playerSelectedMap.length}/${this.playerResList.length}）` :
      `（${this.mediaSelectedMap.length}/${this.mediaResList.length}）`;
  }

  onPlayerResListMove(from: number, to: number) {
    Log.showInfo(TAG, `onPlayerResListMove from: ${from}, to: ${to}`);

    if (this.playerResList.length === 0 || from < 0 || to < 0 ||
      from >= this.playerResList.length || to > this.playerResList.length) {
      Log.showError(TAG, `Invalid move parameters: from=${from}, to=${to}, listLength=${this.playerResList.length}`);
      return;
    }

    if (from === to) {
      return;
    }

    const currentItem = this.playerResList[from];
    if (!currentItem) {
      Log.showError(TAG, `Current item at index ${from} is undefined`);
      return;
    }

    this.playerResList.splice(from, 1);
    this.playerResList.splice(to, 0, currentItem);
    this.syncCurrentPlayIndex();

    this.updatePlayListSort(to, currentItem);
    this.updateMediaResInPlaylist()
  }

  private updatePlayListSort(to: number, currentItem: MediaItem) {
    const targetBeforeIndex = to - 1;
    const targetAfterIndex = to + 1;

    const targetBeforeSort = targetBeforeIndex < 0 ? 0 : this.playerResList[targetBeforeIndex].sort;
    const targetAfterSort = targetAfterIndex >= this.playerResList.length ? targetBeforeSort + 2.0 :
      this.playerResList[targetAfterIndex].sort;

    const EPSILON = 1e-7;
    const midSort = (targetBeforeSort + targetAfterSort) / 2.0;

    if (midSort - targetBeforeSort > EPSILON && targetAfterSort - midSort > EPSILON) {
      currentItem.sort = midSort;
      const updateFiles = [new PlayListFile({
        filePath: currentItem.uri,
        fileName: currentItem.name,
        fileSize: currentItem.size,
        fileType: currentItem.type,
        sourceType: currentItem.sourceType,
        sortOrder: currentItem.sort
      })];
      PlayListFileController.getInstance().updateFiles(updateFiles).then(() => {
        this.updateSelect();
      });
      return;
    }

    Log.showWarn(TAG, 'Float precision limit reached, need to reindex');
    this.reindexAndSave();
  }

  private reindexAndSave() {
    const updateFiles: PlayListFile[] = [];
    for (let i = 0; i < this.playerResList.length; i++) {
      this.playerResList[i].sort = i + 1.0;
      updateFiles.push(new PlayListFile({
        filePath: this.playerResList[i].uri,
        fileName: this.playerResList[i].name,
        fileSize: this.playerResList[i].size,
        fileType: this.playerResList[i].type,
        sourceType: this.playerResList[i].sourceType,
        sortOrder: this.playerResList[i].sort
      }));
    }
    PlayListFileController.getInstance().updateFiles(updateFiles).then(() => {
      this.updateSelect();
    });
  }

  private async importFiles(mediaFiles: MediaFile[]): Promise<number> {
    if (!mediaFiles || mediaFiles.length === 0) {
      return 0;
    }

    const existingUris = new Set<string>(this.mediaResList.map(item => item.uri));

    const newItems: MediaItem[] = [];
    const newFiles: MediaFile[] = [];

    for (const file of mediaFiles) {
      if (!isMediaFileUri(file.filePath)) {
        continue
      }
      if (!existingUris.has(file.filePath)) {
        newFiles.push(file);
        newItems.push(new MediaItem({
          name: file.fileName,
          uri: file.filePath,
          size: file.fileSize,
          type: file.fileType,
          sourceType: file.sourceType
        }));
        existingUris.add(file.filePath);
      }
    }

    if (newItems.length === 0) {
      return 0;
    }

    this.mediaResList = [...this.mediaResList, ...newItems];

    await MediaFileController.getInstance().importFiles(newFiles);

    Log.showInfo(TAG, ` importFile length : ${newFiles.length} `);

    this.updateSelect();
    this.updateMediaResInPlaylist();

    return newFiles.length;
  }

  private updateSelect() {
    this.selectUpdateCallback();
  }

  async addDroppedToPlaylist(uris: string[], isAutoPlay: boolean) {
    const mediaFiles = await this.fileManager.dropFile(uris)
    const newFiles: PlayListFile[] = [];
    const existingUris = new Set<string>(this.playerResList.map(item => item.uri));
    let lastSort: number = 1;
    if (this.playerResList.length > 0) {
      lastSort = this.playerResList[this.playerResList.length - 1].sort + 1;
    }
    mediaFiles.forEach((item, index) => {
      if (!isMediaFileUri(item.filePath)) {
        return
      }
      if (!existingUris.has(item.filePath)) {
        const mediaItem = new MediaItem({
          name: item.fileName,
          uri: item.filePath,
          size: item.fileSize,
          type: item.fileType,
          sourceType: item.sourceType
        }, (lastSort + index) * 1.0)
        this.playerResList.push(mediaItem);
        // 构造数据库存储数据
        newFiles.push(new PlayListFile({
          filePath: mediaItem.uri,
          fileName: mediaItem.name,
          fileSize: mediaItem.size,
          fileType: mediaItem.type,
          sourceType: mediaItem.sourceType,
          sortOrder: mediaItem.sort
        }));
        existingUris.add(item.filePath);
      }
    })
    PlayListFileController.getInstance().addFiles(newFiles)
    this.updateSelect()
    if (!isAutoPlay) {
      return
    }
    if (mediaFiles.length === 0) {
      return
    }
    const mediaFile = mediaFiles.find((item) => isMediaFileUri(item.filePath))
    if (!mediaFile) {
      return
    }
    const index = this.playerResList.findIndex((item) => item.uri === mediaFile.filePath)
    if (index >= 0) {
      this.playMediaByUri(index, this.playerResList[index])
    }
  }

  async addDroppedToMediaList(uris: string[]) {
    const mediaFiles = await this.fileManager.dropFile(uris)
    this.importFiles(mediaFiles)
  }

  handleMediaDropAndPlaylist(records: unifiedDataChannel.UnifiedRecord[]) {
    if (!records || records.length <= 0) {
      return
    }
    let uriList: string[] = []
    records.forEach(record => {
      let entries: Record<string, unifiedDataChannel.ValueType> = record.getEntries()
      let fileUriData = entries['general.file-uri'] as Record<string, string>
      let oriUri = fileUriData.oriUri
      if (oriUri) {
        uriList.push(oriUri)
      }
    })
    if (this.isPlayList) {
      this.addDroppedToPlaylist(uriList, false)
    } else {
      this.addDroppedToMediaList(uriList)
    }
  }
}