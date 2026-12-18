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
  AppUtils,
  AVPlayerState,
  getVideoDuration,
  Log,
  LoopPlayState,
  MediaPlayerController,
  PlayerEventState,
  PlaySpeed,
  playbackControlAllowStates,
  VideoSize,
  FileType,
  playSpeedToRate,
  FILM_BASE_DURATION_MS,
  PopupHoverId,
} from '@ohos/pc_common';
import { AnimatorOptions, AnimatorResult, window } from '@kit.ArkUI';
import { unifiedDataChannel } from '@kit.ArkData';
import { BusinessError } from '@kit.BasicServicesKit';

const TAG = 'PlayerVM'
const FULLSCREEN_AUTO_HIDE_DELAY_MS = 500
const PAUSED_WAIT_TIMEOUT_MS = 1000

@ObservedV2
export class PlayerVM {
  private static instance: PlayerVM;
  private uiContext: UIContext | null = null
  private mainWindow: window.Window | undefined = undefined
  private isAppForeground: boolean = false
  private isPlaybackReady: boolean = false
  private keepScreenOnTask: Promise<void> = Promise.resolve()
  private surfaceId: string = ''
  private xComponentLayout: VideoSize = { width: 0, height: 0 }
  private videoLayout: VideoSize = { width: 0, height: 0 }
  private playSeeking: boolean = false
  @Trace public totalTime: number = 0
  @Trace public totalTimeFormat: string = '00:00:00'
  @Trace public playTime: number = 0
  @Trace public playTimeFormat: string = '00:00:00'
  @Trace public playMediaName: string = ''
  @Trace public isPlaying: boolean = false
  @Trace public isMasked: boolean = true
  @Trace public needPlaying: boolean = false
  @Trace public volumeValue: number = 50
  @Trace public volumeIsMute: boolean = false
  @Trace public playSpeed: PlaySpeed = PlaySpeed.SPEED_1_00_X
  @Trace public loopPlayState: LoopPlayState = LoopPlayState.SEQUENCE
  @Trace public isBottomLayoutVisible: boolean = true
  @Trace public audioFilmRotate: number = 0
  @Trace public playingMediaType: FileType = 0
  @Trace public bottomPlayerHoverId: string = ''
  @Trace public isFullscreen: boolean = false
  private isFullscreenChanging: boolean = false
  private audioAnimatorResult: AnimatorResult | undefined = undefined
  private isAudioAnimating: boolean = false
  private autoHiddenTimer: number | undefined = undefined
  public videoLayoutHeight: number = 0
  public xComponentController: XComponentController = new XComponentController()
  public mediaPlayerController: MediaPlayerController = MediaPlayerController.getInstance()
  private sliderQueue: Promise<void> = Promise.resolve()
  private pendingSeekValue: number = -1
  private lastSeekTs = 0
  private pausedResolver: (() => void) | null = null

  static getInstance(): PlayerVM {
    Log.showInfo(TAG, ` getInstance `);
    if (!PlayerVM.instance) {
      PlayerVM.instance = new PlayerVM();
    }
    return PlayerVM.instance;
  }

  private constructor() {
    Log.showInfo(TAG, ` constructor `);
    this.mediaPlayerController.on(TAG, (state, param) => {
      Log.showInfo(TAG, ` PlayerEventState Change : ${state} `);
      switch (state) {
        case PlayerEventState.INITIALIZED: {
          this.isPlaybackReady = false
          this.updateKeepScreenOn()
          this.playingMediaType = this.mediaPlayerController.getPlayerType()!
          if (this.playingMediaType == FileType.AUDIO) {
            this.createAudioPlayAnimate()
            this.showBottomLayout()
          } else {
            this.autoHideBottomLayout()
          }
          break
        }
        case PlayerEventState.PLAYING: {
          this.isPlaybackReady = true
          this.updateKeepScreenOn()
          if (this.playSeeking) {
            return
          }
          this.isPlaying = true
          this.isMasked = false
          this.playMediaName = this.mediaPlayerController.getPlayerMediaName()
          if (this.playingMediaType == FileType.AUDIO) {
            this.playAudioPlayAnimate()
          }
          this.autoHideBottomLayout()
          break
        }
        case PlayerEventState.PAUSED: {
          this.isPlaybackReady = true
          // 拖动进度时界面会保留播放图标，亮屏状态仍需跟随实际暂停。
          this.updateKeepScreenOn()
          // 如果有人在等待 paused，直接通知
          if (this.pausedResolver) {
            this.pausedResolver()
            this.pausedResolver = null
          }
          if (this.playSeeking) {
            return
          }
          if (this.mediaPlayerController.getPauseOnInit()) {
            this.playMediaName = this.mediaPlayerController.getPlayerMediaName()
          }
          if (this.playingMediaType == FileType.AUDIO) {
            this.pauseAudioPlayAnimate()
          }
          this.isPlaying = false
          this.isMasked = false
          this.showBottomLayout()
          break
        }
        case PlayerEventState.COMPLETED: {
          this.isPlaybackReady = false
          this.updateKeepScreenOn()
          this.isPlaying = false
          if (this.playingMediaType == FileType.AUDIO) {
            this.stopAudioPlayAnimate()
          }
          break
        }
        case PlayerEventState.VIDEO_SIZE: {
          this.videoLayout = param as VideoSize
          this.cropVideoLayout()
          break
        }
        case PlayerEventState.DURATION_UPDATE: {
          this.totalTime = param as number
          this.totalTimeFormat = getVideoDuration(this.totalTime)
          Log.showInfo(TAG, ` DURATION_UPDATE: ${this.totalTime}`);
          break
        }
        case PlayerEventState.TIMEUPDATE: {
          Log.showInfo(TAG, ` TIMEUPDATE `);
          const playTime = param as number
          if (!this.playSeeking) {
            this.playTime = playTime
          }
          this.playTimeFormat = getVideoDuration(playTime)
          Log.showInfo(TAG, ` TIMEUPDATE: ${playTime}`);
          break
        }
        case PlayerEventState.SEEK_DONE: {
          Log.showInfo(TAG, ` SEEKDONE `);
          this.playTime = param as number
          this.playTimeFormat = getVideoDuration(this.playTime)
          Log.showInfo(TAG, ` SEEKDONE : ${this.playTime}`);
          break
        }
        case PlayerEventState.PLAY_MODE: {
          // 系统卡片可独立修改模式，页面图标不能只依赖本地点击更新。
          this.loopPlayState = param as LoopPlayState
          break
        }
        case PlayerEventState.SPEED: {
          this.playSpeed = param as PlaySpeed
          Log.showInfo(TAG, ` SPEED: ${this.playSpeed}`);
          this.createAudioPlayAnimate()
          break
        }
        case PlayerEventState.VOLUME: {
          this.volumeValue = Math.floor(param as number * 100)
          break
        }
        case PlayerEventState.IDLE: {
          this.setDefaultData()
          if (this.playingMediaType == FileType.AUDIO) {
            this.audioAnimatorResult?.cancel()
          }
          break
        }
        case PlayerEventState.ERROR: {
          this.setDefaultData()
          if (this.playingMediaType == FileType.AUDIO) {
            this.audioAnimatorResult?.cancel()
          }
          Log.showError(TAG, ` ERROR : ${JSON.stringify(param)}`);
          break
        }
        case PlayerEventState.PLAYLIST_COMPLETED: {
          this.showBottomLayout()
          break
        }
      }
    })
  }

  setContext(context: UIContext) {
    this.uiContext = context
    this.mediaPlayerController.setContext(context.getHostContext())
  }

  setMainWindow(mainWindow: window.Window | undefined): void {
    this.mainWindow = mainWindow
    this.updateKeepScreenOn()
  }

  setAppForeground(foreground: boolean): void {
    this.isAppForeground = foreground
    this.updateKeepScreenOn()
  }

  // 页面销毁时释放 VM 持有的 UI 资源，避免定时器与动画回调继续访问已失效的上下文。
  onDestroy(): void {
    if (this.autoHiddenTimer !== undefined && this.autoHiddenTimer !== -1) {
      clearTimeout(this.autoHiddenTimer)
    }
    this.autoHiddenTimer = undefined
    this.stopAudioPlayAnimate()
    this.audioAnimatorResult = undefined
    // 解除挂起的等待，否则拖动进度的 Promise 永不结束。
    if (this.pausedResolver) {
      this.pausedResolver()
      this.pausedResolver = null
    }
    this.mediaPlayerController.off(TAG)
    this.uiContext = null
  }

  private updateKeepScreenOn(): void {
    const mainWindow = this.mainWindow
    if (!mainWindow) {
      return
    }
    // 串行执行并读取最新状态，避免迟到的开启请求覆盖暂停或退出时的解除。
    this.keepScreenOnTask = this.keepScreenOnTask.then(async (): Promise<void> => {
      if (mainWindow !== this.mainWindow) {
        return
      }
      const keepScreenOn = this.isAppForeground && this.isPlaybackReady &&
        this.mediaPlayerController.getPlayerState() === AVPlayerState.PLAYING
      await AppUtils.setWindowKeepScreenOn(mainWindow, keepScreenOn)
    })
  }

  /**
   * 还原默认播放显示数据
   */
  setDefaultData(): void {
    this.isPlaybackReady = false
    this.updateKeepScreenOn()
    this.isPlaying = false
    this.isMasked = true
    this.playMediaName = ''
    this.totalTimeFormat = '00:00:00'
    this.playTimeFormat = '00:00:00'
    this.playTime = 0
    this.totalTime = 0
  }

  setSurfaceId(surfaceId: string) {
    this.surfaceId = surfaceId
    this.mediaPlayerController.setSurfaceId(this.surfaceId)
  }

  setVideoLayoutSize(width: number, height: number) {
    this.xComponentLayout.width = width
    this.xComponentLayout.height = height
    if (this.videoLayout.height != 0 && this.videoLayout.width != 0) {
      this.cropVideoLayout()
    }
  }

  cropVideoLayout() {
    let scale = Math.min(this.xComponentLayout.width / this.videoLayout.width,
      this.xComponentLayout.height / this.videoLayout.height)
    this.xComponentController.setXComponentSurfaceRect({
      surfaceWidth: vp2px(this.videoLayout.width * scale),
      surfaceHeight: vp2px(this.videoLayout.height * scale)
    })
  }

  playOrPauseClick() {
    if (this.playMediaName != '') {
      this.isPlaying ? this.mediaPlayerController.pausePlay() : this.mediaPlayerController.play()
    }
  }

  setPlaybackRate(speed: PlaySpeed) {
    this.playSpeed = speed
    this.mediaPlayerController.setPlaybackRate(speed)
  }

  getLoopPlayState(state: LoopPlayState) {
    switch (state) {
      case LoopPlayState.SEQUENCE:
        return LoopPlayState.LIST_LOOP
      case LoopPlayState.SINGLE_REPEAT:
        return LoopPlayState.SEQUENCE
      case LoopPlayState.LIST_LOOP:
        return LoopPlayState.SINGLE_REPEAT
    }
  }

  setLoopPlayState(state: LoopPlayState) {
    this.loopPlayState = state
    Log.showInfo(TAG, ` setLoopPlayState : ${state} `);
    this.mediaPlayerController.setLoopPlayMode(state)
  }

  volumeMuteClick() {
    this.volumeIsMute = !this.volumeIsMute
    this.mediaPlayerController.setMediaMuted(this.volumeIsMute)
  }

  previousClick() {
    this.mediaPlayerController.playPreviousMedia()
  }

  nextClick() {
    this.mediaPlayerController.playNextMedia()
  }

  volumeSliderChange(volume: number) {
    this.volumeValue = volume
    if (this.volumeIsMute) {
      this.volumeIsMute = false
      this.mediaPlayerController.setMediaMuted(this.volumeIsMute)
    }
    this.mediaPlayerController.setMediaVolume(volume)
  }

  private enqueueSliderTask(task: () => Promise<void>): void {
    this.sliderQueue = this.sliderQueue
      .then(() => task())
      .catch((e: BusinessError) => {
        Log.showError(TAG, `sliderQueue error: ${JSON.stringify(e)}`)
      })
  }

  private waitPaused(): Promise<void> {
    return new Promise((resolve) => {
      let timer: number = -1
      const resolver = () => {
        if (timer !== -1) {
          clearTimeout(timer)
        }
        resolve()
      }
      this.pausedResolver = resolver
      timer = setTimeout(() => {
        // 超时仍未收到 paused，不能让拖动队列一直挂起。
        if (this.pausedResolver === resolver) {
          this.pausedResolver = null
        }
        resolve()
      }, PAUSED_WAIT_TIMEOUT_MS)
    })
  }

  playSliderChange(value: number, mode: SliderChangeMode) {
    this.enqueueSliderTask(async () => {
      const playerState = this.mediaPlayerController.getPlayerState()
      Log.showInfo(TAG, ` value : ${value} , mode : ${mode}, playerState : ${playerState}`)
      if (!playbackControlAllowStates.includes(playerState)) {
        return
      }
      switch (mode) {
        case SliderChangeMode.Begin:
          this.playSeeking = true
          if (playerState == AVPlayerState.PLAYING) {
            this.needPlaying = true
            this.mediaPlayerController.pausePlay()
            await this.waitPaused() // 等真正 paused
          }
          break
        case SliderChangeMode.Moving:
          this.pendingSeekValue = value
          // 节流下发 seek
          const now = Date.now()
          if (now - this.lastSeekTs > 150) {
            this.lastSeekTs = now
            this.mediaPlayerController.setSeekTime(value)
          }
          break
        case SliderChangeMode.Click:
          this.playSeeking = true
          this.mediaPlayerController.setSeekTime(value)
          break
        case SliderChangeMode.End:
          this.playSeeking = false
          // End 的时候，如果有 Moving 产生的最新值，用最新值 seek
          if (this.pendingSeekValue >= 0) {
            this.mediaPlayerController.setSeekTime(this.pendingSeekValue)
            this.pendingSeekValue = -1
          } else {
            this.mediaPlayerController.setSeekTime(value)
          }
          if (this.needPlaying) {
            this.needPlaying = false
            await this.mediaPlayerController.play()
          }
          break
      }
    })
  }

  createAudioPlayAnimate() {
    if (this.uiContext) {
      const speed = playSpeedToRate(this.playSpeed)
      // 根据倍速计算旋转一圈的时间
      let duration = FILM_BASE_DURATION_MS / speed
      const startAngle = this.audioFilmRotate % 360
      const endAngle = startAngle + 360
      const options: AnimatorOptions = {
        duration: duration,
        easing: 'linear',
        delay: 0,
        fill: 'forwards',
        direction: 'normal',
        iterations: 1,
        begin: startAngle,
        end: endAngle
      }
      // 存在动画效果则重置
      if (this.audioAnimatorResult) {
        this.audioAnimatorResult.reset(options)
      } else {
        this.audioAnimatorResult = this.uiContext.createAnimator(options)
      }
      this.audioAnimatorResult.onFrame = (value: number) => {
        this.audioFilmRotate = value
      }
      this.audioAnimatorResult.onFinish = () => {
        if (this.isAudioAnimating) {
          this.audioAnimatorResult?.play()
        }
      }
    }
  }

  playAudioPlayAnimate() {
    this.isAudioAnimating = true
    this.audioAnimatorResult?.play()
  }

  stopAudioPlayAnimate() {
    this.isAudioAnimating = false
    this.audioAnimatorResult?.cancel()
  }

  pauseAudioPlayAnimate() {
    this.isAudioAnimating = false
    this.audioAnimatorResult?.pause()
  }

  async setFullscreen(): Promise<void> {
    // PC 窗口切换是异步操作，避免连续点击重复发起请求。
    if (this.isFullscreenChanging) {
      Log.showInfo(TAG, 'setFullscreen skipped: window mode is changing')
      return
    }
    const fullscreen = !this.isFullscreen
    this.isFullscreenChanging = true
    try {
      Log.showInfo(TAG, `setFullscreen begin, fullscreen=${fullscreen}`)
      const context = this.uiContext?.getHostContext()
      if (!context) {
        Log.showError(TAG, 'setFullscreen skipped: host context is undefined')
        return
      }
      const win = await window.getLastWindow(context)
      if (fullscreen) {
        await win.maximize(window.MaximizePresentation.ENTER_IMMERSIVE)
      } else {
        await win.recover()
      }
      // PC 窗口操作成功后再更新状态，避免调用失败时界面状态错乱。
      this.isFullscreen = fullscreen
      Log.showInfo(TAG, `setFullscreen succeeded, isFullscreen=${this.isFullscreen}`)
      if (fullscreen) {
        setTimeout(() => {
          this.autoHideBottomLayout()
        }, FULLSCREEN_AUTO_HIDE_DELAY_MS)
      } else {
        this.showBottomLayout()
      }
    } catch (error) {
      const err = error as BusinessError
      Log.showError(TAG, `setFullscreen failed, fullscreen=${fullscreen}, ` +
        `code=${err.code}, message=${err.message}`)
    } finally {
      this.isFullscreenChanging = false
    }
  }

  showBottomLayout() {
    if (this.autoHiddenTimer != -1) {
      clearTimeout(this.autoHiddenTimer)
      this.autoHiddenTimer = -1
    }
    this.isBottomLayoutVisible = true
  }

  hideBottomLayout() {
    // 音频模式下不支持隐藏
    if (this.playingMediaType == FileType.AUDIO) {
      this.showBottomLayout()
      return
    }
    if (this.autoHiddenTimer != -1) {
      clearTimeout(this.autoHiddenTimer)
      this.autoHiddenTimer = -1
    }
    this.isBottomLayoutVisible = false
  }

  autoHideBottomLayout() {
    this.showBottomLayout()
    // 音频播放、非全屏状态长显
    if (this.playingMediaType == FileType.AUDIO || !this.isFullscreen || !this.isPlaying) {
      return
    }
    if (this.autoHiddenTimer != -1) {
      clearTimeout(this.autoHiddenTimer)
      this.autoHiddenTimer = -1
    }
    this.autoHiddenTimer = setTimeout(() => {
      this.isBottomLayoutVisible = false
    }, 5000)
  }

  getBottomPlayerPopupText() {
    const textMap: Record<string, Resource> = {
      [PopupHoverId.PREVIOUS]: $r('app.string.tip_previous'),
      [PopupHoverId.NEXT]: $r('app.string.tip_next'),
      [PopupHoverId.PLAY_TIME]: $r('app.string.tip_play_time'),
      [PopupHoverId.TOTAL_TIME]: $r('app.string.tip_total_time'),
    }
    const value = textMap[this.bottomPlayerHoverId]
    if (value !== undefined) {
      return value
    }
    switch (this.bottomPlayerHoverId) {
      case PopupHoverId.PLAY_TOGGLE:
        return this.isPlaying ? $r('app.string.tip_pause') : $r('app.string.tip_play')
      case PopupHoverId.PLAY_SPEED:
        return $r('app.string.tip_play_speed', this.playSpeed)
      case PopupHoverId.FULLSCREEN:
        return this.isFullscreen ? $r('app.string.tip_exit_fullscreen') : $r('app.string.tip_fullscreen')
      case PopupHoverId.VOLUME:
        return this.volumeIsMute ? $r('app.string.tip_muted') : $r('app.string.tip_volume', this.volumeValue)
      case PopupHoverId.LOOP_MODE:
        switch (this.loopPlayState) {
          case LoopPlayState.SEQUENCE:
            return $r('app.string.tip_loop_sequence')
          case LoopPlayState.SINGLE_REPEAT:
            return $r('app.string.tip_loop_single')
          default:
            return $r('app.string.tip_loop_list')
        }
      default:
        return ''
    }
  }

  handleMediaDropAndPlay(records: unifiedDataChannel.UnifiedRecord[]) {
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
    Log.showInfo(TAG, 'uriList: ' + JSON.stringify(uriList))
    this.mediaPlayerController.dropMediaToPlay(uriList)
  }
}