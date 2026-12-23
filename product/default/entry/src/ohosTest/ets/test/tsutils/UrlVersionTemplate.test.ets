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
import { QueryItem, UrlQueryUtil } from './UrlQueryUtil';
import { Version, VersionUtil } from './VersionUtil';
import { TemplateUtil } from './TemplateUtil';

export default function UrlVersionTemplateTest() {
  describe('UrlQueryTest', () => {
    it('PARSE_QUERY_BASIC', 0, () => {
      const items: Array<QueryItem> = UrlQueryUtil.parseQuery('?a=1&b=hello%20world&c=&d');
      expect(items.length).assertEqual(4);
      expect(items[0].key).assertEqual('a');
      expect(items[0].value).assertEqual('1');
      expect(items[1].value).assertEqual('hello world');
      expect(items[2].value).assertEqual('');
      expect(items[3].key).assertEqual('d');
      expect(items[3].value).assertEqual('');
      expect(UrlQueryUtil.parseQuery('?').length).assertEqual(0);
      expect(UrlQueryUtil.parseQuery('').length).assertEqual(0);
      expect(UrlQueryUtil.parseQuery('?a=1#frag').length).assertEqual(1);
      expect(UrlQueryUtil.parseQuery('a=1&&b=2').length).assertEqual(2);
    });

    it('PARSE_QUERY_DECODING', 0, () => {
      const items: Array<QueryItem> = UrlQueryUtil.parseQuery(
        'a=1+2&x=%E4%B8%AD%E6%96%87&e=%F0%9F%98%80&y=%zz%2&z=%FF');
      expect(items[0].value).assertEqual('1 2');
      expect(items[1].value).assertEqual('中文');
      expect(items[2].value).assertEqual('😀');
      expect(items[3].value).assertEqual('%zz%2');
      expect(items[4].value).assertEqual('\uFFFD');
    });

    it('DECODE_COMPONENT', 0, () => {
      expect(UrlQueryUtil.decodeComponent('a+b')).assertEqual('a b');
      expect(UrlQueryUtil.decodeComponent('a+b', false)).assertEqual('a+b');
      expect(UrlQueryUtil.decodeComponent('%E4%B8%AD%E6%96%87')).assertEqual('中文');
      expect(UrlQueryUtil.decodeComponent('100%')).assertEqual('100%');
      expect(UrlQueryUtil.decodeComponent('%2')).assertEqual('%2');
    });

    it('ENCODE_COMPONENT', 0, () => {
      expect(UrlQueryUtil.encodeComponent('a b/中')).assertEqual('a%20b%2F%E4%B8%AD');
      expect(UrlQueryUtil.encodeComponent('a b', true)).assertEqual('a+b');
      expect(UrlQueryUtil.encodeComponent('-_.~')).assertEqual('-_.~');
      expect(UrlQueryUtil.encodeComponent('é')).assertEqual('%C3%A9');
      expect(UrlQueryUtil.encodeComponent('😀')).assertEqual('%F0%9F%98%80');
      expect(UrlQueryUtil.decodeComponent('%F0%9F%98%80')).assertEqual('😀');
    });

    it('STRINGIFY_AND_ROUND_TRIP', 0, () => {
      const items: Array<QueryItem> = [new QueryItem('a', 'x y'), new QueryItem('b', '')];
      expect(UrlQueryUtil.stringify(items)).assertEqual('a=x%20y&b=');
      expect(UrlQueryUtil.stringify(items, true)).assertEqual('a=x+y&b=');
      const roundTrip: Array<QueryItem> = [
        new QueryItem('name', '你好 & = ?'),
        new QueryItem('q', 'a+b c'),
        new QueryItem('flag', '')
      ];
      const parsed: Array<QueryItem> = UrlQueryUtil.parseQuery(UrlQueryUtil.stringify(roundTrip));
      expect(parsed.length).assertEqual(3);
      for (let index = 0; index < roundTrip.length; index++) {
        expect(parsed[index].equals(roundTrip[index])).assertTrue();
      }
    });

    it('QUERY_ITEM_CLONE_AND_EQUALS', 0, () => {
      const item: QueryItem = new QueryItem('a', '1');
      const copy: QueryItem = item.clone();
      copy.value = '2';
      expect(item.value).assertEqual('1');
      expect(item.equals(copy)).assertFalse();
      expect(item.equals(new QueryItem('a', '1'))).assertTrue();
    });

    it('GET_VALUES_AND_HAS_KEY', 0, () => {
      expect(UrlQueryUtil.getValue('a=1&a=2&b=3', 'a')).assertEqual('1');
      expect(UrlQueryUtil.getValue('a=1', 'z', 'def')).assertEqual('def');
      expect(JSON.stringify(UrlQueryUtil.getValues('a=1&a=2&b=3', 'a'))).assertEqual('["1","2"]');
      expect(UrlQueryUtil.hasKey('a=1', 'b')).assertFalse();
      expect(UrlQueryUtil.hasKey('flag', 'flag')).assertTrue();
    });

    it('MUTATE_QUERY', 0, () => {
      expect(UrlQueryUtil.setValue('a=1&b=2', 'a', 'x y')).assertEqual('b=2&a=x%20y');
      expect(UrlQueryUtil.setValue('a=1', 'b', '2')).assertEqual('a=1&b=2');
      expect(UrlQueryUtil.removeKey('a=1&b=2&a=3', 'a')).assertEqual('b=2');
      expect(UrlQueryUtil.addValue('a=1', 'a', '2')).assertEqual('a=1&a=2');
      expect(UrlQueryUtil.addValue('', 'b', '2')).assertEqual('b=2');
    });

    it('APPEND_QUERY', 0, () => {
      expect(UrlQueryUtil.appendQuery('/path', 'a=1')).assertEqual('/path?a=1');
      expect(UrlQueryUtil.appendQuery('/path?x=1', 'a=1')).assertEqual('/path?x=1&a=1');
      expect(UrlQueryUtil.appendQuery('/path?', 'a=1')).assertEqual('/path?a=1');
      expect(UrlQueryUtil.appendQuery('/path?x=1&', 'a=1')).assertEqual('/path?x=1&a=1');
      expect(UrlQueryUtil.appendQuery('/path', '')).assertEqual('/path');
      expect(UrlQueryUtil.appendQuery('/p#frag', 'a=1')).assertEqual('/p?a=1#frag');
      expect(UrlQueryUtil.appendQuery('/p?x=1#frag', 'a=1')).assertEqual('/p?x=1&a=1#frag');
    });

    it('URL_PARTS', 0, () => {
      expect(UrlQueryUtil.getQueryPart('/p?a=1#f')).assertEqual('a=1');
      expect(UrlQueryUtil.getQueryPart('/p')).assertEqual('');
      expect(UrlQueryUtil.getQueryPart('/p#f')).assertEqual('');
      expect(UrlQueryUtil.getQueryPart('/p?')).assertEqual('');
      expect(UrlQueryUtil.getBasePart('/p?a=1#f')).assertEqual('/p');
      expect(UrlQueryUtil.getBasePart('/p#f')).assertEqual('/p');
      expect(UrlQueryUtil.getBasePart('/p')).assertEqual('/p');
    });
  });

  describe('VersionParseTest', () => {
    it('PARSE_VALID_VERSIONS', 0, () => {
      const full: Version | null = VersionUtil.parse(' 1.2.3-beta.1+build.5 ');
      expect(full === null).assertFalse();
      if (full !== null) {
        expect(full.major).assertEqual(1);
        expect(full.minor).assertEqual(2);
        expect(full.patch).assertEqual(3);
        expect(full.prerelease).assertEqual('beta.1');
        expect(full.build).assertEqual('build.5');
        expect(full.format()).assertEqual('1.2.3-beta.1+build.5');
        expect(full.isPrerelease()).assertTrue();
      }
      const majorOnly: Version | null = VersionUtil.parse('v2');
      expect(majorOnly === null).assertFalse();
      if (majorOnly !== null) {
        expect(majorOnly.format()).assertEqual('2.0.0');
        expect(majorOnly.isPrerelease()).assertFalse();
      }
      const minorOnly: Version | null = VersionUtil.parse('1.2');
      expect(minorOnly === null).assertFalse();
      if (minorOnly !== null) {
        expect(minorOnly.format()).assertEqual('1.2.0');
      }
      expect(VersionUtil.isValid('1.2.3')).assertTrue();
    });

    it('PARSE_INVALID_VERSIONS', 0, () => {
      expect(VersionUtil.parse('') === null).assertTrue();
      expect(VersionUtil.parse('v') === null).assertTrue();
      expect(VersionUtil.parse('1.2.3.4') === null).assertTrue();
      expect(VersionUtil.parse('1..2') === null).assertTrue();
      expect(VersionUtil.parse('1.a') === null).assertTrue();
      expect(VersionUtil.parse('1.2.3-') === null).assertTrue();
      expect(VersionUtil.parse('1.2.3+') === null).assertTrue();
      expect(VersionUtil.parse('abc') === null).assertTrue();
      expect(VersionUtil.isValid('1.2.3.4')).assertFalse();
    });
  });

  describe('VersionCompareTest', () => {
    it('COMPARE_NUMERIC_PARTS', 0, () => {
      expect(VersionUtil.compareText('1.2.3', '1.2.4')).assertEqual(-1);
      expect(VersionUtil.compareText('1.10.0', '1.2.0')).assertEqual(1);
      expect(VersionUtil.compareText('2', '1.9.9')).assertEqual(1);
      expect(VersionUtil.compareText('1.0.0', '1.0.0')).assertEqual(0);
    });

    it('COMPARE_PRERELEASE', 0, () => {
      expect(VersionUtil.compareText('1.0.0-alpha', '1.0.0')).assertEqual(-1);
      expect(VersionUtil.compareText('1.0.0-alpha', '1.0.0-alpha.1')).assertEqual(-1);
      expect(VersionUtil.compareText('1.0.0-alpha.1', '1.0.0-alpha.beta')).assertEqual(-1);
      expect(VersionUtil.compareText('1.0.0-beta.2', '1.0.0-beta.11')).assertEqual(-1);
      expect(VersionUtil.compareText('1.0.0-beta.11', '1.0.0-rc.1')).assertEqual(-1);
      expect(VersionUtil.compareText('1.0.0+build1', '1.0.0+build2')).assertEqual(0);
    });

    it('COMPARE_INVALID', 0, () => {
      expect(VersionUtil.compareText('bad', '1.0.0')).assertEqual(1);
      expect(VersionUtil.compareText('1.0.0', 'bad')).assertEqual(-1);
      expect(VersionUtil.compareText('bad', 'worse')).assertEqual(0);
    });

    it('BOOLEAN_HELPERS', 0, () => {
      expect(VersionUtil.isGreater('2.0', '1.9.9')).assertTrue();
      expect(VersionUtil.isGreater('1.0.0-alpha', '1.0.0')).assertFalse();
      expect(VersionUtil.isLess('1.0.0-alpha', '1.0.0')).assertTrue();
      expect(VersionUtil.isEqual('1.0.0+b1', '1.0.0+b2')).assertTrue();
      expect(VersionUtil.isEqual('bad', 'bad')).assertFalse();
      expect(VersionUtil.isStable('1.0.0')).assertTrue();
      expect(VersionUtil.isStable('1.0.0-rc')).assertFalse();
      expect(VersionUtil.isStable('bad')).assertFalse();
    });

    it('BUMP_PARTS', 0, () => {
      const version: Version = new Version(1, 2, 3, 'beta', 'build');
      expect(VersionUtil.bumpMajor(version).format()).assertEqual('2.0.0');
      expect(VersionUtil.bumpMinor(version).format()).assertEqual('1.3.0');
      expect(VersionUtil.bumpPatch(version).format()).assertEqual('1.2.4');
    });
  });

  describe('VersionConstraintTest', () => {
    it('BASIC_COMPARATORS', 0, () => {
      expect(VersionUtil.satisfies('1.2.3', '>=1.2.0')).assertTrue();
      expect(VersionUtil.satisfies('1.2.3', '>=1.2.0 <2.0.0')).assertTrue();
      expect(VersionUtil.satisfies('2.0.0', '>=1.2.0 <2.0.0')).assertFalse();
      expect(VersionUtil.satisfies('1.2.3', '!=1.2.3')).assertFalse();
      expect(VersionUtil.satisfies('1.2.4', '!=1.2.3')).assertTrue();
      expect(VersionUtil.satisfies('1.2.0', '1.2')).assertTrue();
      expect(VersionUtil.satisfies('1.2.0', '=1.2')).assertTrue();
      expect(VersionUtil.satisfies('1.2.3', '1.2.3')).assertTrue();
      expect(VersionUtil.satisfies('1.2.3', '<1.2.3')).assertFalse();
      expect(VersionUtil.satisfies('1.2.2', '<=1.2.3')).assertTrue();
    });

    it('CARET_AND_TILDE', 0, () => {
      expect(VersionUtil.satisfies('1.2.3', '^1.2.3')).assertTrue();
      expect(VersionUtil.satisfies('1.9.9', '^1.2.3')).assertTrue();
      expect(VersionUtil.satisfies('2.0.0', '^1.2.3')).assertFalse();
      expect(VersionUtil.satisfies('0.2.5', '^0.2.3')).assertTrue();
      expect(VersionUtil.satisfies('0.3.0', '^0.2.3')).assertFalse();
      expect(VersionUtil.satisfies('0.0.3', '^0.0.3')).assertTrue();
      expect(VersionUtil.satisfies('0.0.4', '^0.0.3')).assertFalse();
      expect(VersionUtil.satisfies('1.2.9', '~1.2.3')).assertTrue();
      expect(VersionUtil.satisfies('1.3.0', '~1.2.3')).assertFalse();
      expect(VersionUtil.satisfies('2.0.0', '~1.2.3')).assertFalse();
    });

    it('OR_GROUPS_AND_INVALID', 0, () => {
      expect(VersionUtil.satisfies('1.2.3', '>=2.0.0 || ^1.0.0')).assertTrue();
      expect(VersionUtil.satisfies('1.5.0', '>=1.0.0 <1.4.0 || >=2.0.0')).assertFalse();
      expect(VersionUtil.satisfies('bad', '>=1.0.0')).assertFalse();
      expect(VersionUtil.satisfies('1.0.0', '>=bad')).assertFalse();
      expect(VersionUtil.satisfies('1.0.0', '')).assertFalse();
      expect(VersionUtil.satisfies('1.0.0', '   ')).assertFalse();
      expect(VersionUtil.satisfies('1.0.0-alpha', '>=1.0.0')).assertFalse();
    });

    it('FILTER_AND_SORT', 0, () => {
      expect(JSON.stringify(VersionUtil.filterSatisfying(['1.0.0', '1.2.0', '2.0.0', 'bad'], '^1.0.0')))
        .assertEqual('["1.0.0","1.2.0"]');
      expect(VersionUtil.maxVersion(['1.2.0', '2.0.0', '1.9.9', 'bad'])).assertEqual('2.0.0');
      expect(VersionUtil.maxVersion(['bad']) === null).assertTrue();
      expect(VersionUtil.maxVersion([]) === null).assertTrue();
      expect(VersionUtil.minVersion(['1.2.0', '2.0.0', '1.9.9'])).assertEqual('1.2.0');
      expect(JSON.stringify(VersionUtil.sortVersions(['1.10.0', '1.2.0', 'bad', '1.2.0-rc', '2.0.0'])))
        .assertEqual('["1.2.0-rc","1.2.0","1.10.0","2.0.0","bad"]');
    });
  });

  describe('TemplateRenderTest', () => {
    it('RENDER_PLACEHOLDERS', 0, () => {
      const values: Map<string, string> = new Map<string, string>();
      values.set('name', 'World');
      values.set('greet', 'Hello');
      values.set('empty', '');
      values.set('nested', '{{other}}');
      expect(TemplateUtil.render('Hi {{ name }}!', values)).assertEqual('Hi World!');
      expect(TemplateUtil.render('{{greet}}, {{name}}', values)).assertEqual('Hello, World');
      expect(TemplateUtil.render('{{missing}}', values)).assertEqual('{{missing}}');
      expect(TemplateUtil.render('{{ missing }}', values, false)).assertEqual('');
      expect(TemplateUtil.render('{{missing|anon}}', values)).assertEqual('anon');
      expect(TemplateUtil.render('{{missing|}}', values)).assertEqual('');
      expect(TemplateUtil.render('{{missing|a|b}}', values)).assertEqual('a|b');
      expect(TemplateUtil.render('{{empty}}', values)).assertEqual('');
      expect(TemplateUtil.render('{{nested}}', values)).assertEqual('{{other}}');
      expect(TemplateUtil.render('{{}}', values)).assertEqual('{{}}');
      expect(TemplateUtil.render('plain', values)).assertEqual('plain');
      expect(TemplateUtil.render('abc {{name', values)).assertEqual('abc {{name');
      expect(TemplateUtil.render('{{#if x}}A{{/if}}', values)).assertEqual('{{#if x}}A{{/if}}');
    });

    it('RENDER_ESCAPE_AND_CONCAT', 0, () => {
      const values: Map<string, string> = new Map<string, string>();
      values.set('name', 'World');
      const escaped: string = TemplateUtil.escapeText('{{name}}');
      expect(escaped).assertEqual('\\{{name}}');
      expect(TemplateUtil.render(escaped, values)).assertEqual('{{name}}');
      expect(TemplateUtil.render('a \\{{name}} b {{name}}', values)).assertEqual('a {{name}} b World');
      expect(TemplateUtil.escapeText('a {{b}} c')).assertEqual('a \\{{b}} c');
      expect(TemplateUtil.escapeText('plain')).assertEqual('plain');
    });

    it('RENDER_EACH', 0, () => {
      const first: Map<string, string> = new Map<string, string>();
      first.set('name', 'a');
      first.set('size', '1');
      const second: Map<string, string> = new Map<string, string>();
      second.set('name', 'b');
      const items: Array<Map<string, string>> = [first, second];
      expect(TemplateUtil.renderEach('{{name}}({{size}})', items, ', ')).assertEqual('a(1), b({{size}})');
      expect(TemplateUtil.renderEach('{{name}}({{size}})', items, ', ', false)).assertEqual('a(1), b()');
      expect(TemplateUtil.renderEach('x', [], ', ')).assertEqual('');
    });
  });

  describe('TemplateConditionalTest', () => {
    it('CONDITIONAL_IF', 0, () => {
      const flags: Map<string, boolean> = new Map<string, boolean>();
      flags.set('show', true);
      flags.set('hide', false);
      expect(TemplateUtil.renderConditional('A{{#if show}}B{{/if}}C', flags)).assertEqual('ABC');
      expect(TemplateUtil.renderConditional('A{{#if hide}}B{{/if}}C', flags)).assertEqual('AC');
      expect(TemplateUtil.renderConditional('A{{#if other}}B{{/if}}C', flags)).assertEqual('AC');
    });

    it('CONDITIONAL_NESTED', 0, () => {
      const flags: Map<string, boolean> = new Map<string, boolean>();
      flags.set('show', true);
      flags.set('hide', false);
      expect(TemplateUtil.renderConditional('{{#if show}}1{{#if hide}}2{{/if}}3{{/if}}', flags)).assertEqual('13');
      expect(TemplateUtil.renderConditional('{{#if hide}}1{{#if show}}2{{/if}}3{{/if}}X', flags)).assertEqual('X');
      expect(TemplateUtil.renderConditional('{{#if show}}a{{#if show}}b{{/if}}c{{/if}}', flags)).assertEqual('abc');
      expect(TemplateUtil.renderConditional('{{#if show}}1{{#if show}}2{{/if}}3{{/if}}', flags))
        .assertEqual('123');
    });

    it('CONDITIONAL_UNCLOSED_AND_EMPTY', 0, () => {
      const flags: Map<string, boolean> = new Map<string, boolean>();
      flags.set('show', true);
      expect(TemplateUtil.renderConditional('A{{#if show}}B', flags)).assertEqual('A{{#if show}}B');
      expect(TemplateUtil.renderConditional('plain', flags)).assertEqual('plain');
    });

    it('CONDITIONAL_PLUS_RENDER', 0, () => {
      const flags: Map<string, boolean> = new Map<string, boolean>();
      flags.set('show', true);
      const values: Map<string, string> = new Map<string, string>();
      values.set('name', 'World');
      const text: string = TemplateUtil.renderConditional('{{#if show}}Hi {{name}}{{/if}}', flags);
      expect(TemplateUtil.render(text, values)).assertEqual('Hi World');
    });
  });

  describe('TemplateInspectAndTextTest', () => {
    it('EXTRACT_KEYS', 0, () => {
      const template: string = '{{a}} {{b}} {{a}} {{c|d}} \\{{e}} {{#if f}}{{g}}{{/if}}';
      expect(JSON.stringify(TemplateUtil.extractKeys(template))).assertEqual('["a","b","c","g"]');
      expect(TemplateUtil.hasPlaceholder(template, 'b')).assertTrue();
      expect(TemplateUtil.hasPlaceholder('x', 'a')).assertFalse();
      expect(TemplateUtil.countPlaceholders(template)).assertEqual(5);
    });

    it('EXTRACT_CONDITIONAL_KEYS', 0, () => {
      const template: string = '{{#if f}}{{#if g}}{{#if f}}{{/if}}';
      expect(JSON.stringify(TemplateUtil.extractConditionalKeys(template))).assertEqual('["f","g"]');
      expect(TemplateUtil.extractConditionalKeys('plain').length).assertEqual(0);
    });

    it('INDENT_AND_TRUNCATE', 0, () => {
      expect(TemplateUtil.indent('a\n\nb', '> ')).assertEqual('> a\n\n> b');
      expect(TemplateUtil.indent('a\n', '- ')).assertEqual('- a\n');
      expect(TemplateUtil.indent('', '- ')).assertEqual('');
      expect(TemplateUtil.truncate('hello world', 8)).assertEqual('hello...');
      expect(TemplateUtil.truncate('hello', 10)).assertEqual('hello');
      expect(TemplateUtil.truncate('hello', 0)).assertEqual('');
      expect(TemplateUtil.truncate('hello', 3, '...')).assertEqual('hel');
      expect(TemplateUtil.truncate('hello', 5, '..')).assertEqual('hello');
      expect(TemplateUtil.truncate('hello', 4, '..')).assertEqual('he..');
    });
  });
}
