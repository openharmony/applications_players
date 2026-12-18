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

import media from '@ohos.multimedia.media';
import { BusinessError } from '@kit.BasicServicesKit'
import { Log } from '../utils/Log';
import {
  AVPlayerState,
  avplayerStateSet,
  playAllowStates,
  PlayerEventCallback,
  PlayerEventParam,
  PlayerEventState,
  resetAllowStates,
  playbackControlAllowStates,
  VideoSize
} from '../constants/PlayerConstants';

const TAG = 'AVPlayerService'

export class AVPlayerService {
  private avPlayer: media.AVPlayer | null = null
  private avPlayerStat: AVPlayerState = AVPlayerState.IDLE
  private mediaFilePath: string = ''
  private surfaceId: string = ''
  private lastTime: number = 0
  private duration: number = 0
  private volumeValue: number = 0.5
  private volumeIsMute: boolean = false
  private pauseOnInit: boolean = false
  private mediaLoop: boolean = false
  private mediaSpeed: media.PlaybackSpeed = media.PlaybackSpeed.SPEED_FORWARD_1_00_X
  private lastReportSecond: number = -1
  private position: number = 0
  private isSeeking: boolean = false
  private seekTarget: number = 0
  private prepareResolve?: () => void
  private onPlayerStateListeners: Map<string, PlayerEventCallback> = new Map()
  private mAVPlayerStateChange: media.OnAVPlayerStateChangeHandle =
    (state: string, reason: media.StateChangeReason) => {
      this.avPlayerStateChangeCallBack(state, reason)
    }
  private mAVPlayerErrorChange: ErrorCallback =
    (msg: BusinessError) => {
      this.avPlayerErrorChange(msg)
    }
  private mAVPlayerSeekDoneChange: Callback<number> =
    (seekDoneTime: number) => {
      this.avPlayerSeekDoneChange(seekDoneTime)
    }
  private mAVPlayerSpeedDoneChange: Callback<number> =
    (speedDoneTime: number) => {
      this.avPlayerSpeedDoneChange(speedDoneTime)
    }
  private mAVPlayerVolumeChange: Callback<number> =
    (vol: number) => {
      this.avPlayerVolumeChange(vol)
    }
  private mAVPlayerTimeUpdateChange: Callback<number> =
    (time: number) => {
      this.avPlayerTimeUpdateChange(time)
    }
  private mAVPlayerDurationUpdateChange: Callback<number> =
    (time: number) => {
      this.avPlayerDurationUpdateChange(time)
    }
  private mAVPlayerVideoSizeChange =
    (width: number, height: number) => {
      this.avPlayerVideoSizeChange(width, height)
    }
  private mAVPlayerEndOfStreamChange =
    () => {
      this.avPlayerEndOfStreamChange()
    }

  constructor() {
    this.initAVPlayer()
  }

  async initAVPlayer() {
    try {
      this.avPlayer = await media.createAVPlayer()
      this.avPlayer.on('stateChange', this.mAVPlayerStateChange)
      this.avPlayer.on('error', this.mAVPlayerErrorChange)
      this.avPlayer.on('seekDone', this.mAVPlayerSeekDoneChange)
      this.avPlayer.on('speedDone', this.mAVPlayerSpeedDoneChange)
      this.avPlayer.on('volumeChange', this.mAVPlayerVolumeChange)
      this.avPlayer.on('timeUpdate', this.mAVPlayerTimeUpdateChange)
      this.avPlayer.on('durationUpdate', this.mAVPlayerDurationUpdateChange)
      this.avPlayer.on('videoSizeChange', this.mAVPlayerVideoSizeChange)
      this.avPlayer.on('endOfStream', this.mAVPlayerEndOfStreamChange)
    } catch (e) {

    }
  }

  async releaseAVPlayer() {
    if (this.avPlayer) {
      try {
        if (this.avPlayer.state != 'released') {
          this.avPlayer.off('stateChange', this.mAVPlayerStateChange)
          this.avPlayer.off('error', this.mAVPlayerErrorChange)
          this.avPlayer.off('seekDone', this.mAVPlayerSeekDoneChange)
          this.avPlayer.off('speedDone', this.mAVPlayerSpeedDoneChange)
          this.avPlayer.off('volumeChange', this.mAVPlayerVolumeChange)
          this.avPlayer.off('timeUpdate', this.mAVPlayerTimeUpdateChange)
          this.avPlayer.off('durationUpdate', this.mAVPlayerDurationUpdateChange)
          this.avPlayer.off('videoSizeChange', this.mAVPlayerVideoSizeChange)
          this.avPlayer.off('endOfStream', this.mAVPlayerEndOfStreamChange)
          await this.avPlayer.release()
        }
      } catch (error) {
        const errorMsg = error as BusinessError
        this.avPlayerErrorChange(errorMsg)
      } finally {
        this.avPlayer = null
      }
    }
  }

  setSurfaceId(surfaceId: string) {
    this.surfaceId = surfaceId
  }

  cancelPrepare(): void {
    // 取消时先解除初始化等待，避免排队的停止操作被阻塞。
    this.prepareResolve?.()
    this.prepareResolve = undefined
  }

  async initAndPlay(url: string, mediaFilePath: string, pauseOnInit: boolean): Promise<void> {
    return new Promise<void>(async (resolve) => {
      this.prepareResolve = resolve
      try {
        this.mediaFilePath = mediaFilePath
        this.pauseOnInit = pauseOnInit
        if (!url.startsWith('fd://')) {
          // 无效地址不会进入准备流程，需清除等待回调以免后续状态事件误判。
          this.cancelPrepare()
          return
        }
        Log.showInfo(TAG, `play`)
        if (this.avPlayer) {
          Log.showInfo(TAG, `avPlayer : reset`)
          Log.showInfo(TAG, `avPlayer : ${this.avPlayer.url}`)
          await this.reset()
          // reset 期间可能已取消初始化，不能再设置旧 URL。
          if (this.prepareResolve !== resolve) {
            return
          }
          this.avPlayer.url = url
        } else {
          // 播放器不存在时不会收到准备回调，不能保留未完成的等待。
          this.cancelPrepare()
        }
      } catch (error) {
        // 旧初始化的迟到异常不能结束新的初始化等待。
        if (this.prepareResolve === resolve) {
          const errorMsg = error as BusinessError
          this.avPlayerErrorChange(errorMsg)
        }
        resolve()
      }
    })
  }

  async resumePlay() {
    if (this.avPlayer) {
      await this.play()
    }
  }

  getState(): AVPlayerState {
    if (this.avPlayer && avplayerStateSet.has(this.avPlayer.state)) {
      return this.avPlayer.state as AVPlayerState
    }
    return AVPlayerState.RELEASED
  }

  async play() {
    if (this.avPlayer) {
      try {
        if (playAllowStates.includes(this.avPlayer.state)) {
          await this.avPlayer.play()
        }
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` play Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  async pause() {
    if (this.avPlayer) {
      try {
        if (this.avPlayer.state == 'playing') {
          await this.avPlayer.pause()
        }
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` pause Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  async reset() {
    if (this.avPlayer) {
      try {
        if (resetAllowStates.includes(this.avPlayer.state)) {
          this.lastTime = 0
          this.lastReportSecond = -1
          this.duration = 0
          this.position = 0
          // 复位后旧的定位等待不再有效，避免新媒体的进度回调被丢弃。
          this.isSeeking = false
          await this.avPlayer.reset()
        }
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` reset Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  async stop() {
    if (this.avPlayer) {
      try {
        if (playbackControlAllowStates.includes(this.avPlayer.state)) {
          await this.avPlayer.stop()
        }
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` stop Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  async prepare() {
    if (this.avPlayer) {
      try {
        await this.avPlayer.prepare()
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` prepare Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  setVolume(volume: number) {
    this.volumeValue = volume
    if (this.avPlayer && playbackControlAllowStates.includes(this.avPlayer.state)) {
      this.avPlayer.setVolume(volume)
    }
  }

  setPlaybackRate(speed: media.PlaybackSpeed) {
    this.mediaSpeed = speed
    if (this.avPlayer && playbackControlAllowStates.includes(this.avPlayer.state)) {
      try {
        Log.showError(TAG, ` setPlaybackRate , ${this.mediaSpeed} ,state:  ${speed}`);
        this.avPlayer.setSpeed(speed)
      } catch (error) {
        const errorMsg = error as BusinessError
        this.avPlayerErrorChange(errorMsg)
      }
    }
  }

  getPlaybackRate() {
    return this.mediaSpeed
  }

  getPauseOnInit() {
    return this.pauseOnInit
  }

  /**
   * 禁音设置
   * @param mediaType 媒体类型
   * @param muted 静音开关
   */
  async setMediaMuted(muted: boolean) {
    this.volumeIsMute = muted
    if (this.avPlayer && playbackControlAllowStates.includes(this.avPlayer.state)) {
      try {
        await this.avPlayer.setMediaMuted(media.MediaType.MEDIA_TYPE_AUD, muted)
      } catch (error) {
        const errorMsg = error as BusinessError
        this.avPlayerErrorChange(errorMsg)
      }
    }
  }

  setMediaLoop(loop: boolean) {
    this.mediaLoop = loop
    if (this.avPlayer && playbackControlAllowStates.includes(this.avPlayer.state)) {
      this.avPlayer.loop = loop
    }
  }

  seek(timeMs: number) {
    if (this.avPlayer && playbackControlAllowStates.includes(this.avPlayer.state)) {
      this.isSeeking = true
      this.seekTarget = timeMs
      this.lastTime = timeMs
      this.lastReportSecond = Math.floor(timeMs / 1000)
      try {
        this.avPlayer.seek(timeMs, media.SeekMode.SEEK_CLOSEST)
      } catch (error) {
        // 定位失败不能保留等待标记，否则后续进度回调会被一直丢弃。
        this.isSeeking = false
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` seek Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  setPosition(position: number) {
    this.position = position
  }

  async avPlayerStateChangeCallBack(state: string, reason: media.StateChangeReason) {
    Log.showInfo(TAG, `avPlayer state change : ${state}`);
    if (!this.avPlayer) {
      return
    }
    switch (state) {
      case AVPlayerState.IDLE: {
        this.avPlayerStat = AVPlayerState.IDLE
        break
      }
      case AVPlayerState.INITIALIZED: {
        this.avPlayerStat = AVPlayerState.INITIALIZED
        const prepareResolve = this.prepareResolve
        this.changeNotify(PlayerEventState.INITIALIZED)
        try {
          // 状态通知可能触发取消，绑定渲染表面之前需再次确认初始化仍有效。
          if (!prepareResolve || this.prepareResolve !== prepareResolve) {
            break
          }
          // 渲染表面失效时赋值也可能抛错，需与 prepare 一起捕获。
          this.avPlayer.surfaceId = this.surfaceId
          await this.avPlayer.prepare()
        } catch (error) {
          // 忽略已取消或已结束的 prepare 异常，避免干扰后续初始化。
          if (this.prepareResolve === prepareResolve) {
            const errorMsg = error as BusinessError
            this.avPlayerErrorChange(errorMsg)
          }
        }
        break
      }
      case AVPlayerState.PREPARED: {
        this.avPlayerStat = AVPlayerState.PREPARED
        // 取消后仍可能收到 prepared 回调，不能再自动播放。
        if (!this.prepareResolve) {
          break
        }
        try {
          this.setDefaultConfig()
          // 跳到指定时间帧
          this.seek(this.position)
          this.position = 0
          if (this.pauseOnInit) {
            this.changeNotify(PlayerEventState.PAUSED)
          } else {
            this.play()
          }
        } catch (error) {
          // 初始 seek 等同步操作失败时也要结束等待，避免播放队列阻塞。
          const errorMsg = error as BusinessError
          this.avPlayerErrorChange(errorMsg)
        }
        this.prepareResolve?.()
        this.prepareResolve = undefined
        break
      }
      case AVPlayerState.PLAYING: {
        this.avPlayerStat = AVPlayerState.PLAYING
        this.changeNotify(PlayerEventState.PLAYING)
        break
      }
      case AVPlayerState.PAUSED: {
        this.avPlayerStat = AVPlayerState.PAUSED
        this.changeNotify(PlayerEventState.PAUSED)
        break
      }
      case AVPlayerState.COMPLETED: {
        this.avPlayerStat = AVPlayerState.COMPLETED
        this.lastTime = 0
        this.lastReportSecond = -1
        this.changeNotify(PlayerEventState.TIMEUPDATE, this.duration)
        this.changeNotify(PlayerEventState.COMPLETED)
        break
      }
      case AVPlayerState.STOPPED: {
        this.avPlayerStat = AVPlayerState.STOPPED
        this.changeNotify(PlayerEventState.IDLE)
        break
      }
      case AVPlayerState.RELEASED: {
        this.avPlayerStat = AVPlayerState.RELEASED
        this.changeNotify(PlayerEventState.IDLE)
        break
      }
      case AVPlayerState.ERROR: {
        this.avPlayerStat = AVPlayerState.ERROR
        this.changeNotify(PlayerEventState.IDLE)
        this.prepareResolve?.()
        this.prepareResolve = undefined
        break
      }
      default: {
        this.avPlayerStat = AVPlayerState.IDLE
        this.changeNotify(PlayerEventState.IDLE)
        break
      }
    }
  }

  avPlayerErrorChange(msg: BusinessError) {
    // 不依赖 ERROR 状态通知结束等待，避免初始化异常阻塞播放队列。
    this.cancelPrepare()
    // 错误处理逻辑
    Log.showInfo(TAG, ` avPlayerErrorChange , code : ${msg.code} , msg : ${msg.message} `);
    this.changeNotify(PlayerEventState.ERROR, { path: this.mediaFilePath, code: msg.code, message: msg.message })
  }


  avPlayerSeekDoneChange(seekDoneTime: number) {
    Log.showInfo(TAG, ` avPlayerSeekDoneChange : ${seekDoneTime} `);
    // 定位完成才是等待标记的结束信号，不能只依赖进度回调靠近目标位置。
    this.isSeeking = false
    // 监听seek生效的事件
    this.changeNotify(PlayerEventState.SEEK_DONE, seekDoneTime)
  }

  avPlayerSpeedDoneChange(speed: number) {
    // 监听setPlaybackRate生效的事件
    this.changeNotify(PlayerEventState.SPEED, speed)
  }

  avPlayerVolumeChange(vol: number) {
    // 监听setVolume生效的事件
    this.changeNotify(PlayerEventState.VOLUME, vol)
  }

  avPlayerTimeUpdateChange(time: number) {
    if (this.isSeeking) {
      if (Math.abs(time - this.seekTarget) < 1000) {
        this.isSeeking = false
      } else {
        return
      }
    }

    // 严格递增保护（允许 300ms 抖动）
    if (time + 300 < this.lastTime) {
      return
    }
    // 更新时间
    this.lastTime = time
    const currentSecond = Math.floor(time / 1000)
    // 秒数没变就不通知
    if (currentSecond === this.lastReportSecond) {
      return
    }
    this.lastReportSecond = currentSecond
    this.changeNotify(PlayerEventState.TIMEUPDATE, time)
  }

  avPlayerDurationUpdateChange(time: number) {
    Log.showInfo(TAG, ` avPlayerDurationUpdateChange : ${time} `);
    this.duration = time
    this.changeNotify(PlayerEventState.DURATION_UPDATE, time)
  }

  avPlayerVideoSizeChange(width: number, height: number) {
    Log.showInfo(TAG, ` avPlayerVideoSizeChange : ${width} , ${height} `);
    const videoSize: VideoSize = { width, height }
    this.changeNotify(PlayerEventState.VIDEO_SIZE, videoSize)
  }

  avPlayerEndOfStreamChange() {
    Log.showInfo(TAG, ` avPlayerEndOfStreamChange `);
    if (this.avPlayer?.loop) {
      this.changeNotify(PlayerEventState.TIMEUPDATE, 0)
    }
    // 延时加载,解决最后一帧TIMEUPDATE冲掉lastTime
    setTimeout(() => {
      this.lastTime = 0
    }, 100)
  }

  async setDefaultConfig() {
    if (this.avPlayer) {
      try {
        this.setVolume(this.volumeValue)
        await this.setMediaMuted(this.volumeIsMute)
        this.setPlaybackRate(this.mediaSpeed)
        this.avPlayer.loop = this.mediaLoop
      } catch (error) {
        Log.showError(TAG, ` setMediaMuted error,  `);
      }
    }
  }

  on(name: string, changeListener: PlayerEventCallback) {
    this.onPlayerStateListeners.set(name, changeListener)
  }

  off(name: string) {
    if (this.onPlayerStateListeners.has(name)) {
      this.onPlayerStateListeners.delete(name)
    }
  }

  changeNotify(state: PlayerEventState, param?: PlayerEventParam) {
    this.onPlayerStateListeners.forEach((callback) => {
      try {
        callback(state, param)
      } catch (e) {
        Log.showError(TAG, `changeNotify callback error`)
      }
    })
  }
}