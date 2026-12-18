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
import { speedDialogOffsetCalc, volumeDialogOffsetCalc } from '../../../../main/ets/utils/DialogUtils';

export default function DialogUtilsTest() {
  describe('DialogUtilsTest', () => {
    it('VOLUME_OFFSET_01_calc', 0, () => {
      const offset: Offset = volumeDialogOffsetCalc(100, 500);
      expect(offset.dx).assertEqual(96);
      expect(offset.dy).assertEqual(220);
    });

    it('SPEED_OFFSET_01_calc', 0, () => {
      const offset: Offset = speedDialogOffsetCalc(100, 500);
      expect(offset.dx).assertEqual(81);
      expect(offset.dy).assertEqual(244);
    });
  });
}
