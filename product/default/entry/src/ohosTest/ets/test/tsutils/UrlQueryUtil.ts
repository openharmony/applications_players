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

/**
 * 纯字符串的 URL 查询串工具类（仅用于测试辅助）。
 *
 * 约定如下：
 * 1. 解析时忽略开头的 '?' 与尾部的 '#fragment'，按 '&' 拆分键值对。
 * 2. '+' 解码为空格；'%XX' 按 UTF-8 解码，非法或残缺的百分号转义保持原样。
 * 3. 编码时只保留 RFC 3986 的非保留字符（A-Z、a-z、0-9、'-'、'_'、'.'、'~'），
 *    其余字符按 UTF-8 百分号编码，十六进制字母大写。
 * 4. 解析结果保留重复键与出现顺序，不会抛出异常。
 */

/**
 * 查询串中的一个键值项。
 */
export class QueryItem {
  public key: string = '';
  public value: string = '';

  constructor(key: string = '', value: string = '') {
    this.key = key;
    this.value = value;
  }

  /**
   * 复制当前项。
   *
   * @return QueryItem 新的键值项
   */
  public clone(): QueryItem {
    return new QueryItem(this.key, this.value);
  }

  /**
   * 判断两个键值项是否完全相同。
   *
   * @param other 另一个键值项
   * @return boolean true 表示键与值都相同
   */
  public equals(other: QueryItem): boolean {
    return this.key === other.key && this.value === other.value;
  }
}

/**
 * URL 查询串解析、编码与修改工具类。
 */
export class UrlQueryUtil {
  /**
   * 解析查询串为键值项数组。
   *
   * 开头的 '?' 会被忽略，'#' 之后的内容不会被解析，空片段会被跳过。
   * 没有 '=' 的片段视为值为空的键。重复键按出现顺序保留。
   *
   * @param query 查询串，可带或不带开头的 '?'
   * @return Array<QueryItem> 解析出的键值项
   */
  public static parseQuery(query: string): Array<QueryItem> {
    const result: Array<QueryItem> = [];
    let input: string = query;
    if (input.charAt(0) === '?') {
      input = input.substring(1);
    }
    const hashIndex: number = input.indexOf('#');
    if (hashIndex >= 0) {
      input = input.substring(0, hashIndex);
    }
    if (input.length === 0) {
      return result;
    }
    const segments: Array<string> = input.split('&');
    for (let index = 0; index < segments.length; index++) {
      const segment: string = segments[index];
      if (segment.length === 0) {
        continue;
      }
      const equalsIndex: number = segment.indexOf('=');
      if (equalsIndex < 0) {
        result.push(new QueryItem(UrlQueryUtil.decodeComponent(segment), ''));
      } else {
        result.push(new QueryItem(
          UrlQueryUtil.decodeComponent(segment.substring(0, equalsIndex)),
          UrlQueryUtil.decodeComponent(segment.substring(equalsIndex + 1))));
      }
    }
    return result;
  }

  /**
   * 解码一个查询串片段（application/x-www-form-urlencoded 风格）。
   *
   * '+' 在 plusAsSpace 为 true 时解码为空格；连续的 '%XX' 会合并为 UTF-8 字节序列解码，
   * 遇到非法转义或无效 UTF-8 序列时保留原字符或输出 '\uFFFD'。
   *
   * @param text 待解码的文本
   * @param plusAsSpace 是否把 '+' 视为空格，默认 true
   * @return string 解码后的文本
   */
  public static decodeComponent(text: string, plusAsSpace: boolean = true): string {
    let result: string = '';
    let index: number = 0;
    while (index < text.length) {
      const ch: string = text.charAt(index);
      if (ch === '+') {
        result += plusAsSpace ? ' ' : '+';
        index++;
        continue;
      }
      if (ch === '%' && index + 2 < text.length &&
        UrlQueryUtil.isHexDigit(text.charAt(index + 1)) &&
        UrlQueryUtil.isHexDigit(text.charAt(index + 2))) {
        const bytes: Array<number> = [];
        while (index + 2 < text.length && text.charAt(index) === '%' &&
          UrlQueryUtil.isHexDigit(text.charAt(index + 1)) &&
          UrlQueryUtil.isHexDigit(text.charAt(index + 2))) {
          const high: number = UrlQueryUtil.hexValue(text.charAt(index + 1));
          const low: number = UrlQueryUtil.hexValue(text.charAt(index + 2));
          bytes.push(high * 16 + low);
          index += 3;
        }
        result += UrlQueryUtil.decodeUtf8(bytes);
        continue;
      }
      result += ch;
      index++;
    }
    return result;
  }

  /**
   * 把文本编码为可安全放入查询串的形式。
   *
   * 只保留非保留字符，其余按 UTF-8 百分号编码。spaceAsPlus 为 true 时空格编码为 '+'。
   *
   * @param text 原始文本
   * @param spaceAsPlus 是否把空格编码为 '+'，默认 false
   * @return string 编码后的文本
   */
  public static encodeComponent(text: string, spaceAsPlus: boolean = false): string {
    let result: string = '';
    let index: number = 0;
    while (index < text.length) {
      let code: number = text.charCodeAt(index);
      if (code >= 0xD800 && code <= 0xDBFF && index + 1 < text.length) {
        const next: number = text.charCodeAt(index + 1);
        if (next >= 0xDC00 && next <= 0xDFFF) {
          code = 0x10000 + ((code - 0xD800) << 10) + (next - 0xDC00);
          index++;
        }
      }
      if (UrlQueryUtil.isUnreserved(code)) {
        result += String.fromCharCode(code);
      } else if (spaceAsPlus && code === 0x20) {
        result += '+';
      } else {
        result += UrlQueryUtil.encodeCodePoint(code);
      }
      index++;
    }
    return result;
  }

  /**
   * 把键值项数组序列化为查询串（不含开头的 '?'）。
   *
   * 值即使为空也会输出 "key="，以便往返解析保持一致。
   *
   * @param items 键值项数组
   * @param spaceAsPlus 空格是否编码为 '+'，默认 false
   * @return string 查询串
   */
  public static stringify(items: Array<QueryItem>, spaceAsPlus: boolean = false): string {
    const parts: Array<string> = [];
    for (let index = 0; index < items.length; index++) {
      const item: QueryItem = items[index];
      parts.push(UrlQueryUtil.encodeComponent(item.key, spaceAsPlus) + '=' +
        UrlQueryUtil.encodeComponent(item.value, spaceAsPlus));
    }
    return parts.join('&');
  }

  /**
   * 读取指定键的第一个值，不存在时返回 defaultValue。
   *
   * @param query 查询串
   * @param key 键名（已解码形式）
   * @param defaultValue 默认值
   * @return string 键对应的值
   */
  public static getValue(query: string, key: string, defaultValue: string = ''): string {
    const items: Array<QueryItem> = UrlQueryUtil.parseQuery(query);
    for (let index = 0; index < items.length; index++) {
      if (items[index].key === key) {
        return items[index].value;
      }
    }
    return defaultValue;
  }

  /**
   * 读取指定键的所有值（按出现顺序）。
   *
   * @param query 查询串
   * @param key 键名（已解码形式）
   * @return Array<string> 值列表
   */
  public static getValues(query: string, key: string): Array<string> {
    const result: Array<string> = [];
    const items: Array<QueryItem> = UrlQueryUtil.parseQuery(query);
    for (let index = 0; index < items.length; index++) {
      if (items[index].key === key) {
        result.push(items[index].value);
      }
    }
    return result;
  }

  /**
   * 判断查询串中是否存在指定键。
   *
   * @param query 查询串
   * @param key 键名（已解码形式）
   * @return boolean true 表示存在
   */
  public static hasKey(query: string, key: string): boolean {
    const items: Array<QueryItem> = UrlQueryUtil.parseQuery(query);
    for (let index = 0; index < items.length; index++) {
      if (items[index].key === key) {
        return true;
      }
    }
    return false;
  }

  /**
   * 设置键的值：移除该键已有的所有项，再把新项追加到末尾。
   *
   * @param query 原查询串
   * @param key 键名
   * @param value 值
   * @return string 新的查询串
   */
  public static setValue(query: string, key: string, value: string): string {
    const items: Array<QueryItem> = UrlQueryUtil.parseQuery(query);
    const kept: Array<QueryItem> = [];
    for (let index = 0; index < items.length; index++) {
      if (items[index].key !== key) {
        kept.push(items[index]);
      }
    }
    kept.push(new QueryItem(key, value));
    return UrlQueryUtil.stringify(kept);
  }

  /**
   * 删除指定键的所有项。
   *
   * @param query 原查询串
   * @param key 键名
   * @return string 新的查询串
   */
  public static removeKey(query: string, key: string): string {
    const items: Array<QueryItem> = UrlQueryUtil.parseQuery(query);
    const kept: Array<QueryItem> = [];
    for (let index = 0; index < items.length; index++) {
      if (items[index].key !== key) {
        kept.push(items[index]);
      }
    }
    return UrlQueryUtil.stringify(kept);
  }

  /**
   * 追加一个键值项（保留已有同名项）。
   *
   * @param query 原查询串
   * @param key 键名
   * @param value 值
   * @return string 新的查询串
   */
  public static addValue(query: string, key: string, value: string): string {
    const items: Array<QueryItem> = UrlQueryUtil.parseQuery(query);
    items.push(new QueryItem(key, value));
    return UrlQueryUtil.stringify(items);
  }

  /**
   * 把查询串追加到 URL 上，自动处理 '?'、'&' 与 '#fragment'。
   *
   * @param url 原 URL
   * @param query 要追加的查询串（不含 '?'，可以为空）
   * @return string 拼接后的 URL
   */
  public static appendQuery(url: string, query: string): string {
    if (query.length === 0) {
      return url;
    }
    const hashIndex: number = url.indexOf('#');
    let base: string = url;
    let fragment: string = '';
    if (hashIndex >= 0) {
      base = url.substring(0, hashIndex);
      fragment = url.substring(hashIndex);
    }
    const questionIndex: number = base.indexOf('?');
    if (questionIndex < 0) {
      return base + '?' + query + fragment;
    }
    const lastChar: string = base.charAt(base.length - 1);
    if (lastChar === '?' || lastChar === '&') {
      return base + query + fragment;
    }
    return base + '&' + query + fragment;
  }

  /**
   * 取出 URL 中的查询串部分（不含 '?'，不含 '#fragment'）。
   *
   * @param url URL
   * @return string 查询串，没有查询部分时返回空字符串
   */
  public static getQueryPart(url: string): string {
    const questionIndex: number = url.indexOf('?');
    if (questionIndex < 0) {
      return '';
    }
    let end: number = url.indexOf('#', questionIndex);
    if (end < 0) {
      end = url.length;
    }
    return url.substring(questionIndex + 1, end);
  }

  /**
   * 取出 URL 中查询串与片段之前的基础部分。
   *
   * @param url URL
   * @return string 不含 '?query' 与 '#fragment' 的基础部分
   */
  public static getBasePart(url: string): string {
    let cut: number = url.indexOf('?');
    const hashIndex: number = url.indexOf('#');
    if (hashIndex >= 0 && (cut < 0 || hashIndex < cut)) {
      cut = hashIndex;
    }
    if (cut < 0) {
      cut = url.length;
    }
    return url.substring(0, cut);
  }

  /**
   * 把 %XX 字节序列按 UTF-8 解码为字符串。
   *
   * 非法序列输出 '\uFFFD'。长度为 1~4 的合法 UTF-8 序列会被正确还原。
   *
   * @param bytes 字节数组
   * @return string 解码结果
   */
  private static decodeUtf8(bytes: Array<number>): string {
    let result: string = '';
    let index: number = 0;
    while (index < bytes.length) {
      const first: number = bytes[index];
      if (first < 0x80) {
        result += String.fromCharCode(first);
        index++;
        continue;
      }
      const needed: number = UrlQueryUtil.utf8PrefixLength(first);
      if (needed < 0) {
        result += String.fromCharCode(0xFFFD);
        index++;
        continue;
      }
      const codePoint: number = UrlQueryUtil.utf8CodePoint(bytes, index, needed);
      if (codePoint < 0) {
        result += String.fromCharCode(0xFFFD);
        index++;
        continue;
      }
      result += String.fromCodePoint(codePoint);
      index += needed + 1;
    }
    return result;
  }

  /**
   * 返回 UTF-8 首字节对应的后续字节数量，非法首字节返回 -1。
   *
   * @param first 首字节
   * @return number 后续字节数量，非法首字节返回 -1
   */
  private static utf8PrefixLength(first: number): number {
    if (first >= 0xC2 && first <= 0xDF) {
      return 1;
    }
    if (first >= 0xE0 && first <= 0xEF) {
      return 2;
    }
    if (first >= 0xF0 && first <= 0xF4) {
      return 3;
    }
    return -1;
  }

  /**
   * 从字节数组读取完整 UTF-8 序列并计算码点，非法序列返回 -1。
   *
   * @param bytes 字节数组
   * @param index 首字节下标
   * @param needed 后续字节数量
   * @return number 码点，非法序列返回 -1
   */
  private static utf8CodePoint(bytes: Array<number>, index: number, needed: number): number {
    if (index + needed >= bytes.length) {
      return -1;
    }
    let codePoint: number = 0;
    let minCodePoint: number = 0;
    if (needed === 1) {
      codePoint = bytes[index] & 0x1F;
      minCodePoint = 0x80;
    } else if (needed === 2) {
      codePoint = bytes[index] & 0x0F;
      minCodePoint = 0x800;
    } else {
      codePoint = bytes[index] & 0x07;
      minCodePoint = 0x10000;
    }
    for (let offset = 1; offset <= needed; offset++) {
      const next: number = bytes[index + offset];
      if ((next & 0xC0) !== 0x80) {
        return -1;
      }
      codePoint = (codePoint << 6) | (next & 0x3F);
    }
    if (codePoint < minCodePoint || codePoint > 0x10FFFF ||
      (codePoint >= 0xD800 && codePoint <= 0xDFFF)) {
      return -1;
    }
    return codePoint;
  }

  /**
   * 把码点按 UTF-8 编码为 %XX 序列。
   *
   * @param code 码点
   * @return string 百分号编码结果
   */
  private static encodeCodePoint(code: number): string {
    if (code < 0x80) {
      return '%' + UrlQueryUtil.hex2(code);
    }
    if (code < 0x800) {
      return '%' + UrlQueryUtil.hex2(0xC0 | (code >> 6)) +
        '%' + UrlQueryUtil.hex2(0x80 | (code & 0x3F));
    }
    if (code < 0x10000) {
      return '%' + UrlQueryUtil.hex2(0xE0 | (code >> 12)) +
        '%' + UrlQueryUtil.hex2(0x80 | ((code >> 6) & 0x3F)) +
        '%' + UrlQueryUtil.hex2(0x80 | (code & 0x3F));
    }
    return '%' + UrlQueryUtil.hex2(0xF0 | (code >> 18)) +
      '%' + UrlQueryUtil.hex2(0x80 | ((code >> 12) & 0x3F)) +
      '%' + UrlQueryUtil.hex2(0x80 | ((code >> 6) & 0x3F)) +
      '%' + UrlQueryUtil.hex2(0x80 | (code & 0x3F));
  }

  /**
   * 判断码点是否为非保留字符。
   *
   * @param code 码点
   * @return boolean true 表示无需编码
   */
  private static isUnreserved(code: number): boolean {
    if (code >= 0x30 && code <= 0x39) {
      return true;
    }
    if (code >= 0x41 && code <= 0x5A) {
      return true;
    }
    if (code >= 0x61 && code <= 0x7A) {
      return true;
    }
    return code === 0x2D || code === 0x5F || code === 0x2E || code === 0x7E;
  }

  /**
   * 把字节格式化为两位大写十六进制。
   *
   * @param value 字节值
   * @return string 两位十六进制文本
   */
  private static hex2(value: number): string {
    const digits: string = '0123456789ABCDEF';
    return digits.charAt((value >> 4) & 0x0F) + digits.charAt(value & 0x0F);
  }

  /**
   * 判断字符是否为十六进制数字。
   *
   * @param ch 单个字符
   * @return boolean true 表示是十六进制数字
   */
  private static isHexDigit(ch: string): boolean {
    const code: number = ch.charCodeAt(0);
    return (code >= 0x30 && code <= 0x39) || (code >= 0x41 && code <= 0x46) ||
      (code >= 0x61 && code <= 0x66);
  }

  /**
   * 把单个十六进制字符转换为数值。
   *
   * @param ch 十六进制字符
   * @return number 对应的数值
   */
  private static hexValue(ch: string): number {
    const code: number = ch.charCodeAt(0);
    if (code >= 0x30 && code <= 0x39) {
      return code - 0x30;
    }
    if (code >= 0x41 && code <= 0x46) {
      return code - 0x41 + 10;
    }
    return code - 0x61 + 10;
  }
}
