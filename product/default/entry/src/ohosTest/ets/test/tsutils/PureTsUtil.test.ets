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
import { NaturalSortUtil } from './NaturalSortUtil';
import { PathUtil } from './PathUtil';

export default function PureTsUtilTest() {
  describe('NaturalSortUtilTest', () => {
    it('NATURAL_SORT_01_compare_numbers', 0, () => {
      expect(NaturalSortUtil.compare('file2.txt', 'file10.txt') < 0).assertTrue();
      expect(NaturalSortUtil.compare('9', '10') < 0).assertTrue();
      expect(NaturalSortUtil.compare('file1a', 'file1b') < 0).assertTrue();
    });

    it('NATURAL_SORT_02_compare_leading_zeros', 0, () => {
      expect(NaturalSortUtil.compare('file01', 'file1') > 0).assertTrue();
      expect(NaturalSortUtil.compare('file1', 'file01') < 0).assertTrue();
      expect(NaturalSortUtil.compare('001', '1') > 0).assertTrue();
    });

    it('NATURAL_SORT_03_compare_case', 0, () => {
      expect(NaturalSortUtil.compare('a', 'A')).assertEqual(0);
      expect(NaturalSortUtil.compare('', '')).assertEqual(0);
      expect(NaturalSortUtil.compare('', 'a') < 0).assertTrue();
    });

    it('NATURAL_SORT_04_sort', 0, () => {
      expect(NaturalSortUtil.sort(['file10', 'file2', 'file1']).join(','))
        .assertEqual('file1,file2,file10');
      expect(NaturalSortUtil.sortedIndices(['a10', 'a2', 'a1']).join(','))
        .assertEqual('2,1,0');
      const values: Array<string> = ['b', 'a'];
      NaturalSortUtil.sortInPlace(values);
      expect(values[0]).assertEqual('a');
    });

    it('NATURAL_SORT_05_helpers', 0, () => {
      expect(NaturalSortUtil.compareFileNames('a10.mp3', 'a2.wav') > 0).assertTrue();
      expect(NaturalSortUtil.isBlank('  \t ')).assertTrue();
      expect(NaturalSortUtil.isBlank(' x ')).assertFalse();
      expect(NaturalSortUtil.isAsciiAlpha('abcXYZ')).assertTrue();
      expect(NaturalSortUtil.isAsciiAlpha('abc1')).assertFalse();
      expect(NaturalSortUtil.toLowerAsciiString('AbC1')).assertEqual('abc1');
      expect(NaturalSortUtil.normalizeKey('  Song Name  ')).assertEqual('song name');
    });
  });

  describe('PathUtilTest', () => {
    it('PATH_UTIL_01_normalize', 0, () => {
      expect(PathUtil.normalize('')).assertEqual('');
      expect(PathUtil.normalize('a//b/./c/../d')).assertEqual('a/b/d');
      expect(PathUtil.normalize('/a/../../b')).assertEqual('/b');
      expect(PathUtil.normalize('../a')).assertEqual('../a');
      expect(PathUtil.normalize('a/..')).assertEqual('.');
      expect(PathUtil.normalize('a\\b\\c')).assertEqual('a/b/c');
      expect(PathUtil.normalize('/')).assertEqual('/');
    });

    it('PATH_UTIL_02_join_and_dirname', 0, () => {
      expect(PathUtil.join(['/a', 'b', 'c.mp3'])).assertEqual('/a/b/c.mp3');
      expect(PathUtil.join([])).assertEqual('');
      expect(PathUtil.dirname('/a/b/c')).assertEqual('/a/b');
      expect(PathUtil.dirname('a')).assertEqual('.');
      expect(PathUtil.dirname('/')).assertEqual('/');
    });

    it('PATH_UTIL_03_basename_and_extname', 0, () => {
      expect(PathUtil.basename('/a/b/c.mp3')).assertEqual('c.mp3');
      expect(PathUtil.basename('/')).assertEqual('');
      expect(PathUtil.extname('a.tar.gz')).assertEqual('gz');
      expect(PathUtil.extname('.gitignore')).assertEqual('');
      expect(PathUtil.extname('a.')).assertEqual('');
      expect(PathUtil.stripExtension('/a/b.tar.gz')).assertEqual('/a/b.tar');
      expect(PathUtil.replaceExtension('/a/b.txt', '.md')).assertEqual('/a/b.md');
      expect(PathUtil.replaceExtension('/a/b.txt', '')).assertEqual('/a/b');
      expect(PathUtil.replaceExtension('/a/b', 'md')).assertEqual('/a/b.md');
    });

    it('PATH_UTIL_04_absolute_and_hidden', 0, () => {
      expect(PathUtil.isAbsolute('/a')).assertTrue();
      expect(PathUtil.isAbsolute('a')).assertFalse();
      expect(PathUtil.isHidden('.x')).assertTrue();
      expect(PathUtil.isHidden('.')).assertFalse();
      expect(PathUtil.isHidden('..')).assertFalse();
    });

    it('PATH_UTIL_05_segments', 0, () => {
      expect(PathUtil.splitSegments('/a/b/c').join(',')).assertEqual('a,b,c');
      expect(PathUtil.splitSegments('/').length).assertEqual(0);
      expect(PathUtil.isSubPath('/a/b', '/a/b/c')).assertTrue();
      expect(PathUtil.isSubPath('/a/b', '/a/bc')).assertFalse();
      expect(PathUtil.isSubPath('/a/b', '/a/b')).assertTrue();
    });

    it('PATH_UTIL_06_relative', 0, () => {
      expect(PathUtil.relative('/a/b', '/a/b/c/d')).assertEqual('c/d');
      expect(PathUtil.relative('/a/b/c', '/a/x')).assertEqual('../../x');
      expect(PathUtil.relative('a/b', 'a')).assertEqual('..');
      expect(PathUtil.relative('/a', '/a')).assertEqual('.');
      expect(PathUtil.relative('/a', 'b')).assertEqual('b');
    });

    it('PATH_UTIL_07_common_dir', 0, () => {
      expect(PathUtil.commonDir(['/a/b/c', '/a/b/d', '/a/e'])).assertEqual('/a');
      expect(PathUtil.commonDir(['a/b', 'a/c'])).assertEqual('a');
      expect(PathUtil.commonDir(['a', 'b'])).assertEqual('.');
      expect(PathUtil.commonDir(['/a', 'b'])).assertEqual('');
      expect(PathUtil.commonDir([])).assertEqual('');
    });

    it('PATH_UTIL_08_sanitize_and_unique', 0, () => {
      expect(PathUtil.toForwardSlashes('a\\b/c')).assertEqual('a/b/c');
      expect(PathUtil.sanitizeFileName('a<b>:"/\\|?*c')).assertEqual('a_b________c');
      expect(PathUtil.sanitizeFileName('  name.  ')).assertEqual('name');
      expect(PathUtil.sanitizeFileName('..')).assertEqual('untitled');
      expect(PathUtil.uniqueName(['a.mp3'], 'a.mp3')).assertEqual('a (1).mp3');
      expect(PathUtil.uniqueName(['a.mp3', 'a (1).mp3'], 'a.mp3')).assertEqual('a (2).mp3');
      expect(PathUtil.uniqueName(['a'], 'b')).assertEqual('b');
      expect(PathUtil.uniqueName(['.h'], '.h')).assertEqual('.h (1)');
    });
  });
}
