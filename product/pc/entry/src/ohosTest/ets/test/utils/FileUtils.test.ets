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
import { FileType, FileUtils } from '@ohos/pc_common';

export default function FileUtilsTest() {
  describe('FileUtilsTest', () => {
    it('FILE_TYPE_01_video_extension', 0, () => {
      expect(FileUtils.getFileType('movie.mp4')).assertEqual(FileType.VIDEO);
      expect(FileUtils.getFileType('movie.MKV')).assertEqual(FileType.VIDEO);
      expect(FileUtils.getFileType('clip.3gp')).assertEqual(FileType.VIDEO);
    });

    it('FILE_TYPE_02_audio_extension', 0, () => {
      expect(FileUtils.getFileType('song.mp3')).assertEqual(FileType.AUDIO);
      expect(FileUtils.getFileType('song.FLAC')).assertEqual(FileType.AUDIO);
      expect(FileUtils.getFileType('voice.amr')).assertEqual(FileType.AUDIO);
    });

    it('FILE_TYPE_03_invalid_name', 0, () => {
      expect(FileUtils.getFileType('')).assertEqual(FileType.INVALID);
      expect(FileUtils.getFileType('noExtension')).assertEqual(FileType.INVALID);
      expect(FileUtils.getFileType('trailing.')).assertEqual(FileType.INVALID);
      expect(FileUtils.getFileType('.mp3')).assertEqual(FileType.INVALID);
      expect(FileUtils.getFileType('note.txt')).assertEqual(FileType.INVALID);
    });

    it('FILE_SIZE_01_basic_units', 0, () => {
      expect(FileUtils.formatBytes(512)).assertEqual('512 B');
      expect(FileUtils.formatBytes(1024)).assertEqual('1 KB');
      expect(FileUtils.formatBytes(1536)).assertEqual('1.5 KB');
      expect(FileUtils.formatBytes(1048576)).assertEqual('1 MB');
      expect(FileUtils.formatBytes(1073741824)).assertEqual('1 GB');
    });

    it('FILE_SIZE_02_invalid_input', 0, () => {
      expect(FileUtils.formatBytes(0)).assertEqual('0 KB');
      expect(FileUtils.formatBytes(-1)).assertEqual('0 KB');
      expect(FileUtils.formatBytes(Number.NaN)).assertEqual('0 KB');
    });

    it('FILE_SIZE_03_switch_to_gb_above_1000mb', 0, () => {
      expect(FileUtils.formatBytes(1000 * 1024 * 1024)).assertEqual('1 GB');
    });

    it('FILE_SIZE_04_custom_decimals', 0, () => {
      expect(FileUtils.formatBytes(1536, 2)).assertEqual('1.5 KB');
      expect(FileUtils.formatBytes(1234, 0)).assertEqual('1 KB');
    });
  });
}
