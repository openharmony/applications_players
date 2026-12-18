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

import { Log } from '../utils/Log';
import { AVPlayerService } from '../services/AVPlayerService';
import { fileIo as fs } from '@kit.CoreFileKit';
import {
  AVPlayerState,
  AVSessionEvent,
  AVSessionType,
  LoopPlayState,
  playbackControlAllowStates,
  PlayerErrorCode,
  PlayerEventCallback,
  PlayerEventParam,
  PlayerEventState,
  PlaySpeed
} from '../constants/PlayerConstants';
import { MediaItem } from '../model/MediaItem';
import { FileManager } from './FileManager';
import { playSpeedToRate, toMediaSpeed, toPlaybackState, toPlayerSpeed } from '../utils/MediaFileUtils';
import { AVSessionService } from '../services/AVSessionServices';
import { FileAccessResult, FileType } from '../constants/Constans';
import { avSession } from '@kit.AVSessionKit';
import { PlaybackStatusService } from '../services/PlaybackStatusService';
import { PlaybackStatus } from '../bean/PlaybackStatus';

const TAG = 'MediaPlayerController'
const DEFAULT_MEDIA_VOLUME = 0.5

export class MediaPlayerController {
  private static instance: MediaPlayerController;
  private playerService: AVPlayerService
  private sessionService: AVSessionService
  private externalMediaUri: string | undefined = undefined
  private playerMediaItem: MediaItem | null = null
  private nowPlayFile: fs.File | null = null
  private playerState: AVPlayerState = AVPlayerState.IDLE
  private loopPlayMode: LoopPlayState = LoopPlayState.SEQUENCE
  private speed: number = 1
  private isMuted: boolean = false
  // 会话音量与播放器都使用 0～1 区间，初始值不能沿用 UI 的百分比。
  private mediaVolume: number = DEFAULT_MEDIA_VOLUME
  private duration: number = 0
  private position: avSession.PlaybackPosition = { elapsedTime: 0, updateTime: 0 }
  private playQueue: Promise<void> = Promise.resolve()
  // 退出后需使尚未执行的旧播放请求失效。
  private playSession: number = 0
  // 同一会话内可能连续切歌，错误清理必须区分实际播放任务。
  private playbackId: number = 0
  private onPlayerListeners: Map<string, PlayerEventCallback> = new Map()

  static getInstance(): MediaPlayerController {
    Log.showInfo(TAG, ` getInstance `);
    if (!MediaPlayerController.instance) {
      MediaPlayerController.instance = new MediaPlayerController();
    }
    return MediaPlayerController.instance;
  }

  private constructor() {
    Log.showInfo(TAG, ` constructor `);
    this.playerService = new AVPlayerService()
    this.sessionService = AVSessionService.getInstance()
    this.playerService.on(TAG, (state, param) => {
      switch (state) {
        case PlayerEventState.INITIALIZED: {
          this.playerState = AVPlayerState.INITIALIZED
          this.changeNotify(PlayerEventState.INITIALIZED)
          break
        }
        case PlayerEventState.PLAYING: {
          this.playerState = AVPlayerState.PLAYING
          this.changeNotify(PlayerEventState.PLAYING)
          break
        }
        case PlayerEventState.PAUSED: {
          this.playerState = AVPlayerState.PAUSED
          this.changeNotify(PlayerEventState.PAUSED)
          break
        }
        case PlayerEventState.COMPLETED: {
          this.playerState = AVPlayerState.COMPLETED
          this.changeNotify(PlayerEventState.COMPLETED)
          break
        }
        case PlayerEventState.IDLE: {
          this.playerState = AVPlayerState.IDLE
          this.changeNotify(PlayerEventState.IDLE, param)
          this.closeFile()
          break
        }
        case PlayerEventState.TIMEUPDATE: {
          this.position.updateTime = param as number
          this.changeNotify(PlayerEventState.TIMEUPDATE, param)
          break
        }
        case PlayerEventState.DURATION_UPDATE: {
          this.duration = param as number
          // 时长可能晚于会话创建返回，需同时补充媒体元数据中的总时长。
          const mediaItem = this.playerMediaItem
          if (mediaItem) {
            this.sessionService.setAVMetadata({
              assetId: mediaItem.uri,
              title: mediaItem.name,
              duration: this.duration
            })
          }
          this.changeNotify(PlayerEventState.DURATION_UPDATE, param)
          break
        }
        case PlayerEventState.SEEK_DONE: {
          // 暂停时 seek 后未必立刻收到进度回调，需同步会话的实际定位结果。
          this.position.updateTime = param as number
          this.changeNotify(PlayerEventState.SEEK_DONE, param)
          break
        }
        case PlayerEventState.VIDEO_SIZE: {
          //宽高比
          this.changeNotify(PlayerEventState.VIDEO_SIZE, param)
          break
        }
        case PlayerEventState.VOLUME: {
          //音量变化
          this.mediaVolume = param as number
          this.changeNotify(PlayerEventState.VOLUME, param)
          break
        }
        case PlayerEventState.SPEED: {
          // 播放器回调是倍速枚举，会话需要实际倍率，不能直接透传枚举值。
          const speed = toPlayerSpeed(param as number)
          this.speed = playSpeedToRate(speed)
          this.changeNotify(PlayerEventState.SPEED, speed)
          break
        }
        case PlayerEventState.ERROR: {
          // 错误清理也需排队，避免停止和关闭文件与媒体初始化并发。
          this.enqueueStopPlay(this.playbackId)
          this.playerState = AVPlayerState.ERROR
          this.changeNotify(PlayerEventState.ERROR, param)
          break
        }
      }
    })

    this.sessionService.on(TAG, (state, param): void => {
      switch (state) {
        case AVSessionEvent.PLAY:
          this.play()
          break
        case AVSessionEvent.PAUSE:
          this.pausePlay()
          break
        case AVSessionEvent.STOP:
          // 系统停止指令按暂停处理，保留播放位置以便继续播放。
          this.pausePlay()
          break
        case AVSessionEvent.PLAY_NEXT:
          this.playNextMedia()
          break
        case AVSessionEvent.PLAY_PREVIOUS:
          this.playPreviousMedia()
          break
        case AVSessionEvent.REWIND:
          this.rewind()
          break
        case AVSessionEvent.FAST_FORWARD:
          this.fastForward()
          break
        case AVSessionEvent.SEEK:
          // 系统拖动复用现有定位入口，切换媒体期间需避开不可定位的状态。
          if (param !== undefined && playbackControlAllowStates.includes(this.playerService.getState())) {
            this.setSeekTime(param)
          }
          break
        case AVSessionEvent.SET_LOOP_MODE:
          // 旧指令由应用决定下一模式，不能将回调参数当作目标模式。
          this.cycleLoopPlayMode()
          break
        case AVSessionEvent.SET_TARGET_LOOP_MODE:
          // 只有目标模式指令按传入值设置，避免额外轮转一次。
          if (param !== undefined) {
            this.setSessionLoopMode(param)
          }
          break
        case AVSessionEvent.SET_SPEED:
          // 系统指令给出的是实际倍率，需映射到播放器支持的档位。
          if (param !== undefined) {
            this.setSessionSpeed(param)
          }
          break
      }
    })
  }

  setContext(context: Context | undefined) {
    this.sessionService.setContext(context)
  }

  async openFile(path: string) {
    let opened = false
    try {
      Log.showError(TAG, ` openFile accessSync `);
      const isAccess = await FileManager.getInstance().isFileAccess(path)
      Log.showError(TAG, ` accessSync : ${isAccess} `);
      if (isAccess == FileAccessResult.AUDIO_PERMISSION_DENIED) {
        this.changeNotify(PlayerEventState.PERMISSION_DENIED, FileAccessResult.AUDIO_PERMISSION_DENIED)
        return
      }
      if (isAccess == FileAccessResult.VIDEO_PERMISSION_DENIED) {
        this.changeNotify(PlayerEventState.PERMISSION_DENIED, FileAccessResult.VIDEO_PERMISSION_DENIED)
        return
      }
      if (isAccess == FileAccessResult.FAILED) {
        this.changeNotify(PlayerEventState.ERROR,
          { path: path, code: PlayerErrorCode.FILE_NOT_FOUND, message: 'No such file or directory' })
        return
      }
      this.nowPlayFile = fs.openSync(path)
      opened = true
    } catch (error) {
      Log.showError(TAG, ` openFile : ${JSON.stringify(error)} `);
      const errorMsg = error as BusinessError
      this.changeNotify(PlayerEventState.ERROR, { path: path, code: errorMsg.code, message: errorMsg.message })
    } finally {
      if (!opened) {
        this.closeFile()
      }
    }
  }

  closeFile() {
    try {
      fs.closeSync(this.nowPlayFile)
    } catch (e) {
    } finally {
      this.nowPlayFile = null
    }
  }

  setSurfaceId(surfaceId: string) {
    this.playerService.setSurfaceId(surfaceId)
  }

  async playMedia(mediaItem: MediaItem, pauseOnInit = false, position = 0): Promise<void> {
    const playSession = this.playSession
    this.playQueue = this.playQueue
      .then(async (): Promise<void> => {
        // 排队期间可能已退出，执行前丢弃旧会话的播放请求。
        if (playSession !== this.playSession) {
          return
        }
        await this.doPlayMedia(mediaItem, pauseOnInit, position, playSession)
      })
      .catch(() => {
        //防止队列断裂
      })
    return this.playQueue
  }

  private async doPlayMedia(mediaItem: MediaItem, pauseOnInit = false, position = 0,
    playSession: number): Promise<void> {
    this.playbackId += 1
    this.playerMediaItem = mediaItem
    if (this.nowPlayFile != null) {
      await this.stopPlay()
      this.closeFile()
    }
    await this.openFile(mediaItem.uri)
    // 打开文件期间可能已退出，需释放文件且不再初始化播放器。
    if (playSession !== this.playSession) {
      this.closeFile()
      return
    }
    if (this.nowPlayFile) {
      Log.showInfo(TAG, ` startPlay : ${this.nowPlayFile.fd} `);
      // 新媒体尚未返回时长时，不能把上一条的时长写入元数据。
      this.duration = 0
      // 切换媒体或恢复暂停播放时，会话初始进度不能沿用上一条媒体的位置。
      this.setPosition(position)
      this.playerService.setPosition(position)
      await this.playerService.initAndPlay(`fd://${this.nowPlayFile.fd}`, mediaItem.uri, pauseOnInit)
      // 初始化等待结束不代表成功，取消或失败时不能继续创建系统媒体会话。
      if (playSession !== this.playSession || this.playerState === AVPlayerState.ERROR ||
        !playbackControlAllowStates.includes(this.playerService.getState())) {
        await this.stopPlay()
        this.closeFile()
        return
      }
      await this.startAVSession(mediaItem)
    } else {
      Log.showError(TAG, ` playMedia Error , nowPlayFile is null `);
    }
  }

  async startAVSession(mediaItem: MediaItem): Promise<void> {
    await this.sessionService.initAVSession(mediaItem.type === FileType.AUDIO ? AVSessionType.AUDIO :
      AVSessionType.VIDEO)
    // 播放状态回调可能早于会话创建，激活前需补齐媒体信息、状态和回跳入口。
    await this.sessionService.setAVMetadata({
      assetId: mediaItem.uri,
      title: mediaItem.name,
      // 进度条接入需要元数据中的总时长，不能只上报播放状态的时长字段。
      duration: this.duration
    })
    await this.setAVSessionPlaybackState()
    await this.sessionService.setLaunchAbility()
    await this.sessionService.activate()
  }

  async setAVSessionPlaybackState(): Promise<void> {
    await this.sessionService.setAVPlaybackState({
      state: toPlaybackState(this.playerState),
      speed: this.speed,
      loopMode: this.loopPlayMode as number,
      volume: this.mediaVolume,
      maxVolume: 1,
      muted: this.isMuted,
      // 内部 updateTime 存的是播放进度，系统会话需分别传入进度和更新时间戳。
      position: { elapsedTime: this.position.updateTime, updateTime: Date.now() },
      duration: this.duration
    })
  }

  getPlayerState(): AVPlayerState {
    return this.playerService.getState()
  }

  async stopPlay() {
    await this.playerService.stop()
    await this.playerService.reset()
  }

  async stopPlayQueued(): Promise<void> {
    this.playSession += 1
    // 先解除初始化等待，避免停止任务被未结束的初始化阻塞。
    this.playerService.cancelPrepare()
    // 先取消准备再清空渲染表面，避免初始化继续绑定已失效的渲染表面。
    this.setSurfaceId('')
    return this.enqueueStopPlay()
  }

  private enqueueStopPlay(playbackId?: number): Promise<void> {
    // 停止与播放共用队列，避免文件关闭和下一次初始化交叉执行。
    this.playQueue = this.playQueue
      .then(async (): Promise<void> => {
        // 错误清理执行时可能已切换媒体，不能误停后续有效的播放任务。
        if (playbackId !== undefined && playbackId !== this.playbackId) {
          return
        }
        await this.stopPlay()
        this.closeFile()
        // 页面退出或错误清理与播放共用队列，确保会话创建结束后再回收系统入口。
        await this.sessionService.destroy()
      })
      .catch(() => {
        //防止队列断裂
      })
    return this.playQueue
  }

  /**
   * 应用退出时释放整条播放链路。
   * 退出后播放器实例不再复用，故在停止队列之后一并释放解码器及其监听，
   * 与返回列表等场景（仍复用播放器）区分开。
   */
  async releaseForExit(): Promise<void> {
    await this.stopPlayQueued()
    await this.playerService.releaseAVPlayer()
  }

  async pausePlay() {
    this.playerService.pause()
  }

  async play() {
    this.playerService.resumePlay()
  }

  playPreviousMedia() {
    this.changeNotify(PlayerEventState.PLAY_PREVIOUS)
  }

  playNextMedia() {
    this.changeNotify(PlayerEventState.PLAY_NEXT)
  }

  dropMediaToPlay(uris: string[]) {
    this.changeNotify(PlayerEventState.DROP_MEDIA, uris)
  }

  setPlaybackRate(speed: PlaySpeed) {
    this.speed = playSpeedToRate(speed)
    this.playerService.setPlaybackRate(toMediaSpeed(speed))
  }

  setMediaMuted(muted: boolean) {
    this.isMuted = muted
    this.playerService.setMediaMuted(muted)
  }

  setMediaVolume(volume: number) {
    this.mediaVolume = volume / 100
    Log.showInfo(TAG, ` setMediaVolume : ${this.mediaVolume} `);
    this.playerService.setVolume(this.mediaVolume)
  }

  getPlayerMediaName() {
    return this.playerMediaItem?.name ?? ''
  }

  getPlayerType() {
    return this.playerMediaItem?.type
  }

  getPlayerUri() {
    return this.playerMediaItem?.uri ?? ''
  }

  getPauseOnInit(): boolean {
    return this.playerService.getPauseOnInit()
  }

  private cycleLoopPlayMode(): void {
    // 枚举数值顺序与页面按钮顺序不同，显式保持两处切换行为一致。
    switch (this.loopPlayMode) {
      case LoopPlayState.SEQUENCE:
        this.setLoopPlayMode(LoopPlayState.LIST_LOOP)
        break
      case LoopPlayState.LIST_LOOP:
        this.setLoopPlayMode(LoopPlayState.SINGLE_REPEAT)
        break
      case LoopPlayState.SINGLE_REPEAT:
        this.setLoopPlayMode(LoopPlayState.SEQUENCE)
        break
    }
  }

  private setSessionLoopMode(mode: number): void {
    // 系统还定义了随机和自定义模式，只映射播放器已有的三种策略。
    switch (mode) {
      case avSession.LoopMode.LOOP_MODE_SEQUENCE:
        this.setLoopPlayMode(LoopPlayState.SEQUENCE)
        break
      case avSession.LoopMode.LOOP_MODE_SINGLE:
        this.setLoopPlayMode(LoopPlayState.SINGLE_REPEAT)
        break
      case avSession.LoopMode.LOOP_MODE_LIST:
        this.setLoopPlayMode(LoopPlayState.LIST_LOOP)
        break
      default:
        Log.showInfo(TAG, `Unsupported session loop mode : ${mode}`)
        this.setAVSessionPlaybackState()
        break
    }
  }

  private setSessionSpeed(speed: number): void {
    // 系统下发的倍率不在播放器档位内时，保持原倍速并回写会话状态。
    switch (speed) {
      case 0.25:
        this.setPlaybackRate(PlaySpeed.SPEED_0_25_X)
        break
      case 0.5:
        this.setPlaybackRate(PlaySpeed.SPEED_0_50_X)
        break
      case 1:
        this.setPlaybackRate(PlaySpeed.SPEED_1_00_X)
        break
      case 1.5:
        this.setPlaybackRate(PlaySpeed.SPEED_1_50_X)
        break
      case 2:
        this.setPlaybackRate(PlaySpeed.SPEED_2_00_X)
        break
      default:
        Log.showInfo(TAG, `Unsupported session speed : ${speed}`)
        this.setAVSessionPlaybackState()
        break
    }
  }

  setLoopPlayMode(mode: LoopPlayState): void {
    // 系统卡片也能修改模式，必须沿用同一入口同步播放策略和界面。
    Log.showInfo(TAG, `setLoopPlayMode : ${this.loopPlayMode} -> ${mode}`)
    this.loopPlayMode = mode
    this.playerService.setMediaLoop(mode === LoopPlayState.SINGLE_REPEAT)
    this.changeNotify(PlayerEventState.PLAY_MODE, mode)
  }

  setPosition(position: number) {
    this.position.updateTime = position
  }

  setSeekTime(timeMs: number) {
    this.playerService.seek(timeMs)
  }

  rewind() {
    let time = this.position.updateTime - 1000 * 15
    this.setSeekTime(time < 0 ? 0 : time)
  }

  fastForward() {
    let time = this.position.updateTime + 1000 * 15
    this.setSeekTime(time > this.duration ? this.duration : time)
  }

  getLoopPlayMode() {
    return this.loopPlayMode
  }

  async saveLastPlaybackInfo() {
    if (this.playerMediaItem && (this.playerState == AVPlayerState.PLAYING ||
      this.playerState == AVPlayerState.PAUSED)) {
      return await PlaybackStatusService.getInstance().setPlaybackStatus(new PlaybackStatus({
        itemUri: this.playerMediaItem.uri,
        playPosition: this.position.updateTime,
        lastPlayTime: new Date().getTime(),
        playState: toPlaybackState(this.playerState)
      }))
    }
    return undefined
  }

  async getLastPlaybackInfo() {
    return await PlaybackStatusService.getInstance().getPlaybackStatus()
  }

  async clearLastPlaybackInfo() {
    return await PlaybackStatusService.getInstance().clearPlaybackStatus()
  }

  markPlaylistCompleted() {
    this.changeNotify(PlayerEventState.PLAYLIST_COMPLETED)
  }

  setExternalMediaUri(uri: string | undefined) {
    this.externalMediaUri = uri
    if (uri) {
      this.changeNotify(PlayerEventState.EXTERNAL_MEDIA, uri)
    }
  }

  getExternalMediaUri() {
    return this.externalMediaUri
  }

  on(name: string, changeListener: PlayerEventCallback) {
    this.onPlayerListeners.set(name, changeListener)
  }

  off(name: string) {
    if (this.onPlayerListeners.has(name)) {
      this.onPlayerListeners.delete(name)
    }
  }

  changeNotify(state: PlayerEventState, param?: PlayerEventParam) {
    this.setAVSessionPlaybackState()
    this.onPlayerListeners.forEach((callback) => {
      callback(state, param)
    })
  }
}