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

import { afterEach, beforeEach, describe, expect, it } from '@ohos/hypium';
import { FileSourceType, FileType, LoopPlayState, MediaItem, SelectState } from '@ohos/pc_common';
import { IndexVM } from '../../../../main/ets/vm/IndexVM';
import { VideoListVM } from '../../../../main/ets/vm/VideoListVM';

function buildItem(name: string, uri: string, sort: number): MediaItem {
  return new MediaItem({
    name: name,
    uri: uri,
    size: 1024,
    type: FileType.VIDEO,
    sourceType: FileSourceType.MEDIA_LIBRARY
  }, sort);
}

export default function VideoListVMTest() {
  describe('VideoListVMTest', () => {
    let vm: VideoListVM;
    let indexVM: IndexVM;

    beforeEach(() => {
      vm = VideoListVM.getInstance();
      indexVM = IndexVM.getInstance();
      vm.mediaPlayerController.setLoopPlayMode(LoopPlayState.SEQUENCE);
      vm.playerResList = [];
      vm.mediaResList = [];
      vm.currentPlayUri = '';
      vm.currentPlayIndex = -1;
      vm.setSelectUpdateCallback(() => {
      });
      vm.isPlayList = true;
      vm.clearSelect();
      vm.isPlayList = false;
      vm.clearSelect();
      vm.isPlayList = true;
    });

    afterEach(() => {
      vm.setSelectUpdateCallback(() => {
      });
    });

    it('SELECT_01_all_selected', 0, () => {
      const items: MediaItem[] = [buildItem('a', 'uri_a', 1), buildItem('b', 'uri_b', 2)];
      vm.playerResList = items;
      items.forEach((item: MediaItem) => {
        item.isSelected = true;
        vm.checkFile(item);
      });
      expect(vm.getSelectAllState()).assertEqual(SelectState.SELECT_ALL);
      expect(vm.getSelectText()).assertEqual('（2/2）');
    });

    it('SELECT_02_partial_selected', 0, () => {
      const items: MediaItem[] = [
        buildItem('a', 'uri_a', 1),
        buildItem('b', 'uri_b', 2),
        buildItem('c', 'uri_c', 3)
      ];
      vm.playerResList = items;
      items[0].isSelected = true;
      vm.checkFile(items[0]);
      expect(vm.getSelectAllState()).assertEqual(SelectState.SELECT_SOME);
      expect(vm.getSelectText()).assertEqual('（1/3）');
    });

    it('SELECT_03_none_selected', 0, () => {
      vm.playerResList = [buildItem('a', 'uri_a', 1), buildItem('b', 'uri_b', 2)];
      expect(vm.getSelectAllState()).assertEqual(SelectState.NOT_SELECTED);
      expect(vm.getSelectText()).assertEqual('（0/2）');
    });

    it('SELECT_04_all_select_and_clear', 0, () => {
      vm.playerResList = [buildItem('a', 'uri_a', 1), buildItem('b', 'uri_b', 2)];
      vm.allSelect();
      expect(vm.getSelectAllState()).assertEqual(SelectState.SELECT_ALL);
      expect(vm.getSelectText()).assertEqual('（2/2）');
      vm.clearSelect();
      expect(vm.getSelectAllState()).assertEqual(SelectState.NOT_SELECTED);
      expect(vm.getSelectText()).assertEqual('（0/2）');
    });

    it('SELECT_05_state_select_toggle', 0, () => {
      vm.playerResList = [buildItem('a', 'uri_a', 1), buildItem('b', 'uri_b', 2)];
      vm.stateSelect(SelectState.NOT_SELECTED);
      expect(vm.isMediaResListAllSelect).assertEqual(SelectState.SELECT_ALL);
      expect(vm.getSelectAllState()).assertEqual(SelectState.SELECT_ALL);
      vm.stateSelect(SelectState.SELECT_ALL);
      expect(vm.isMediaResListAllSelect).assertEqual(SelectState.NOT_SELECTED);
      expect(vm.getSelectAllState()).assertEqual(SelectState.NOT_SELECTED);
    });

    it('SELECT_06_check_file_unselect', 0, () => {
      const items: MediaItem[] = [buildItem('a', 'uri_a', 1), buildItem('b', 'uri_b', 2)];
      vm.playerResList = items;
      vm.allSelect();
      items[0].isSelected = false;
      vm.checkFile(items[0]);
      expect(vm.getSelectAllState()).assertEqual(SelectState.SELECT_SOME);
      expect(vm.getSelectText()).assertEqual('（1/2）');
    });

    it('SELECT_07_media_list_state', 0, () => {
      const items: MediaItem[] = [buildItem('a', 'uri_a', 1), buildItem('b', 'uri_b', 2)];
      vm.isPlayList = false;
      vm.mediaResList = items;
      items.forEach((item: MediaItem) => {
        item.isSelected = true;
        vm.checkFile(item);
      });
      expect(vm.getSelectAllState()).assertEqual(SelectState.SELECT_ALL);
      expect(vm.getSelectText()).assertEqual('（2/2）');
    });

    it('SELECT_08_update_callback_notified', 0, () => {
      let count: number = 0;
      vm.setSelectUpdateCallback(() => {
        count++;
      });
      vm.playerResList = [buildItem('a', 'uri_a', 1)];
      vm.allSelect();
      expect(count).assertEqual(1);
      vm.clearSelect();
      expect(count).assertEqual(2);
    });

    it('PLAYING_01_is_select_current', 0, () => {
      vm.currentPlayUri = 'uri_a';
      vm.isPlayList = true;
      expect(vm.isSelect('uri_a')).assertTrue();
      expect(vm.isSelect('uri_b')).assertFalse();
      vm.isPlayList = false;
      expect(vm.isSelect('uri_a')).assertFalse();
    });

    it('TOOL_01_show_tool', 0, () => {
      vm.isPlayList = true;
      vm.playerResList = [];
      expect(vm.isShowTool()).assertFalse();
      vm.playerResList = [buildItem('a', 'uri_a', 1)];
      expect(vm.isShowTool()).assertTrue();
      vm.isPlayList = false;
      vm.mediaResList = [];
      expect(vm.isShowTool()).assertFalse();
    });

    it('TOOL_STAT_01_empty_list', 0, () => {
      vm.playerResList = [];
      vm.updateBottomPlayerToolStat();
      expect(indexVM.isPreviousEnabled).assertFalse();
      expect(indexVM.isNextEnabled).assertFalse();
      expect(indexVM.isPlayEnabled).assertFalse();
    });

    it('TOOL_STAT_02_single_item', 0, () => {
      vm.playerResList = [buildItem('a', 'uri_a', 1)];
      vm.currentPlayIndex = 0;
      vm.updateBottomPlayerToolStat();
      expect(indexVM.isPreviousEnabled).assertFalse();
      expect(indexVM.isNextEnabled).assertFalse();
    });

    it('TOOL_STAT_03_index_out_of_range', 0, () => {
      vm.playerResList = [buildItem('a', 'uri_a', 1), buildItem('b', 'uri_b', 2)];
      vm.currentPlayIndex = 5;
      vm.updateBottomPlayerToolStat();
      expect(indexVM.isPreviousEnabled).assertFalse();
      expect(indexVM.isNextEnabled).assertFalse();
    });

    it('TOOL_STAT_04_sequence_bounds', 0, () => {
      vm.playerResList = [
        buildItem('a', 'uri_a', 1),
        buildItem('b', 'uri_b', 2),
        buildItem('c', 'uri_c', 3)
      ];
      vm.currentPlayIndex = 0;
      vm.updateBottomPlayerToolStat();
      expect(indexVM.isPreviousEnabled).assertFalse();
      expect(indexVM.isNextEnabled).assertTrue();
      vm.currentPlayIndex = 2;
      vm.updateBottomPlayerToolStat();
      expect(indexVM.isPreviousEnabled).assertTrue();
      expect(indexVM.isNextEnabled).assertFalse();
    });

    it('TOOL_STAT_05_list_loop', 0, () => {
      vm.mediaPlayerController.setLoopPlayMode(LoopPlayState.LIST_LOOP);
      vm.playerResList = [
        buildItem('a', 'uri_a', 1),
        buildItem('b', 'uri_b', 2),
        buildItem('c', 'uri_c', 3)
      ];
      vm.currentPlayIndex = 0;
      vm.updateBottomPlayerToolStat();
      expect(indexVM.isPreviousEnabled).assertTrue();
      expect(indexVM.isNextEnabled).assertTrue();
    });

    it('NEXT_01_empty_list', 0, () => {
      expect(vm.findNextPlayableIndex(0, [])).assertEqual(-1);
    });

    it('NEXT_02_sequence_skips_deleted', 0, () => {
      const a: MediaItem = buildItem('a', 'uri_a', 1);
      const b: MediaItem = buildItem('b', 'uri_b', 2);
      const c: MediaItem = buildItem('c', 'uri_c', 3);
      vm.playerResList = [a, b, c];
      expect(vm.findNextPlayableIndex(0, [b])).assertEqual(2);
      expect(vm.findNextPlayableIndex(0, [b, c])).assertEqual(-1);
    });

    it('NEXT_03_list_loop_wraps', 0, () => {
      vm.mediaPlayerController.setLoopPlayMode(LoopPlayState.LIST_LOOP);
      const a: MediaItem = buildItem('a', 'uri_a', 1);
      const b: MediaItem = buildItem('b', 'uri_b', 2);
      const c: MediaItem = buildItem('c', 'uri_c', 3);
      vm.playerResList = [a, b, c];
      expect(vm.findNextPlayableIndex(0, [b, c])).assertEqual(0);
      expect(vm.findNextPlayableIndex(0, [a, b, c])).assertEqual(-1);
    });

    it('MOVE_01_reorder_and_sort', 0, () => {
      vm.playerResList = [
        buildItem('a', 'uri_a', 1),
        buildItem('b', 'uri_b', 2),
        buildItem('c', 'uri_c', 3)
      ];
      vm.onPlayerResListMove(0, 2);
      expect(vm.playerResList[0].uri).assertEqual('uri_b');
      expect(vm.playerResList[1].uri).assertEqual('uri_c');
      expect(vm.playerResList[2].uri).assertEqual('uri_a');
      expect(vm.playerResList[2].sort).assertEqual(4);
    });

    it('MOVE_02_invalid_params_keep_list', 0, () => {
      vm.playerResList = [
        buildItem('a', 'uri_a', 1),
        buildItem('b', 'uri_b', 2),
        buildItem('c', 'uri_c', 3)
      ];
      vm.onPlayerResListMove(-1, 1);
      expect(vm.playerResList[0].uri).assertEqual('uri_a');
      vm.onPlayerResListMove(0, 0);
      expect(vm.playerResList[0].uri).assertEqual('uri_a');
      vm.onPlayerResListMove(0, 4);
      expect(vm.playerResList[0].uri).assertEqual('uri_a');
      expect(vm.playerResList.length).assertEqual(3);
    });

    it('PLAYLIST_01_add_selected_media', 0, () => {
      const m1: MediaItem = buildItem('m1', 'uri_m1', -1);
      const m2: MediaItem = buildItem('m2', 'uri_m2', -1);
      const m3: MediaItem = buildItem('m3', 'uri_m3', -1);
      vm.isPlayList = false;
      vm.mediaResList = [m1, m2, m3];
      m1.isSelected = true;
      vm.checkFile(m1);
      m3.isSelected = true;
      vm.checkFile(m3);
      expect(vm.addToPlayList()).assertEqual(2);
      expect(vm.playerResList.length).assertEqual(2);
      expect(vm.playerResList[0].uri).assertEqual('uri_m1');
      expect(vm.playerResList[0].sort).assertEqual(1);
      expect(vm.playerResList[1].uri).assertEqual('uri_m3');
      expect(vm.playerResList[1].sort).assertEqual(3);
      expect(m1.inPlaylist).assertTrue();
      expect(m3.inPlaylist).assertTrue();
      expect(vm.getSelectText()).assertEqual('（0/3）');
    });

    it('PLAYLIST_02_skip_existing_uri', 0, () => {
      vm.playerResList = [buildItem('m1', 'uri_m1', 1)];
      const m1: MediaItem = buildItem('m1', 'uri_m1', -1);
      const m2: MediaItem = buildItem('m2', 'uri_m2', -1);
      vm.isPlayList = false;
      vm.mediaResList = [m1, m2];
      m1.isSelected = true;
      vm.checkFile(m1);
      m2.isSelected = true;
      vm.checkFile(m2);
      expect(vm.addToPlayList()).assertEqual(1);
      expect(vm.playerResList.length).assertEqual(2);
      expect(vm.playerResList[1].uri).assertEqual('uri_m2');
      expect(vm.playerResList[1].sort).assertEqual(3);
    });

    it('PLAYLIST_03_none_selected', 0, () => {
      vm.isPlayList = false;
      vm.mediaResList = [buildItem('m1', 'uri_m1', -1)];
      expect(vm.addToPlayList()).assertEqual(0);
      expect(vm.playerResList.length).assertEqual(0);
    });

    it('PLAYLIST_04_mark_in_playlist', 0, async () => {
      vm.playerResList = [buildItem('p1', 'uri_p1', 1)];
      const m1: MediaItem = buildItem('m1', 'uri_p1', -1);
      const m2: MediaItem = buildItem('m2', 'uri_m2', -1);
      vm.mediaResList = [m1, m2];
      await vm.updateMediaResInPlaylist();
      expect(m1.inPlaylist).assertTrue();
      expect(m2.inPlaylist).assertFalse();
    });
  });
}
