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

import { beforeEach, describe, expect, it } from '@ohos/hypium';
import { FileType, LoopPlayState, PlaySpeed, PopupHoverId } from '@ohos/pc_common';
import { PlayerVM } from '../../../../main/ets/vm/PlayerVM';

export default function PlayerVMTest() {
  describe('PlayerVMTest', () => {
    let vm: PlayerVM;

    beforeEach(() => {
      vm = PlayerVM.getInstance();
      vm.playingMediaType = FileType.VIDEO;
      vm.isFullscreen = false;
      vm.isPlaying = false;
      vm.isMasked = true;
      vm.playMediaName = '';
      vm.bottomPlayerHoverId = PopupHoverId.NONE;
      vm.volumeIsMute = false;
      vm.volumeValue = 50;
      vm.showBottomLayout();
    });

    it('LOOP_01_cycle_state', 0, () => {
      expect(vm.getLoopPlayState(LoopPlayState.SEQUENCE)).assertEqual(LoopPlayState.LIST_LOOP);
      expect(vm.getLoopPlayState(LoopPlayState.LIST_LOOP)).assertEqual(LoopPlayState.SINGLE_REPEAT);
      expect(vm.getLoopPlayState(LoopPlayState.SINGLE_REPEAT)).assertEqual(LoopPlayState.SEQUENCE);
    });

    it('LOOP_02_set_state_syncs_controller', 0, () => {
      vm.setLoopPlayState(LoopPlayState.LIST_LOOP);
      expect(vm.loopPlayState).assertEqual(LoopPlayState.LIST_LOOP);
      expect(vm.mediaPlayerController.getLoopPlayMode()).assertEqual(LoopPlayState.LIST_LOOP);
      vm.setLoopPlayState(LoopPlayState.SEQUENCE);
      expect(vm.mediaPlayerController.getLoopPlayMode()).assertEqual(LoopPlayState.SEQUENCE);
    });

    it('SPEED_01_set_playback_rate', 0, () => {
      vm.setPlaybackRate(PlaySpeed.SPEED_2_00_X);
      expect(vm.playSpeed).assertEqual(PlaySpeed.SPEED_2_00_X);
      vm.setPlaybackRate(PlaySpeed.SPEED_1_00_X);
      expect(vm.playSpeed).assertEqual(PlaySpeed.SPEED_1_00_X);
    });

    it('STATE_01_set_default_data', 0, () => {
      vm.isPlaying = true;
      vm.isMasked = false;
      vm.playMediaName = 'movie.mp4';
      vm.totalTime = 1000;
      vm.playTime = 500;
      vm.totalTimeFormat = '00:00:01';
      vm.playTimeFormat = '00:00:00';
      vm.setDefaultData();
      expect(vm.isPlaying).assertFalse();
      expect(vm.isMasked).assertTrue();
      expect(vm.playMediaName).assertEqual('');
      expect(vm.totalTime).assertEqual(0);
      expect(vm.playTime).assertEqual(0);
      expect(vm.totalTimeFormat).assertEqual('00:00:00');
      expect(vm.playTimeFormat).assertEqual('00:00:00');
    });

    it('LAYOUT_01_hide_bottom_layout_video', 0, () => {
      vm.playingMediaType = FileType.VIDEO;
      vm.hideBottomLayout();
      expect(vm.isBottomLayoutVisible).assertFalse();
    });

    it('LAYOUT_02_hide_bottom_layout_audio_keeps_visible', 0, () => {
      vm.playingMediaType = FileType.AUDIO;
      vm.hideBottomLayout();
      expect(vm.isBottomLayoutVisible).assertTrue();
    });

    it('LAYOUT_03_auto_hide_keeps_visible_when_not_fullscreen', 0, () => {
      vm.playingMediaType = FileType.VIDEO;
      vm.isFullscreen = false;
      vm.isPlaying = true;
      vm.autoHideBottomLayout();
      expect(vm.isBottomLayoutVisible).assertTrue();
    });

    it('LAYOUT_04_auto_hide_keeps_visible_for_audio', 0, () => {
      vm.playingMediaType = FileType.AUDIO;
      vm.isFullscreen = true;
      vm.isPlaying = true;
      vm.autoHideBottomLayout();
      expect(vm.isBottomLayoutVisible).assertTrue();
    });

    it('VOLUME_01_mute_toggle', 0, () => {
      vm.volumeMuteClick();
      expect(vm.volumeIsMute).assertTrue();
      vm.volumeMuteClick();
      expect(vm.volumeIsMute).assertFalse();
    });

    it('VOLUME_02_slider_change_unmutes', 0, () => {
      vm.volumeIsMute = true;
      vm.volumeSliderChange(80);
      expect(vm.volumeValue).assertEqual(80);
      expect(vm.volumeIsMute).assertFalse();
    });

    it('POPUP_01_unknown_hover_id', 0, () => {
      vm.bottomPlayerHoverId = PopupHoverId.NONE;
      expect(vm.getBottomPlayerPopupText()).assertEqual('');
    });

    it('POPUP_02_known_hover_id', 0, () => {
      vm.bottomPlayerHoverId = PopupHoverId.PREVIOUS;
      expect(vm.getBottomPlayerPopupText()).not().assertEqual('');
      vm.bottomPlayerHoverId = PopupHoverId.LOOP_MODE;
      expect(vm.getBottomPlayerPopupText()).not().assertEqual('');
    });

    it('PLAY_01_toggle_ignored_without_media', 0, () => {
      vm.playMediaName = '';
      vm.isPlaying = false;
      vm.playOrPauseClick();
      expect(vm.isPlaying).assertFalse();
    });
  });
}
