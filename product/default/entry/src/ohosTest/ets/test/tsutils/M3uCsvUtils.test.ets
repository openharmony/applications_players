/*
 * Copyright (c) 2026 Huawei Device Co., Ltd.
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 * http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

import { describe, expect, it } from '@ohos/hypium';
import { M3uAttributes, M3uEntry, M3uPlaylist, M3uPlaylistUtil } from './M3uPlaylistUtil';
import { CsvUtil } from './CsvUtil';

export default function M3uCsvUtilsTest() {
  describe('M3uPlaylistParserTest', () => {
    it('PARSE_BASIC_PLAYLIST', 0, () => {
      const text: string = '#EXTM3U\n#EXT-X-VERSION:3\n' +
        '#EXTINF:12.5 tvg-id="ch1" group-title="News",Title A\n' +
        'http://example.com/1.mp3\n' +
        '#EXTINF:-1,Title B\n' +
        'http://example.com/2.mp3\n';
      const playlist: M3uPlaylist = M3uPlaylistUtil.parse(text);
      expect(playlist.header).assertEqual('#EXTM3U');
      expect(playlist.version).assertEqual(3);
      expect(playlist.isMaster).assertFalse();
      expect(playlist.count()).assertEqual(2);
      const first: M3uEntry = playlist.entries[0];
      expect(first.location).assertEqual('http://example.com/1.mp3');
      expect(first.title).assertEqual('Title A');
      expect(first.duration).assertEqual(12.5);
      expect(first.attributes.get('tvg-id')).assertEqual('ch1');
      expect(first.attributes.get('group-title')).assertEqual('News');
      expect(first.isStream).assertFalse();
      const second: M3uEntry = playlist.entries[1];
      expect(second.title).assertEqual('Title B');
      expect(second.duration).assertEqual(-1);
    });

    it('PARSE_EXTENDED_PLAYLIST', 0, () => {
      const text: string = '#EXTM3U\n' +
        '#EXT-X-STREAM-INF:BANDWIDTH=1280000,RESOLUTION=640x360,CODECS="avc1.4d401e,mp4a.40.2"\n' +
        'low.m3u8\n';
      const playlist: M3uPlaylist = M3uPlaylistUtil.parse(text);
      expect(playlist.isMaster).assertTrue();
      expect(playlist.count()).assertEqual(1);
      const entry: M3uEntry = playlist.entries[0];
      expect(entry.isStream).assertTrue();
      expect(entry.location).assertEqual('low.m3u8');
      expect(entry.duration).assertEqual(-1);
      expect(entry.attributes.get('BANDWIDTH')).assertEqual('1280000');
      expect(entry.attributes.get('RESOLUTION')).assertEqual('640x360');
      expect(entry.attributes.get('CODECS')).assertEqual('avc1.4d401e,mp4a.40.2');
    });

    it('PARSE_TITLE_WITH_COMMA', 0, () => {
      const playlist: M3uPlaylist = M3uPlaylistUtil.parse('#EXTINF:10,Hello, world\nhttp://example.com/a.mp3');
      expect(playlist.entries[0].title).assertEqual('Hello, world');
      expect(playlist.entries[0].duration).assertEqual(10);
    });

    it('PARSE_ATTRIBUTE_WITH_COMMA_IN_QUOTES', 0, () => {
      const text: string = '#EXTINF:10 tvg-name="A, B",Title\nhttp://example.com/a.mp3';
      const playlist: M3uPlaylist = M3uPlaylistUtil.parse(text);
      expect(playlist.entries[0].title).assertEqual('Title');
      expect(playlist.entries[0].attributes.get('tvg-name')).assertEqual('A, B');
    });

    it('PARSE_INVALID_DURATION', 0, () => {
      const playlist: M3uPlaylist = M3uPlaylistUtil.parse('#EXTINF:abc,Title\nhttp://example.com/a.mp3');
      expect(playlist.entries[0].duration).assertEqual(-1);
      expect(playlist.entries[0].title).assertEqual('Title');
    });

    it('PARSE_IGNORES_COMMENTS_AND_UNKNOWN_DIRECTIVES', 0, () => {
      const text: string = '# a comment\n#EXT-X-TARGETDURATION:10\nhttp://example.com/a.mp3\n#EXTM3UX';
      const playlist: M3uPlaylist = M3uPlaylistUtil.parse(text);
      expect(playlist.count()).assertEqual(1);
      expect(playlist.entries[0].location).assertEqual('http://example.com/a.mp3');
      expect(playlist.entries[0].isStream).assertFalse();
    });

    it('PARSE_EMPTY_TEXT', 0, () => {
      const playlist: M3uPlaylist = M3uPlaylistUtil.parse('');
      expect(playlist.isEmpty()).assertTrue();
      expect(playlist.header).assertEqual('');
      expect(playlist.version).assertEqual(0);
      expect(playlist.isMaster).assertFalse();
      expect(M3uPlaylistUtil.isM3uText('')).assertFalse();
    });

    it('PARSE_DANGLING_EXTINF_IS_IGNORED', 0, () => {
      expect(M3uPlaylistUtil.parse('#EXTINF:5,Orphan').count()).assertEqual(0);
      expect(M3uPlaylistUtil.countEntries('#EXTINF:5,A\nhttp://example.com/1.mp3\n#EXTINF:5,B')).assertEqual(1);
    });
  });

  describe('M3uPlaylistGeneratorTest', () => {
    it('GENERATE_AND_ROUND_TRIP', 0, () => {
      const playlist: M3uPlaylist = new M3uPlaylist();
      playlist.header = '#EXTM3U';
      playlist.version = 3;
      const entry: M3uEntry = new M3uEntry('http://example.com/1.mp3', 'My Song', 125.5);
      entry.attributes.set('tvg-id', 'id1');
      entry.attributes.set('group-title', 'My Group');
      playlist.addEntry(entry);
      const stream: M3uEntry = new M3uEntry('stream.m3u8');
      stream.isStream = true;
      stream.attributes.set('BANDWIDTH', '1280000');
      stream.attributes.set('CODECS', 'avc1,mp4a');
      playlist.addEntry(stream);
      const text: string = M3uPlaylistUtil.generate(playlist);
      const expected: string = '#EXTM3U\n#EXT-X-VERSION:3\n' +
        '#EXTINF:125.5 tvg-id=id1 group-title="My Group",My Song\n' +
        'http://example.com/1.mp3\n' +
        '#EXT-X-STREAM-INF:BANDWIDTH=1280000,CODECS="avc1,mp4a"\n' +
        'stream.m3u8';
      expect(text).assertEqual(expected);
      expect(text.charAt(text.length - 1) === '\n').assertFalse();
      const parsed: M3uPlaylist = M3uPlaylistUtil.parse(text);
      expect(parsed.count()).assertEqual(2);
      expect(parsed.entries[0].title).assertEqual('My Song');
      expect(parsed.entries[0].duration).assertEqual(125.5);
      expect(parsed.entries[0].attributes.get('group-title')).assertEqual('My Group');
      expect(parsed.entries[1].isStream).assertTrue();
      expect(parsed.entries[1].attributes.get('CODECS')).assertEqual('avc1,mp4a');
    });

    it('GENERATE_WITHOUT_HEADER', 0, () => {
      const playlist: M3uPlaylist = new M3uPlaylist();
      playlist.version = 3;
      playlist.addEntry(new M3uEntry('a.mp3', 'A', 10));
      const text: string = M3uPlaylistUtil.generate(playlist, false);
      expect(text).assertEqual('#EXTINF:10,A\na.mp3');
    });

    it('GENERATE_DEFAULT_HEADER', 0, () => {
      const playlist: M3uPlaylist = new M3uPlaylist();
      expect(M3uPlaylistUtil.generate(playlist)).assertEqual('#EXTM3U');
    });

    it('GENERATE_STREAM_WITHOUT_ATTRIBUTES', 0, () => {
      const playlist: M3uPlaylist = new M3uPlaylist();
      const stream: M3uEntry = new M3uEntry('v.m3u8');
      stream.isStream = true;
      playlist.addEntry(stream);
      expect(M3uPlaylistUtil.generate(playlist, false)).assertEqual('#EXT-X-STREAM-INF:\nv.m3u8');
    });

    it('IS_M3U_TEXT', 0, () => {
      expect(M3uPlaylistUtil.isM3uText('\n  #EXTM3U\nhttp://example.com')).assertTrue();
      expect(M3uPlaylistUtil.isM3uText('#extm3u')).assertTrue();
      expect(M3uPlaylistUtil.isM3uText('#EXTINF:1,A\nhttp://example.com')).assertFalse();
      expect(M3uPlaylistUtil.isM3uText('http://example.com')).assertFalse();
      expect(M3uPlaylistUtil.isM3uText('#EXTM3U extra')).assertFalse();
    });
  });

  describe('M3uAttributesTest', () => {
    it('SET_GET_HAS_REMOVE', 0, () => {
      const attrs: M3uAttributes = new M3uAttributes();
      expect(attrs.isEmpty()).assertTrue();
      attrs.set('a', '1');
      attrs.set('b', '2');
      attrs.set('a', '3');
      expect(attrs.size()).assertEqual(2);
      expect(attrs.get('a')).assertEqual('3');
      expect(attrs.get('missing')).assertEqual('');
      expect(attrs.has('b')).assertTrue();
      expect(attrs.remove('b')).assertTrue();
      expect(attrs.remove('b')).assertFalse();
      expect(attrs.size()).assertEqual(1);
      expect(JSON.stringify(attrs.getKeys())).assertEqual('["a"]');
      expect(JSON.stringify(attrs.getValues())).assertEqual('["3"]');
    });

    it('COPY_MERGE_FORMAT', 0, () => {
      const source: M3uAttributes = new M3uAttributes();
      source.set('a', '1');
      source.set('b', 'hello world');
      const copy: M3uAttributes = source.copy();
      copy.set('a', '9');
      expect(source.get('a')).assertEqual('1');
      source.merge(copy);
      expect(source.get('a')).assertEqual('9');
      expect(source.format(' ')).assertEqual('a=9 b="hello world"');
      const emptyValue: M3uAttributes = new M3uAttributes();
      emptyValue.set('empty', '');
      emptyValue.set('eq', 'a=b');
      expect(emptyValue.format()).assertEqual('empty="",eq="a=b"');
    });

    it('QUOTE_AND_NEEDS_QUOTES', 0, () => {
      expect(M3uAttributes.needsQuotes('')).assertTrue();
      expect(M3uAttributes.needsQuotes('plain')).assertFalse();
      expect(M3uAttributes.needsQuotes('has space')).assertTrue();
      expect(M3uAttributes.needsQuotes('a,b')).assertTrue();
      expect(M3uAttributes.needsQuotes('a=b')).assertTrue();
      expect(M3uAttributes.needsQuotes('say "hi"')).assertTrue();
      expect(M3uAttributes.quoteValue('say "hi"')).assertEqual('"say \\"hi\\""');
    });

    it('PARSE_ATTRIBUTES_QUOTED_AND_ESCAPED', 0, () => {
      const attrs: M3uAttributes = M3uPlaylistUtil.parseAttributeText(
        'tvg-id="ch 1" tvg-name="A \\"B\\"" group-title=News', ' ');
      expect(attrs.get('tvg-id')).assertEqual('ch 1');
      expect(attrs.get('tvg-name')).assertEqual('A "B"');
      expect(attrs.get('group-title')).assertEqual('News');
      const commaAttrs: M3uAttributes = M3uPlaylistUtil.parseAttributeText('key="a,b",x=1', ',');
      expect(commaAttrs.get('key')).assertEqual('a,b');
      expect(commaAttrs.get('x')).assertEqual('1');
    });

    it('PARSE_ATTRIBUTES_MALFORMED_FRAGMENTS_ARE_SKIPPED', 0, () => {
      const attrs: M3uAttributes = M3uPlaylistUtil.parseAttributeText('=bad x=1 "quoted"=2 y', ' ');
      expect(attrs.size()).assertEqual(1);
      expect(attrs.get('x')).assertEqual('1');
    });
  });

  describe('M3uPlaylistModelTest', () => {
    it('FIND_FIRST_AND_TOTALS', 0, () => {
      const playlist: M3uPlaylist = new M3uPlaylist();
      playlist.addEntry(new M3uEntry('u1', 'One', 12.5));
      playlist.addEntry(new M3uEntry('u2', 'Two', -1));
      playlist.addEntry(new M3uEntry('u3', 'Three', 7.5));
      const found: M3uEntry | null = playlist.findFirst('u2');
      expect(found === null).assertFalse();
      if (found !== null) {
        expect(found.title).assertEqual('Two');
      }
      expect(playlist.findFirst('nope') === null).assertTrue();
      expect(playlist.getTotalDuration()).assertEqual(20);
      expect(JSON.stringify(playlist.getLocations())).assertEqual('["u1","u2","u3"]');
    });

    it('DEDUPLICATE', 0, () => {
      const playlist: M3uPlaylist = new M3uPlaylist();
      playlist.version = 2;
      playlist.addEntry(new M3uEntry('u1', 'First', 1));
      playlist.addEntry(new M3uEntry('u2', 'Second', 2));
      playlist.addEntry(new M3uEntry('u1', 'Duplicate', 3));
      const deduplicated: M3uPlaylist = M3uPlaylistUtil.deduplicate(playlist);
      expect(deduplicated.count()).assertEqual(2);
      expect(deduplicated.entries[0].title).assertEqual('First');
      expect(deduplicated.version).assertEqual(2);
      expect(playlist.count()).assertEqual(3);
    });
  });

  describe('CsvParseTest', () => {
    it('PARSE_BASIC', 0, () => {
      const rows: Array<Array<string>> = CsvUtil.parse('a,b,c\n1,2,3');
      expect(rows.length).assertEqual(2);
      expect(JSON.stringify(rows)).assertEqual('[["a","b","c"],["1","2","3"]]');
    });

    it('PARSE_QUOTED_FIELDS', 0, () => {
      const rows: Array<Array<string>> = CsvUtil.parse('"a,1","b""2","c\nd"\r\nx,y,z');
      expect(rows.length).assertEqual(2);
      expect(rows[0][0]).assertEqual('a,1');
      expect(rows[0][1]).assertEqual('b"2');
      expect(rows[0][2]).assertEqual('c\nd');
      expect(rows[1][2]).assertEqual('z');
    });

    it('PARSE_EDGE_CASES', 0, () => {
      expect(CsvUtil.parse('').length).assertEqual(0);
      expect(CsvUtil.countRows('a,b\n')).assertEqual(1);
      expect(JSON.stringify(CsvUtil.parse(','))).assertEqual('[["",""]]');
      expect(JSON.stringify(CsvUtil.parse('""'))).assertEqual('[[""]]');
      expect(JSON.stringify(CsvUtil.parse('a\n\nb'))).assertEqual('[["a"],[""],["b"]]');
      expect(JSON.stringify(CsvUtil.parse('a\r\nb\rc'))).assertEqual('[["a"],["b"],["c"]]');
    });

    it('PARSE_CUSTOM_DELIMITER', 0, () => {
      const rows: Array<Array<string>> = CsvUtil.parse('a;"b;c";d', ';');
      expect(JSON.stringify(rows)).assertEqual('[["a","b;c","d"]]');
      expect(JSON.stringify(CsvUtil.parse('a,b', '::'))).assertEqual('[["a","b"]]');
    });

    it('PARSE_LINE', 0, () => {
      expect(JSON.stringify(CsvUtil.parseLine('a,"b,c"'))).assertEqual('["a","b,c"]');
      expect(CsvUtil.parseLine('').length).assertEqual(0);
      expect(CsvUtil.parseLine('x;y', ';')[1]).assertEqual('y');
    });

    it('PARSE_UNCLOSED_QUOTE_IS_LENIENT', 0, () => {
      const rows: Array<Array<string>> = CsvUtil.parse('"abc,def');
      expect(rows.length).assertEqual(1);
      expect(rows[0][0]).assertEqual('abc,def');
    });
  });

  describe('CsvFormatTest', () => {
    it('FORMAT_BASIC', 0, () => {
      const rows: Array<Array<string>> = [['a', 'b'], ['1', '2']];
      expect(CsvUtil.format(rows)).assertEqual('a,b\n1,2');
      expect(CsvUtil.format(rows, ',', '\r\n')).assertEqual('a,b\r\n1,2');
      expect(CsvUtil.format([['x', 'y']], ';')).assertEqual('x;y');
    });

    it('FORMAT_ESCAPES_SPECIAL_FIELDS', 0, () => {
      const rows: Array<Array<string>> = [['a,b', 'c"d', 'e\nf']];
      expect(CsvUtil.format(rows)).assertEqual('"a,b","c""d","e\nf"');
      expect(CsvUtil.format([['']])).assertEqual('""');
      expect(CsvUtil.format([['a', 'b', '']])).assertEqual('a,b,');
      expect(CsvUtil.format([['', '']])).assertEqual(',');
      expect(CsvUtil.format([])).assertEqual('');
    });

    it('FORMAT_AND_PARSE_ROUND_TRIP', 0, () => {
      const rows: Array<Array<string>> = [
        ['name', 'note'],
        ['x', 'has, comma'],
        ['y', 'say "hi"'],
        ['z', 'line1\nline2'],
        ['w', '']
      ];
      const text: string = CsvUtil.format(rows);
      const parsed: Array<Array<string>> = CsvUtil.parse(text);
      expect(JSON.stringify(parsed)).assertEqual(JSON.stringify(rows));
    });

    it('ESCAPE_FIELD_AND_NEEDS_QUOTES', 0, () => {
      expect(CsvUtil.escapeField('a,b')).assertEqual('"a,b"');
      expect(CsvUtil.escapeField('plain')).assertEqual('plain');
      expect(CsvUtil.escapeField('', ',', true)).assertEqual('""');
      expect(CsvUtil.needsQuotes('a')).assertFalse();
      expect(CsvUtil.needsQuotes('a b')).assertFalse();
      expect(CsvUtil.needsQuotes('a,b')).assertTrue();
      expect(CsvUtil.needsQuotes('a"b')).assertTrue();
      expect(CsvUtil.needsQuotes(' a')).assertTrue();
      expect(CsvUtil.needsQuotes('a ')).assertTrue();
      expect(CsvUtil.needsQuotes('')).assertFalse();
    });
  });

  describe('CsvHelperTest', () => {
    it('DETECT_DELIMITER', 0, () => {
      expect(CsvUtil.detectDelimiter('a;b;c\n1;2;3')).assertEqual(';');
      expect(CsvUtil.detectDelimiter('"a,b";c;d\n1;2;3')).assertEqual(';');
      expect(CsvUtil.detectDelimiter('a,b\nc')).assertEqual(',');
      expect(CsvUtil.detectDelimiter('abc')).assertEqual(',');
      expect(CsvUtil.detectDelimiter('a\tb\tc')).assertEqual('\t');
      expect(CsvUtil.detectDelimiter('a|b')).assertEqual('|');
      expect(CsvUtil.detectDelimiter('a,b;c')).assertEqual(',');
    });

    it('GET_COLUMN_AND_CELL', 0, () => {
      const rows: Array<Array<string>> = [['a', 'b'], ['c'], ['d', 'e']];
      expect(JSON.stringify(CsvUtil.getColumn(rows, 1))).assertEqual('["b","e"]');
      expect(CsvUtil.getColumn(rows, -1).length).assertEqual(0);
      expect(CsvUtil.getColumn(rows, 5).length).assertEqual(0);
      expect(CsvUtil.getCell(rows, 0, 1, 'x')).assertEqual('b');
      expect(CsvUtil.getCell(rows, 5, 0, 'x')).assertEqual('x');
      expect(CsvUtil.getCell(rows, 0, 5)).assertEqual('');
      expect(CsvUtil.getCell(rows, -1, 0)).assertEqual('');
    });

    it('DROP_EMPTY_ROWS_AND_TRANSPOSE', 0, () => {
      const rows: Array<Array<string>> = [['a', ''], ['', ' '], ['', ''], ['x']];
      const filtered: Array<Array<string>> = CsvUtil.dropEmptyRows(rows);
      expect(filtered.length).assertEqual(2);
      expect(JSON.stringify(filtered)).assertEqual('[["a",""],["x"]]');
      const transposed: Array<Array<string>> = CsvUtil.transpose([['a', 'b', 'c'], ['1', '2']]);
      expect(JSON.stringify(transposed)).assertEqual('[["a","1"],["b","2"],["c",""]]');
      expect(CsvUtil.transpose([]).length).assertEqual(0);
    });
  });
}
