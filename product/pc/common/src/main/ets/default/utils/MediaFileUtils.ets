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

import { fileIo } from '@kit.CoreFileKit'
import { media } from '@kit.MediaKit'
import { FileType } from '../constants/Constans'
import { AVPlayerState, LoopPlayState, PlayerEventState, PlaySpeed } from '../constants/PlayerConstants'
import { avSession } from '@kit.AVSessionKit'
import { AUDIO_EXTENSIONS, VIDEO_EXTENSIONS } from '../config/MediaFileConfig'

const TAG = 'MediaFileUtils'

export async function getVideoMetadata(filePath: string): Promise<media.AVMetadata | undefined> {
  if (filePath.length === 0) {
    return undefined
  }
  let metadata: media.AVMetadata | null = null
  if (canIUse('SystemCapability.Multimedia.Media.AVMetadataExtractor')) {
    // 创建AVMetadataExtractor对象
    let avMetadataExtractor = await media.createAVMetadataExtractor()
    let file = fileIo.openSync(filePath, fileIo.OpenMode.READ_ONLY)
    avMetadataExtractor.fdSrc = file
    // 获取元数据
    metadata = await avMetadataExtractor.fetchMetadata()
    fileIo.closeSync(file.fd)
    avMetadataExtractor.release()
  }
  return metadata ?? undefined
}

export function getVideoResolution(metadata?: media.AVMetadata): string {
  if (!metadata || !metadata.videoWidth || !metadata.videoHeight) {
    return ''
  }
  return `${metadata.videoWidth} X ${metadata.videoHeight}`
}

export function getVideoDuration(duration: number): string {
  const totalSeconds = Math.floor(Number(duration) / 1000);
  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = totalSeconds % 60;
  const formatNumber = (num: number): string => num.toString().padStart(2, '0');
  return `${formatNumber(hours)}:${formatNumber(minutes)}:${formatNumber(seconds)}`;
}

export function getLoopIcon(state: LoopPlayState) {
  switch (state) {
    case LoopPlayState.SEQUENCE:
      return $r('app.media.ic_sequence')
    case LoopPlayState.SINGLE_REPEAT:
      return $r('app.media.ic_single_cycle')
    case LoopPlayState.LIST_LOOP:
      return $r('app.media.ic_cycle')
  }
}

export function getMediaIcon(type: FileType) {
  switch (type) {
    case FileType.AUDIO:
      return $r('app.media.ic_audio');
    case FileType.VIDEO:
    default:
      return $r('app.media.ic_video');
  }
}

export function toMediaSpeed(speed: PlaySpeed): media.PlaybackSpeed {
  switch (speed) {
    case PlaySpeed.SPEED_0_25_X:
      return media.PlaybackSpeed.SPEED_FORWARD_0_25_X
    case PlaySpeed.SPEED_0_50_X:
      return media.PlaybackSpeed.SPEED_FORWARD_0_50_X
    case PlaySpeed.SPEED_1_00_X:
      return media.PlaybackSpeed.SPEED_FORWARD_1_00_X
    case PlaySpeed.SPEED_1_50_X:
      return media.PlaybackSpeed.SPEED_FORWARD_1_50_X
    case PlaySpeed.SPEED_2_00_X:
      return media.PlaybackSpeed.SPEED_FORWARD_2_00_X
    default:
      return media.PlaybackSpeed.SPEED_FORWARD_1_00_X
  }
}

export function toPlayerSpeed(speed: number): PlaySpeed {
  switch (speed) {
    case media.PlaybackSpeed.SPEED_FORWARD_0_25_X:
      return PlaySpeed.SPEED_0_25_X
    case media.PlaybackSpeed.SPEED_FORWARD_0_50_X:
      return PlaySpeed.SPEED_0_50_X
    case media.PlaybackSpeed.SPEED_FORWARD_1_00_X:
      return PlaySpeed.SPEED_1_00_X
    case media.PlaybackSpeed.SPEED_FORWARD_1_50_X:
      return PlaySpeed.SPEED_1_50_X
    case media.PlaybackSpeed.SPEED_FORWARD_2_00_X:
      return PlaySpeed.SPEED_2_00_X
    default:
      return PlaySpeed.SPEED_1_00_X
  }
}

export function playSpeedToRate(speed: string): number {
  switch (speed) {
    case PlaySpeed.SPEED_0_25_X:
      return 0.25
    case PlaySpeed.SPEED_0_50_X:
      return 0.5
    case PlaySpeed.SPEED_1_00_X:
      return 1
    case PlaySpeed.SPEED_1_50_X:
      return 1.5
    case PlaySpeed.SPEED_2_00_X:
      return 2.0
    default:
      return 1
  }
}


export function toPlaybackState(state: AVPlayerState): number {
  switch (state) {
    case AVPlayerState.IDLE:
      return avSession.PlaybackState.PLAYBACK_STATE_IDLE
    case AVPlayerState.INITIALIZED:
      return avSession.PlaybackState.PLAYBACK_STATE_INITIAL
    case AVPlayerState.PREPARED:
      return avSession.PlaybackState.PLAYBACK_STATE_PREPARE
    case AVPlayerState.PLAYING:
      return avSession.PlaybackState.PLAYBACK_STATE_PLAY
    case AVPlayerState.PAUSED:
      return avSession.PlaybackState.PLAYBACK_STATE_PAUSE
    case AVPlayerState.COMPLETED:
      return avSession.PlaybackState.PLAYBACK_STATE_COMPLETED
    case AVPlayerState.STOPPED:
      return avSession.PlaybackState.PLAYBACK_STATE_STOP
    case AVPlayerState.RELEASED:
      return avSession.PlaybackState.PLAYBACK_STATE_IDLE
    case AVPlayerState.ERROR:
      return avSession.PlaybackState.PLAYBACK_STATE_ERROR
    default:
      return avSession.PlaybackState.PLAYBACK_STATE_IDLE
  }
}

export function fromPlaybackState(state: number): AVPlayerState {
  switch (state) {
    case avSession.PlaybackState.PLAYBACK_STATE_IDLE:
      return AVPlayerState.IDLE
    case avSession.PlaybackState.PLAYBACK_STATE_INITIAL:
      return AVPlayerState.INITIALIZED
    case avSession.PlaybackState.PLAYBACK_STATE_PREPARE:
      return AVPlayerState.PREPARED
    case avSession.PlaybackState.PLAYBACK_STATE_PLAY:
      return AVPlayerState.PLAYING
    case avSession.PlaybackState.PLAYBACK_STATE_PAUSE:
      return AVPlayerState.PAUSED
    case avSession.PlaybackState.PLAYBACK_STATE_COMPLETED:
      return AVPlayerState.COMPLETED
    case avSession.PlaybackState.PLAYBACK_STATE_STOP:
      return AVPlayerState.STOPPED
    case avSession.PlaybackState.PLAYBACK_STATE_ERROR:
      return AVPlayerState.ERROR
    default:
      return AVPlayerState.IDLE
  }
}

export function isMediaFileUri(uri: string): boolean {
  if (!uri) {
    return false;
  }

  // 去掉 query / hash
  const cleanUri = uri.split('?')[0].split('#')[0];

  const lastDotIndex = cleanUri.lastIndexOf('.');
  if (lastDotIndex === -1) {
    return false;
  }

  const ext = cleanUri.substring(lastDotIndex + 1).toLowerCase();

  return VIDEO_EXTENSIONS.includes(ext) || AUDIO_EXTENSIONS.includes(ext);
}