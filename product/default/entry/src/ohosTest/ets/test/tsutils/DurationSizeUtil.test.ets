/*
 * Copyright (c) 2026. All rights reserved.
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
import { DurationUtil } from './DurationUtil';
import { SizeUtil } from './SizeUtil';

export default function DurationSizeUtilTest() {
  describe('DurationUtilTest', () => {
    it('DURATION_UTIL_01_parse', 0, () => {
      expect(DurationUtil.parseDuration('1h2m3s')).assertEqual(3723000);
      expect(DurationUtil.parseDuration('1:02:03')).assertEqual(3723000);
      expect(DurationUtil.parseDuration('1.5s')).assertEqual(1500);
      expect(DurationUtil.parseDuration('500ms')).assertEqual(500);
      expect(DurationUtil.parseDuration('45')).assertEqual(45000);
      expect(DurationUtil.parseDuration('1 小时 30 分钟')).assertEqual(5400000);
      expect(DurationUtil.parseDuration('2d')).assertEqual(172800000);
      expect(DurationUtil.parseDuration('1h 30m 15.5s')).assertEqual(5415500);
      expect(DurationUtil.parseDuration('96:00')).assertEqual(5760000);
    });

    it('DURATION_UTIL_02_parse_invalid', 0, () => {
      expect(DurationUtil.parseDuration('')).assertEqual(-1);
      expect(DurationUtil.parseDuration('-5s')).assertEqual(-1);
      expect(DurationUtil.parseDuration('1x')).assertEqual(-1);
      expect(DurationUtil.parseDuration('1h 20')).assertEqual(-1);
      expect(DurationUtil.parseDuration('1.2.3s')).assertEqual(-1);
      expect(DurationUtil.parseDuration('abc')).assertEqual(-1);
      expect(DurationUtil.parseClock('03:04')).assertEqual(184000);
      expect(DurationUtil.parseClock('1:02:03')).assertEqual(3723000);
      expect(DurationUtil.parseClock('1:2:3')).assertEqual(3723000);
      expect(DurationUtil.parseClock('1:60')).assertEqual(-1);
      expect(DurationUtil.parseClock('1:60:00')).assertEqual(-1);
      expect(DurationUtil.parseClock('abc')).assertEqual(-1);
    });

    it('DURATION_UTIL_03_format_clock', 0, () => {
      expect(DurationUtil.formatClock(0)).assertEqual('00:00');
      expect(DurationUtil.formatClock(59999)).assertEqual('00:59');
      expect(DurationUtil.formatClock(60000)).assertEqual('01:00');
      expect(DurationUtil.formatClock(3600000)).assertEqual('1:00:00');
      expect(DurationUtil.formatClock(3723000)).assertEqual('1:02:03');
      expect(DurationUtil.formatClock(-5)).assertEqual('00:00');
      expect(DurationUtil.formatClock(3661000)).assertEqual('1:01:01');
      expect(DurationUtil.formatClockPadded(3723000)).assertEqual('01:02:03');
      expect(DurationUtil.formatClockPadded(0)).assertEqual('00:00:00');
      expect(DurationUtil.formatClockWithMillis(3723456)).assertEqual('1:02:03.456');
      expect(DurationUtil.formatClockWithMillis(123456)).assertEqual('02:03.456');
      expect(DurationUtil.formatClockWithMillis(0)).assertEqual('00:00.000');
    });

    it('DURATION_UTIL_04_format_text', 0, () => {
      expect(DurationUtil.formatSpoken(3723000)).assertEqual('1小时2分3秒');
      expect(DurationUtil.formatSpoken(60000)).assertEqual('1分');
      expect(DurationUtil.formatSpoken(0)).assertEqual('0秒');
      expect(DurationUtil.formatSpoken(90061000)).assertEqual('1天1小时1分1秒');
      expect(DurationUtil.formatSpoken(-1)).assertEqual('0秒');
      expect(DurationUtil.formatSpoken(59999)).assertEqual('59秒');
      expect(DurationUtil.formatCompact(3723000)).assertEqual('1h2m3s');
      expect(DurationUtil.formatCompact(90000)).assertEqual('1m30s');
      expect(DurationUtil.formatCompact(0)).assertEqual('0s');
      expect(DurationUtil.formatCompact(90061000)).assertEqual('1d1h1m1s');
      expect(DurationUtil.formatCompact(500)).assertEqual('0s');
    });

    it('DURATION_UTIL_05_helpers', 0, () => {
      expect(DurationUtil.padZero(5, 3)).assertEqual('005');
      expect(DurationUtil.padZero(123, 2)).assertEqual('123');
      expect(DurationUtil.padZero(-5, 3)).assertEqual('-005');
      expect(DurationUtil.padZero(5, 0)).assertEqual('5');
      expect(DurationUtil.padZero(5, 25).length).assertEqual(20);
      expect(DurationUtil.roundToSecond(1499)).assertEqual(1000);
      expect(DurationUtil.roundToSecond(1500)).assertEqual(2000);
      expect(DurationUtil.roundToSecond(-3)).assertEqual(0);
      expect(DurationUtil.sumDurations([1000, 2000, -5, 3000])).assertEqual(6000);
      expect(DurationUtil.clampDuration(5000, 0, 3000)).assertEqual(3000);
      expect(DurationUtil.clampDuration(5000, 4000, 3000)).assertEqual(4000);
      expect(DurationUtil.clampDuration(NaN, 100, 3000)).assertEqual(100);
      expect(DurationUtil.isValidDuration(0)).assertTrue();
      expect(DurationUtil.isValidDuration(-1)).assertFalse();
      expect(DurationUtil.millisecondsToSeconds(1999)).assertEqual(1);
      expect(DurationUtil.millisecondsToSeconds(500)).assertEqual(0);
      expect(DurationUtil.millisecondsToSeconds(-1)).assertEqual(0);
    });
  });

  describe('SizeUtilTest', () => {
    it('SIZE_UTIL_01_format_binary', 0, () => {
      expect(SizeUtil.formatSize(0)).assertEqual('0 B');
      expect(SizeUtil.formatSize(1)).assertEqual('1 B');
      expect(SizeUtil.formatSize(1023)).assertEqual('1023 B');
      expect(SizeUtil.formatSize(1024)).assertEqual('1 KB');
      expect(SizeUtil.formatSize(1536)).assertEqual('1.5 KB');
      expect(SizeUtil.formatSize(1048576)).assertEqual('1 MB');
      expect(SizeUtil.formatSize(1048575)).assertEqual('1 MB');
      expect(SizeUtil.formatSize(1073741824)).assertEqual('1 GB');
      expect(SizeUtil.formatSize(1099511627776)).assertEqual('1 TB');
      expect(SizeUtil.formatSize(1125899906842624)).assertEqual('1 PB');
      expect(SizeUtil.formatSize(1152921504606846976)).assertEqual('1024 PB');
      expect(SizeUtil.formatSize(-1536)).assertEqual('-1.5 KB');
      expect(SizeUtil.formatSize(NaN)).assertEqual('0 B');
    });

    it('SIZE_UTIL_02_format_decimals_and_units', 0, () => {
      expect(SizeUtil.formatSize(1024, 0)).assertEqual('1 KB');
      expect(SizeUtil.formatSize(1536, 0)).assertEqual('2 KB');
      expect(SizeUtil.formatSize(1536, -1)).assertEqual('2 KB');
      expect(SizeUtil.formatSize(1234, 1)).assertEqual('1.2 KB');
      expect(SizeUtil.formatSize(1536, 3)).assertEqual('1.5 KB');
      expect(SizeUtil.formatSiSize(1000)).assertEqual('1 KB');
      expect(SizeUtil.formatSiSize(1500)).assertEqual('1.5 KB');
      expect(SizeUtil.formatSiSize(999)).assertEqual('999 B');
      expect(SizeUtil.formatSiSize(1000000)).assertEqual('1 MB');
      expect(SizeUtil.formatIecSize(1024)).assertEqual('1 KiB');
      expect(SizeUtil.formatIecSize(1536)).assertEqual('1.5 KiB');
      expect(SizeUtil.formatIecSize(1048576)).assertEqual('1 MiB');
    });

    it('SIZE_UTIL_03_format_bitrate', 0, () => {
      expect(SizeUtil.formatBitrate(16000)).assertEqual('128 kbps');
      expect(SizeUtil.formatBitrate(0)).assertEqual('0 bps');
      expect(SizeUtil.formatBitrate(125)).assertEqual('1 kbps');
      expect(SizeUtil.formatBitrate(150000)).assertEqual('1.2 Mbps');
      expect(SizeUtil.formatBitrate(1000)).assertEqual('8 kbps');
      expect(SizeUtil.formatBitrate(-125)).assertEqual('-1 kbps');
    });

    it('SIZE_UTIL_04_parse', 0, () => {
      expect(SizeUtil.parseSize('1 KB')).assertEqual(1024);
      expect(SizeUtil.parseSize('1.5MB')).assertEqual(1572864);
      expect(SizeUtil.parseSize('1.5 GiB')).assertEqual(1610612736);
      expect(SizeUtil.parseSize('512')).assertEqual(512);
      expect(SizeUtil.parseSize('1,024.5 KB')).assertEqual(1049088);
      expect(SizeUtil.parseSize('2 bytes')).assertEqual(2);
      expect(SizeUtil.parseSize('1k')).assertEqual(1024);
      expect(SizeUtil.parseSize('+3 KB')).assertEqual(3072);
      expect(SizeUtil.parseSize('1 B ')).assertEqual(1);
      expect(SizeUtil.parseSize('')).assertEqual(-1);
      expect(SizeUtil.parseSize('-1 KB')).assertEqual(-1);
      expect(SizeUtil.parseSize('1x')).assertEqual(-1);
      expect(SizeUtil.parseSize('1,23 KB')).assertEqual(-1);
      expect(SizeUtil.parseSize('1.2.3 KB')).assertEqual(-1);
      expect(SizeUtil.parseSize('1 KB extra')).assertEqual(-1);
      expect(SizeUtil.parseSize('1.5,5 KB')).assertEqual(-1);
      expect(SizeUtil.parseSiSize('1 KB')).assertEqual(1000);
      expect(SizeUtil.parseSiSize('1.5 MB')).assertEqual(1500000);
      expect(SizeUtil.parseSiSize('1 KiB')).assertEqual(-1);
      expect(SizeUtil.parseSiSize('1 MiB')).assertEqual(-1);
    });

    it('SIZE_UTIL_05_helpers', 0, () => {
      expect(SizeUtil.isValidSize(0)).assertTrue();
      expect(SizeUtil.isValidSize(-1)).assertFalse();
      expect(SizeUtil.isValidSize(NaN)).assertFalse();
      expect(SizeUtil.sumSizes([1024, 2048, -5, NaN])).assertEqual(3072);
    });
  });
}
