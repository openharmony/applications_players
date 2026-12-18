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

import { media } from '@kit.MediaKit'

export enum AVPlayerState {
  IDLE = 'idle',
  INITIALIZED = 'initialized',
  PREPARED = 'prepared',
  PLAYING = 'playing',
  PAUSED = 'paused',
  COMPLETED = 'completed',
  STOPPED = 'stopped',
  RELEASED = 'released',
  ERROR = 'error',
}

export const playAllowStates: string[] = [
  AVPlayerState.PREPARED,
  AVPlayerState.PAUSED,
  AVPlayerState.COMPLETED
]

// 停止、循环、跳转、倍速允许的状态
export const playbackControlAllowStates: string[] = [
  AVPlayerState.PREPARED,
  AVPlayerState.PLAYING,
  AVPlayerState.PAUSED,
  AVPlayerState.COMPLETED
]


export const resetAllowStates: string[] = [
  AVPlayerState.INITIALIZED,
  AVPlayerState.PREPARED,
  AVPlayerState.PLAYING,
  AVPlayerState.PAUSED,
  AVPlayerState.COMPLETED,
  AVPlayerState.STOPPED,
  AVPlayerState.ERROR
]

export const avplayerStateSet: Set<string> = new Set([
  AVPlayerState.IDLE,
  AVPlayerState.INITIALIZED,
  AVPlayerState.PREPARED,
  AVPlayerState.PLAYING,
  AVPlayerState.PAUSED,
  AVPlayerState.COMPLETED,
  AVPlayerState.STOPPED,
  AVPlayerState.RELEASED,
  AVPlayerState.ERROR,
])

export enum PlayerEventState {
  IDLE,
  PLAYING,
  PAUSED,
  COMPLETED,
  TIMEUPDATE,
  DURATION_UPDATE,
  VIDEO_SIZE,
  VOLUME,
  SPEED,
  SEEK_DONE,
  ERROR,
  PLAY_PREVIOUS,
  PLAY_NEXT,
  INITIALIZED,
  DROP_MEDIA,
  PLAYLIST_COMPLETED,
  EXTERNAL_MEDIA,
  PERMISSION_DENIED,
  PLAY_MODE
}

export enum AVSessionEvent {
  PLAY,
  PAUSE,
  STOP,
  PLAY_NEXT,
  PLAY_PREVIOUS,
  FAST_FORWARD,
  REWIND,
  PLAY_WITH_ASSET_ID,
  SEEK,
  SET_SPEED,
  SET_LOOP_MODE,
  SET_TARGET_LOOP_MODE,
  TOGGLE_FAVORITE,
  SKIP_TO_QUEUE_ITEM,
  HANDLE_KEY_EVENT
}

export enum LoopPlayState {
  SEQUENCE, //顺序播放
  SINGLE_REPEAT, //单曲循环
  LIST_LOOP //列表循环
}

export enum PlaySpeed {
  SPEED_0_25_X = '0.25x',
  SPEED_0_50_X = '0.5x',
  SPEED_1_00_X = '1x',
  SPEED_1_50_X = '1.5x',
  SPEED_2_00_X = '2x',
}

export enum PopupHoverId {
  NONE = 'none',
  PLAY_TOGGLE = 'play_toggle',
  PLAY_TIME = 'play_time',
  TOTAL_TIME = 'total_time',
  PLAY_SPEED = 'play_speed',
  PREVIOUS = 'previous',
  NEXT = 'next',
  VOLUME = 'volume',
  FULLSCREEN = 'fullscreen',
  LOOP_MODE = 'loop_mode',
  REFRESH = 'refresh',
  IMPORT = 'import',
  DELETE = 'delete',
  ADD = 'add',
}

/**
 * 错误码枚举（媒体播放 / 权限 / 文件系统）
 */
export enum PlayerErrorCode {
  // ===== 媒体播放相关 (5400xxxx) =====
  /** 内存分配失败 */
  MEDIA_NO_MEMORY = 5400101,
  /** 当前状态不支持此操作 */
  MEDIA_INVALID_STATE = 5400102,
  /** 发生 IO 错误 */
  MEDIA_IO_ERROR = 5400103,
  /** 操作超时 */
  MEDIA_TIMEOUT = 5400104,
  /** 播放服务异常/死亡 */
  MEDIA_SERVICE_DIED = 5400105,
  /** 不支持的媒体格式 */
  MEDIA_UNSUPPORTED_FORMAT = 5400106,
  /** 音频焦点冲突/播放被打断 */
  MEDIA_AUDIO_INTERRUPTED = 5400107,
  /** 参数错误（超出取值范围） */
  MEDIA_PARAMETER_ERROR = 5400108,
  /** 无权限，访问被拒绝 */
  PERMISSION_DENIED = 5411005,

  // ===== 文件相关 (1390xxxx) =====
  /** 操作不允许（系统层限制） */
  SYSTEM_NOT_PERMITTED = 13900001,
  /** 文件或目录不存在 */
  FILE_NOT_FOUND = 13900002,
  /** 文件名过长 */
  FILE_NAME_TOO_LONG = 13900030,
}

export interface VideoSize {
  width: number
  height: number
}

export interface ErrorMsg {
  path: string
  code: number
  message?: string
}

export type PlayerEventParam = number | VideoSize | ErrorMsg | PlaySpeed | string[] | string

export type PlayerEventCallback = (state: PlayerEventState, param?: PlayerEventParam) => void;

export const FILM_BASE_DURATION_MS = 8000

export enum AVSessionType {
  AUDIO = 'audio',
  VIDEO = 'video'
}

export type AVSessionEventParam = number

export type AVSessionEventCallback = (state: AVSessionEvent, param?: AVSessionEventParam) => void;