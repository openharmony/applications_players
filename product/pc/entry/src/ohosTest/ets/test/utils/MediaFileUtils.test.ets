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

import { describe, expect, it } from '@ohos/hypium';
import {
  AVPlayerState,
  fromPlaybackState,
  getVideoDuration,
  isMediaFileUri,
  PlaySpeed,
  playSpeedToRate,
  toMediaSpeed,
  toPlaybackState,
  toPlayerSpeed
} from '@ohos/pc_common';
import { media } from '@kit.MediaKit';
import { getVideoResolution } from '@ohos/pc_common/src/main/ets/default/utils/MediaFileUtils';

export default function MediaFileUtilsTest() {
  describe('MediaFileUtilsTest', () => {
    it('DURATION_01_format_milliseconds', 0, () => {
      expect(getVideoDuration(0)).assertEqual('00:00:00');
      expect(getVideoDuration(999)).assertEqual('00:00:00');
      expect(getVideoDuration(1000)).assertEqual('00:00:01');
      expect(getVideoDuration(61000)).assertEqual('00:01:01');
      expect(getVideoDuration(3600000)).assertEqual('01:00:00');
      expect(getVideoDuration(3661000)).assertEqual('01:01:01');
      expect(getVideoDuration(86399999)).assertEqual('23:59:59');
    });

    it('RESOLUTION_01_format_metadata', 0, () => {
      const metadata: media.AVMetadata = { videoWidth: '1920', videoHeight: '1080' };
      expect(getVideoResolution(metadata)).assertEqual('1920 X 1080');
    });

    it('RESOLUTION_02_missing_metadata', 0, () => {
      const emptyMetadata: media.AVMetadata = {};
      expect(getVideoResolution(emptyMetadata)).assertEqual('');
      expect(getVideoResolution(undefined)).assertEqual('');
    });

    it('SPEED_01_play_speed_to_rate', 0, () => {
      expect(playSpeedToRate(PlaySpeed.SPEED_0_25_X)).assertEqual(0.25);
      expect(playSpeedToRate(PlaySpeed.SPEED_0_50_X)).assertEqual(0.5);
      expect(playSpeedToRate(PlaySpeed.SPEED_1_00_X)).assertEqual(1);
      expect(playSpeedToRate(PlaySpeed.SPEED_1_50_X)).assertEqual(1.5);
      expect(playSpeedToRate(PlaySpeed.SPEED_2_00_X)).assertEqual(2);
      expect(playSpeedToRate('3x')).assertEqual(1);
    });

    it('SPEED_02_media_speed_round_trip', 0, () => {
      const speeds: PlaySpeed[] = [
        PlaySpeed.SPEED_0_25_X,
        PlaySpeed.SPEED_0_50_X,
        PlaySpeed.SPEED_1_00_X,
        PlaySpeed.SPEED_1_50_X,
        PlaySpeed.SPEED_2_00_X
      ];
      speeds.forEach((speed: PlaySpeed) => {
        expect(toPlayerSpeed(toMediaSpeed(speed))).assertEqual(speed);
      });
    });

    it('PLAY_STATE_01_session_state_round_trip', 0, () => {
      const states: AVPlayerState[] = [
        AVPlayerState.IDLE,
        AVPlayerState.INITIALIZED,
        AVPlayerState.PREPARED,
        AVPlayerState.PLAYING,
        AVPlayerState.PAUSED,
        AVPlayerState.COMPLETED,
        AVPlayerState.STOPPED,
        AVPlayerState.ERROR
      ];
      states.forEach((state: AVPlayerState) => {
        expect(fromPlaybackState(toPlaybackState(state))).assertEqual(state);
      });
    });

    it('PLAY_STATE_02_released_and_unknown', 0, () => {
      expect(fromPlaybackState(toPlaybackState(AVPlayerState.RELEASED))).assertEqual(AVPlayerState.IDLE);
      expect(fromPlaybackState(-1)).assertEqual(AVPlayerState.IDLE);
    });

    it('MEDIA_URI_01_supported_extension', 0, () => {
      expect(isMediaFileUri('file://media/1.mp4')).assertTrue();
      expect(isMediaFileUri('/storage/Users/currentUser/Music/song.mp3')).assertTrue();
      expect(isMediaFileUri('clip.MP4')).assertTrue();
    });

    it('MEDIA_URI_02_query_and_hash_ignored', 0, () => {
      expect(isMediaFileUri('file://media/1.mp4?type=video')).assertTrue();
      expect(isMediaFileUri('file://media/1.mp3#fragment')).assertTrue();
      expect(isMediaFileUri('file://media/1.mp4?name=a.txt')).assertTrue();
    });

    it('MEDIA_URI_03_unsupported_uri', 0, () => {
      expect(isMediaFileUri('')).assertFalse();
      expect(isMediaFileUri('note.txt')).assertFalse();
      expect(isMediaFileUri('file://media/noExtension')).assertFalse();
    });
  });
}
