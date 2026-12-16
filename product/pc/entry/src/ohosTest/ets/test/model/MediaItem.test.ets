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
import { FileSourceType, FileType, MediaItem } from '@ohos/pc_common';

export default function MediaItemTest() {
  describe('MediaItemTest', () => {
    it('MEDIA_ITEM_01_default_state', 0, () => {
      const item: MediaItem = new MediaItem({
        name: 'movie.mp4',
        uri: 'file://media/1.mp4',
        size: 1048576,
        type: FileType.VIDEO,
        sourceType: FileSourceType.MEDIA_LIBRARY
      });
      expect(item.name).assertEqual('movie.mp4');
      expect(item.uri).assertEqual('file://media/1.mp4');
      expect(item.size).assertEqual(1048576);
      expect(item.type).assertEqual(FileType.VIDEO);
      expect(item.sourceType).assertEqual(FileSourceType.MEDIA_LIBRARY);
      expect(item.sizeFormat).assertEqual('1 MB');
      expect(item.uriFormat).assertEqual('');
      expect(item.sort).assertEqual(-1);
      expect(item.isSelected).assertFalse();
      expect(item.inPlaylist).assertFalse();
    });

    it('MEDIA_ITEM_02_sort_and_flags', 0, () => {
      const item: MediaItem = new MediaItem({
        name: 'song.mp3',
        uri: 'file://media/2.mp3',
        size: 1024,
        type: FileType.AUDIO,
        sourceType: FileSourceType.PUBLIC_DIRECTORY
      }, 3);
      expect(item.sort).assertEqual(3);
      expect(item.sizeFormat).assertEqual('1 KB');
      item.isSelected = true;
      item.inPlaylist = true;
      expect(item.isSelected).assertTrue();
      expect(item.inPlaylist).assertTrue();
    });
  });
}
