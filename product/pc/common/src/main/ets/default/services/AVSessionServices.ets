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

import { avSession } from '@kit.AVSessionKit';
import { backgroundTaskManager } from '@kit.BackgroundTasksKit';
import { AVSessionEvent, AVSessionEventCallback,
  AVSessionEventParam,
  AVSessionType,
  LoopPlayState,
  PlayerEventState } from '../constants/PlayerConstants';
import { Log } from '../utils/Log';
import { common, wantAgent, WantAgent } from '@kit.AbilityKit';

const TAG = 'AVSessionService'
const LAUNCH_REQUEST_CODE = 0

export class AVSessionService {
  private static instance: AVSessionService;
  private context: common.UIAbilityContext | undefined
  private aVSession: avSession.AVSession | null = null
  // 启动目标随当前 Ability 生成，不能固定指向某一端的模块。
  private launchWant: WantAgent | undefined
  private isActivated: boolean = false
  private isBackgroundRunning: boolean = false
  private onPlayerListeners: Map<string, AVSessionEventCallback> = new Map()

  static getInstance() {
    if (!AVSessionService.instance) {
      AVSessionService.instance = new AVSessionService();
    }
    return AVSessionService.instance;
  }

  setContext(context: Context | undefined): void {
    // 播放页面的宿主为 UIAbility，使用其信息生成本端的启动目标。
    this.context = context as common.UIAbilityContext | undefined
  }

  async initAVSession(type: AVSessionType): Promise<void> {
    if (!this.context) {
      return
    }
    try {
      if (!this.aVSession || this.aVSession.sessionType !== type) {
        await this.destroy()
        this.aVSession = await avSession.createAVSession(this.context, TAG, type)
      }
    } catch (error) {
      const errorMsg = error as BusinessError
      Log.showInfo(TAG, ` initAVSession Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
    }
    Log.showInfo(TAG,
      ` initAVSession : ${this.aVSession?.sessionId} ,  AVSession Type : ${this.aVSession?.sessionType}`);
  }

  getSessionId() {
    return this.aVSession?.sessionId ?? ''
  }

  /**
   * 激活AVSession
   */
  async activate(): Promise<void> {
    if (this.aVSession) {
      try {
        // 同类型媒体复用会话，不能每次切换都重复注册系统控制回调。
        if (!this.isActivated) {
          await this.aVSession.activate()
          this.registerSessionListener()
          this.isActivated = true
        }
        if (this.launchWant) {
          await this.activateBackgroundTask(this.launchWant)
        }
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` activate Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  async destroy(): Promise<void> {
    // 后台任务与会话一并释放，避免停止播放后仍保留运行通知。
    await this.unActivateBackgroundTask()
    try {
      this.unRegisterSessionListener()
      await this.aVSession?.destroy()
    } catch (error) {
      const errorMsg = error as BusinessError
      Log.showInfo(TAG, ` destroy Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
    } finally {
      this.aVSession = null
      this.launchWant = undefined
      this.isActivated = false
    }
  }

  /**
   * 设置播放元数据
   * @param metadata
   */
  async setAVMetadata(metadata: avSession.AVMetadata) {
    if (this.aVSession) {
      try {
        await this.aVSession.setAVMetadata(metadata)
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` setAVMetadata Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  /**
   * 设置播放状态
   * @param state
   */
  async setAVPlaybackState(state: avSession.AVPlaybackState): Promise<void> {
    if (this.aVSession) {
      try {
        await this.aVSession.setAVPlaybackState(state)
        // 上报成功不代表卡片已刷新，记录实际数据以区分上报与显示问题。
        Log.showInfo(TAG, `setAVPlaybackState success : ${JSON.stringify(state)}`)
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, `setAVPlaybackState failed : ${JSON.stringify(state)}, ` +
          `error code : ${errorMsg.code}, msg : ${errorMsg.message}`);
      }
    }
  }

  async setLaunchAbility(): Promise<void> {
    const context = this.context
    const session = this.aVSession
    if (!context || !session) {
      return
    }
    try {
      // 系统接口需要实际 WantAgent，且入口必须取当前 Ability，兼容 PC 与 Phone。
      if (!this.launchWant) {
        const wantAgentInfo: wantAgent.WantAgentInfo = {
          wants: [{
            bundleName: context.abilityInfo.bundleName,
            moduleName: context.abilityInfo.moduleName,
            abilityName: context.abilityInfo.name
          }],
          actionType: wantAgent.OperationType.START_ABILITY,
          requestCode: LAUNCH_REQUEST_CODE,
          wantAgentFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
        }
        this.launchWant = await wantAgent.getWantAgent(wantAgentInfo)
      }
      await session.setLaunchAbility(this.launchWant)
    } catch (error) {
      const errorMsg = error as BusinessError
      Log.showInfo(TAG, ` setLaunchAbility Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
    }
  }

  registerSessionListener() {
    if (this.aVSession) {
      try {
        this.aVSession.on('play', () => {
          Log.showInfo(TAG, 'on play entry');
          this.changeNotify(AVSessionEvent.PLAY)
        })
        this.aVSession.on('pause', () => {
          Log.showInfo(TAG, 'on pause entry');
          this.changeNotify(AVSessionEvent.PAUSE)
        })
        this.aVSession.on('stop', () => {
          Log.showInfo(TAG, 'on stop entry');
          this.changeNotify(AVSessionEvent.STOP)
        })
        this.aVSession.on('playNext', () => {
          Log.showInfo(TAG, 'on playNext entry');
          this.changeNotify(AVSessionEvent.PLAY_NEXT)
        })
        this.aVSession.on('playPrevious', () => {
          Log.showInfo(TAG, 'on playPrevious entry');
          this.changeNotify(AVSessionEvent.PLAY_PREVIOUS)
        })
        this.aVSession.on('fastForward', () => {
          Log.showInfo(TAG, 'on fastForward entry');
          this.changeNotify(AVSessionEvent.FAST_FORWARD)
        })
        this.aVSession.on('rewind', () => {
          Log.showInfo(TAG, 'on rewind entry');
          this.changeNotify(AVSessionEvent.REWIND)
        })
        this.aVSession.on('playWithAssetId', () => {
          Log.showInfo(TAG, 'on playWithAssetId entry');
          this.changeNotify(AVSessionEvent.PLAY_WITH_ASSET_ID)
        })
        this.aVSession.on('seek', (timeMs: number): void => {
          Log.showInfo(TAG, `on seek entry : ${timeMs}`);
          // 系统拖动给出毫秒位置，需保留目标时间才能驱动播放器定位。
          this.changeNotify(AVSessionEvent.SEEK, timeMs)
        })
        this.aVSession.on('setSpeed', (data) => {
          Log.showInfo(TAG, `on setSpeed entry : ${data}`);
          this.changeNotify(AVSessionEvent.SET_SPEED, data)
        })
        // 两种系统指令都携带模式值，不能仅记录日志而丢失控制请求。
        this.aVSession.on('setLoopMode', (mode: avSession.LoopMode): void => {
          Log.showInfo(TAG, `on setLoopMode entry : ${mode}`);
          let tabMode = LoopPlayState.SEQUENCE
          if (mode == avSession.LoopMode.LOOP_MODE_SEQUENCE) {
            tabMode = LoopPlayState.LIST_LOOP
          } else if (mode == avSession.LoopMode.LOOP_MODE_LIST) {
            tabMode = LoopPlayState.SINGLE_REPEAT
          } else {
            tabMode = LoopPlayState.SEQUENCE
          }
          this.changeNotify(AVSessionEvent.SET_LOOP_MODE, tabMode)
        })
        this.aVSession.on('setTargetLoopMode', (mode: avSession.LoopMode): void => {
          Log.showInfo(TAG, `on setTargetLoopMode entry : ${mode}`);
          this.changeNotify(AVSessionEvent.SET_TARGET_LOOP_MODE, mode)
        })
        this.aVSession.on('skipToQueueItem', () => {
          Log.showInfo(TAG, 'on skipToQueueItem entry');
        })
        this.aVSession.on('handleKeyEvent', () => {
          Log.showInfo(TAG, 'on handleKeyEvent entry');
        })
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` Listener Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  unRegisterSessionListener() {
    if (this.aVSession) {
      try {
        this.aVSession.off('play')
        this.aVSession.off('pause')
        this.aVSession.off('stop')
        this.aVSession.off('playNext')
        this.aVSession.off('playPrevious')
        this.aVSession.off('fastForward')
        this.aVSession.off('rewind')
        this.aVSession.off('playWithAssetId')
        this.aVSession.off('seek')
        this.aVSession.off('setSpeed')
        this.aVSession.off('setLoopMode')
        this.aVSession.off('setTargetLoopMode')
        this.aVSession.off('skipToQueueItem')
        this.aVSession.off('handleKeyEvent')
      } catch (error) {
        const errorMsg = error as BusinessError
        Log.showInfo(TAG, ` Listener Catch , error code : ${errorMsg.code} , msg : ${errorMsg.message} `);
      }
    }
  }

  async activateBackgroundTask(want: WantAgent): Promise<void> {
    if (!this.context || this.isBackgroundRunning) {
      return
    }
    try {
      // 等待申请结果，避免异步失败绕过会话激活的异常处理。
      await backgroundTaskManager.startBackgroundRunning(this.context,
        backgroundTaskManager.BackgroundMode.AUDIO_PLAYBACK, want)
      this.isBackgroundRunning = true
    } catch (error) {
      Log.showError(TAG, ` startBackgroundRunning error : ${JSON.stringify(error)} `)
    }
  }

  async unActivateBackgroundTask(): Promise<void> {
    if (!this.context || !this.isBackgroundRunning) {
      return
    }
    try {
      // 仅停止成功申请过的后台任务，销毁会话时不遗留运行状态。
      await backgroundTaskManager.stopBackgroundRunning(this.context)
      this.isBackgroundRunning = false
    } catch (error) {
      Log.showError(TAG, ` stopBackgroundRunning error : ${JSON.stringify(error)} `)
    }
  }

  on(name: string, changeListener: AVSessionEventCallback) {
    this.onPlayerListeners.set(name, changeListener)
  }

  off(name: string) {
    if (this.onPlayerListeners.has(name)) {
      this.onPlayerListeners.delete(name)
    }
  }

  changeNotify(state: AVSessionEvent, param?: AVSessionEventParam): void {
    this.onPlayerListeners.forEach((callback) => {
      // 只分发事件类型会丢失 seek 的目标位置，需透传事件参数。
      callback(state, param)
    })
  }
}