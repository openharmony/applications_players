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
 * 纯字符串与字节数组的编解码工具类（仅用于测试辅助）。
 *
 * 约定如下：
 * 1. UTF-8、Base64、Base64Url 与十六进制均为无依赖实现，不抛出异常。
 * 2. 字节输入按低 8 位处理，越界位置按 0 处理。
 * 3. Base64 解码忽略空白字符；非法字符、错误填充或长度为 4k+1 时返回 null。
 * 4. Base64Url 使用 '-' 与 '_' 替代 '+' 与 '/'，默认保留 '=' 填充。
 */

/**
 * 一次 UTF-8 码点读取的结果。
 */
class CodePoint {
  public value: number = 0;
  public nextIndex: number = 0;

  constructor(value: number, nextIndex: number) {
    this.value = value;
    this.nextIndex = nextIndex;
  }
}

/**
 * 编解码工具类。
 */
export class CodecUtil {
  private static readonly BASE64_STANDARD: string =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';
  private static readonly BASE64_URL: string =
    'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
  private static readonly HEX_LOWER: string = '0123456789abcdef';
  private static readonly HEX_UPPER: string = '0123456789ABCDEF';
  private static readonly PADDING_CODE: number = -2;
  private static readonly INVALID_CODE: number = -1;
  private static readonly DEFAULT_LINE_LENGTH: number = 76;
  private static readonly BYTE_MASK: number = 0xFF;

  /**
   * 把字符串编码为 UTF-8 字节数组。
   *
   * 成对的代理项按完整码点编码，孤立的代理项替换为 U+FFFD。
   *
   * @param text 待编码文本
   * @return Array<number> UTF-8 字节数组
   */
  public static encodeUtf8(text: string): Array<number> {
    const bytes: Array<number> = [];
    let index: number = 0;
    while (index < text.length) {
      const point: CodePoint = CodecUtil.readCodePoint(text, index);
      CodecUtil.appendCodePoint(bytes, point.value);
      index = point.nextIndex;
    }
    return bytes;
  }

  /**
   * 把 UTF-8 字节数组解码为字符串。
   *
   * 非法字节或截断的多字节序列输出 U+FFFD，并且只前进一个字节。
   *
   * @param bytes UTF-8 字节数组
   * @return string 解码后的文本
   */
  public static decodeUtf8(bytes: Array<number>): string {
    let result: string = '';
    let index: number = 0;
    while (index < bytes.length) {
      const first: number = CodecUtil.byteAt(bytes, index);
      if (first < 0x80) {
        result += String.fromCharCode(first);
        index++;
        continue;
      }
      const needed: number = CodecUtil.utf8PrefixLength(first);
      if (needed < 0) {
        result += String.fromCharCode(0xFFFD);
        index++;
        continue;
      }
      const codePoint: number = CodecUtil.utf8CodePoint(bytes, index, needed);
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
   * 把字节数组编码为标准 Base64 文本。
   *
   * @param bytes 字节数组
   * @return string 标准 Base64 文本，带 '=' 填充
   */
  public static encodeBase64(bytes: Array<number>): string {
    return CodecUtil.encodeBase64With(bytes, false, true);
  }

  /**
   * 把字节数组编码为 Base64Url 文本。
   *
   * @param bytes 字节数组
   * @param padding 是否保留 '=' 填充，默认 true
   * @return string Base64Url 文本
   */
  public static encodeBase64Url(bytes: Array<number>, padding: boolean = true): string {
    return CodecUtil.encodeBase64With(bytes, true, padding);
  }

  /**
   * 解码标准 Base64 文本。
   *
   * @param text Base64 文本，可包含空白、换行与填充
   * @return Array<number> | null 字节数组，非法输入返回 null
   */
  public static decodeBase64(text: string): Array<number> | null {
    return CodecUtil.decodeBase64With(text, false);
  }

  /**
   * 解码 Base64Url 文本。
   *
   * @param text Base64Url 文本，可包含空白与可选填充
   * @return Array<number> | null 字节数组，非法输入返回 null
   */
  public static decodeBase64Url(text: string): Array<number> | null {
    return CodecUtil.decodeBase64With(text, true);
  }

  /**
   * 判断文本是否为合法的 Base64 文本。
   *
   * @param text 待检查文本
   * @param urlSafe 是否按 Base64Url 字符集检查，默认 false
   * @return boolean true 表示合法，空文本也视为合法
   */
  public static isBase64(text: string, urlSafe: boolean = false): boolean {
    const cleaned: string = CodecUtil.removeWhitespace(text);
    if (cleaned.length === 0) {
      return true;
    }
    if (cleaned.length % 4 === 1) {
      return false;
    }
    const values: Array<number> = [];
    for (let index = 0; index < cleaned.length; index++) {
      const value: number = CodecUtil.base64Value(cleaned.charAt(index), urlSafe);
      if (value === CodecUtil.INVALID_CODE) {
        return false;
      }
      values.push(value);
    }
    return CodecUtil.validateValues(values);
  }

  /**
   * 把文本按 UTF-8 编码后再做标准 Base64 编码。
   *
   * @param text 待编码文本
   * @return string Base64 文本
   */
  public static encodeText(text: string): string {
    return CodecUtil.encodeBase64(CodecUtil.encodeUtf8(text));
  }

  /**
   * 把标准 Base64 文本解码后再按 UTF-8 解码为字符串。
   *
   * @param text Base64 文本
   * @return string | null 解码后的文本，Base64 非法时返回 null
   */
  public static decodeText(text: string): string | null {
    const bytes: Array<number> | null = CodecUtil.decodeBase64(text);
    if (bytes === null) {
      return null;
    }
    return CodecUtil.decodeUtf8(bytes);
  }

  /**
   * 把文本按 UTF-8 编码后再做 Base64Url 编码。
   *
   * @param text 待编码文本
   * @param padding 是否保留 '=' 填充，默认 true
   * @return string Base64Url 文本
   */
  public static encodeTextUrl(text: string, padding: boolean = true): string {
    return CodecUtil.encodeBase64Url(CodecUtil.encodeUtf8(text), padding);
  }

  /**
   * 把 Base64Url 文本解码后再按 UTF-8 解码为字符串。
   *
   * @param text Base64Url 文本
   * @return string | null 解码后的文本，Base64Url 非法时返回 null
   */
  public static decodeTextUrl(text: string): string | null {
    const bytes: Array<number> | null = CodecUtil.decodeBase64Url(text);
    if (bytes === null) {
      return null;
    }
    return CodecUtil.decodeUtf8(bytes);
  }

  /**
   * 把字节数组编码为十六进制文本。
   *
   * @param bytes 字节数组
   * @param upperCase 是否使用大写字母，默认 false
   * @return string 十六进制文本
   */
  public static encodeHex(bytes: Array<number>, upperCase: boolean = false): string {
    const table: string = upperCase ? CodecUtil.HEX_UPPER : CodecUtil.HEX_LOWER;
    let result: string = '';
    for (let index = 0; index < bytes.length; index++) {
      const value: number = CodecUtil.byteAt(bytes, index);
      result += table.charAt((value >> 4) & 0x0F) + table.charAt(value & 0x0F);
    }
    return result;
  }

  /**
   * 解码十六进制文本。
   *
   * @param text 十六进制文本，可包含空白字符
   * @return Array<number> | null 字节数组，奇数长度或含非法字符时返回 null
   */
  public static decodeHex(text: string): Array<number> | null {
    const cleaned: string = CodecUtil.removeWhitespace(text);
    if (cleaned.length === 0) {
      return [];
    }
    if (cleaned.length % 2 !== 0) {
      return null;
    }
    const bytes: Array<number> = [];
    for (let index = 0; index < cleaned.length; index += 2) {
      const high: number = CodecUtil.hexValue(cleaned.charAt(index));
      const low: number = CodecUtil.hexValue(cleaned.charAt(index + 1));
      if (high < 0 || low < 0) {
        return null;
      }
      bytes.push((high << 4) | low);
    }
    return bytes;
  }

  /**
   * 判断文本是否为合法的十六进制文本。
   *
   * @param text 待检查文本，可包含空白字符
   * @return boolean true 表示非空、偶数长度且全部为十六进制数字
   */
  public static isHex(text: string): boolean {
    const cleaned: string = CodecUtil.removeWhitespace(text);
    if (cleaned.length === 0 || cleaned.length % 2 !== 0) {
      return false;
    }
    for (let index = 0; index < cleaned.length; index++) {
      if (CodecUtil.hexValue(cleaned.charAt(index)) < 0) {
        return false;
      }
    }
    return true;
  }

  /**
   * 把字节数组格式化为用分隔符连接的十六进制文本。
   *
   * @param bytes 字节数组
   * @param separator 分隔符，默认一个空格
   * @return string 格式化后的文本，空数组返回空串
   */
  public static formatHexBytes(bytes: Array<number>, separator: string = ' '): string {
    let result: string = '';
    for (let index = 0; index < bytes.length; index++) {
      if (index > 0) {
        result += separator;
      }
      result += CodecUtil.encodeHex([bytes[index]]);
    }
    return result;
  }

  /**
   * 把字节数组编码为按行折行的 Base64 文本。
   *
   * @param bytes 字节数组
   * @param lineLength 每行字符数，小于 4 或非法时使用 76
   * @return string 折行后的 Base64 文本，行间用换行符分隔
   */
  public static encodeBase64Lines(bytes: Array<number>, lineLength: number = 76): string {
    const safeLength: number = Number.isFinite(lineLength) && lineLength >= 4 ?
      Math.floor(lineLength) : CodecUtil.DEFAULT_LINE_LENGTH;
    const encoded: string = CodecUtil.encodeBase64(bytes);
    if (encoded.length === 0) {
      return '';
    }
    const lines: Array<string> = [];
    for (let start = 0; start < encoded.length; start += safeLength) {
      lines.push(encoded.substring(start, start + safeLength));
    }
    return lines.join('\n');
  }

  /**
   * 判断两个字节数组内容是否相同。
   *
   * @param left 字节数组
   * @param right 字节数组
   * @return boolean true 表示长度与每个字节都相同
   */
  public static equalsBytes(left: Array<number>, right: Array<number>): boolean {
    if (left.length !== right.length) {
      return false;
    }
    for (let index = 0; index < left.length; index++) {
      if (CodecUtil.byteAt(left, index) !== CodecUtil.byteAt(right, index)) {
        return false;
      }
    }
    return true;
  }

  /**
   * 读取一个字符位置的完整码点。
   *
   * @param text 文本
   * @param index 字符下标
   * @return CodePoint 码点与下一个下标
   */
  private static readCodePoint(text: string, index: number): CodePoint {
    const first: number = text.charCodeAt(index);
    if (first >= 0xD800 && first <= 0xDBFF && index + 1 < text.length) {
      const second: number = text.charCodeAt(index + 1);
      if (second >= 0xDC00 && second <= 0xDFFF) {
        const combined: number = 0x10000 + ((first - 0xD800) << 10) + (second - 0xDC00);
        return new CodePoint(combined, index + 2);
      }
    }
    if (first >= 0xD800 && first <= 0xDFFF) {
      return new CodePoint(0xFFFD, index + 1);
    }
    return new CodePoint(first, index + 1);
  }

  /**
   * 把单个码点按 UTF-8 编码追加到字节数组。
   *
   * @param bytes 目标字节数组
   * @param codePoint 码点
   */
  private static appendCodePoint(bytes: Array<number>, codePoint: number): void {
    if (codePoint >= 0x10000) {
      bytes.push(0xF0 | ((codePoint >> 18) & 0x07));
      bytes.push(0x80 | ((codePoint >> 12) & 0x3F));
      bytes.push(0x80 | ((codePoint >> 6) & 0x3F));
      bytes.push(0x80 | (codePoint & 0x3F));
      return;
    }
    if (codePoint >= 0x800) {
      bytes.push(0xE0 | ((codePoint >> 12) & 0x0F));
      bytes.push(0x80 | ((codePoint >> 6) & 0x3F));
      bytes.push(0x80 | (codePoint & 0x3F));
      return;
    }
    if (codePoint >= 0x80) {
      bytes.push(0xC0 | ((codePoint >> 6) & 0x1F));
      bytes.push(0x80 | (codePoint & 0x3F));
      return;
    }
    bytes.push(codePoint & 0x7F);
  }

  /**
   * 返回 UTF-8 首字节对应的后续字节数量，非法首字节返回 -1。
   *
   * @param first 首字节
   * @return number 后续字节数量，非法时返回 -1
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
   * 从字节数组读取完整 UTF-8 序列并计算码点。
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
      codePoint = CodecUtil.byteAt(bytes, index) & 0x1F;
      minCodePoint = 0x80;
    } else if (needed === 2) {
      codePoint = CodecUtil.byteAt(bytes, index) & 0x0F;
      minCodePoint = 0x800;
    } else {
      codePoint = CodecUtil.byteAt(bytes, index) & 0x07;
      minCodePoint = 0x10000;
    }
    for (let offset = 1; offset <= needed; offset++) {
      const next: number = CodecUtil.byteAt(bytes, index + offset);
      if ((next & 0xC0) !== 0x80) {
        return -1;
      }
      codePoint = (codePoint << 6) | (next & 0x3F);
    }
    if (codePoint < minCodePoint || codePoint > 0x10FFFF) {
      return -1;
    }
    if (codePoint >= 0xD800 && codePoint <= 0xDFFF) {
      return -1;
    }
    return codePoint;
  }

  /**
   * 按指定字符集与填充策略编码 Base64。
   *
   * @param bytes 字节数组
   * @param urlSafe 是否使用 Url 安全字符集
   * @param padding 是否保留 '=' 填充
   * @return string Base64 文本
   */
  private static encodeBase64With(bytes: Array<number>, urlSafe: boolean, padding: boolean): string {
    const alphabet: string = urlSafe ? CodecUtil.BASE64_URL : CodecUtil.BASE64_STANDARD;
    let result: string = '';
    let index: number = 0;
    while (index < bytes.length) {
      const b0: number = CodecUtil.byteAt(bytes, index);
      const b1: number = CodecUtil.byteAt(bytes, index + 1);
      const b2: number = CodecUtil.byteAt(bytes, index + 2);
      result += alphabet.charAt((b0 >> 2) & 0x3F);
      result += alphabet.charAt(((b0 & 0x03) << 4) | ((b1 >> 4) & 0x0F));
      result += index + 1 < bytes.length ?
        alphabet.charAt(((b1 & 0x0F) << 2) | ((b2 >> 6) & 0x03)) : '=';
      result += index + 2 < bytes.length ? alphabet.charAt(b2 & 0x3F) : '=';
      index += 3;
    }
    return padding ? result : CodecUtil.stripPadding(result);
  }

  /**
   * 去掉 Base64 文本末尾的 '=' 填充。
   *
   * @param text Base64 文本
   * @return string 去掉填充后的文本
   */
  private static stripPadding(text: string): string {
    let length: number = text.length;
    while (length > 0 && text.charAt(length - 1) === '=') {
      length--;
    }
    return text.substring(0, length);
  }

  /**
   * 读取指定下标处的字节值。
   *
   * @param bytes 字节数组
   * @param index 下标
   * @return number 0-255 的字节值，越界或非有限数返回 0
   */
  private static byteAt(bytes: Array<number>, index: number): number {
    if (index < 0 || index >= bytes.length) {
      return 0;
    }
    const value: number = bytes[index];
    if (!Number.isFinite(value)) {
      return 0;
    }
    return Math.floor(value) & CodecUtil.BYTE_MASK;
  }

  /**
   * 按字符集解码 Base64。
   *
   * @param text Base64 文本
   * @param urlSafe 是否按 Url 安全字符集解码
   * @return Array<number> | null 字节数组，非法输入返回 null
   */
  private static decodeBase64With(text: string, urlSafe: boolean): Array<number> | null {
    const cleaned: string = CodecUtil.removeWhitespace(text);
    if (cleaned.length === 0) {
      return [];
    }
    if (cleaned.length % 4 === 1) {
      return null;
    }
    const values: Array<number> = [];
    for (let index = 0; index < cleaned.length; index++) {
      const value: number = CodecUtil.base64Value(cleaned.charAt(index), urlSafe);
      if (value === CodecUtil.INVALID_CODE) {
        return null;
      }
      values.push(value);
    }
    if (!CodecUtil.validateValues(values)) {
      return null;
    }
    const output: Array<number> = [];
    for (let start = 0; start < values.length; start += 4) {
      CodecUtil.decodeChunk(values, start, output);
    }
    return output;
  }

  /**
   * 解码一个四字符 Base64 分组并追加到输出数组。
   *
   * @param values 字符值数组
   * @param start 分组起始下标
   * @param output 输出字节数组
   */
  private static decodeChunk(values: Array<number>, start: number, output: Array<number>): void {
    const available: number = Math.min(4, values.length - start);
    const v0: number = CodecUtil.valueOrZero(values, start);
    const v1: number = CodecUtil.valueOrZero(values, start + 1);
    const v2: number = CodecUtil.valueOrZero(values, start + 2);
    const v3: number = CodecUtil.valueOrZero(values, start + 3);
    output.push(((v0 << 2) | (v1 >> 4)) & CodecUtil.BYTE_MASK);
    if (available >= 3 && values[start + 2] !== CodecUtil.PADDING_CODE) {
      output.push(((v1 << 4) | (v2 >> 2)) & CodecUtil.BYTE_MASK);
    }
    if (available >= 4 && values[start + 3] !== CodecUtil.PADDING_CODE) {
      output.push(((v2 << 6) | v3) & CodecUtil.BYTE_MASK);
    }
  }

  /**
   * 读取字符值，越界或填充位置返回 0。
   *
   * @param values 字符值数组
   * @param index 下标
   * @return number 0-63 的值或 0
   */
  private static valueOrZero(values: Array<number>, index: number): number {
    if (index >= values.length) {
      return 0;
    }
    const value: number = values[index];
    return value === CodecUtil.PADDING_CODE ? 0 : value;
  }

  /**
   * 把字符映射为 0-63 的 Base64 值。
   *
   * @param ch 单个字符
   * @param urlSafe 是否按 Url 安全字符集映射
   * @return number 字符值，填充返回 -2，非法字符返回 -1
   */
  private static base64Value(ch: string, urlSafe: boolean): number {
    const code: number = ch.charCodeAt(0);
    if (code >= 65 && code <= 90) {
      return code - 65;
    }
    if (code >= 97 && code <= 122) {
      return code - 71;
    }
    if (code >= 48 && code <= 57) {
      return code + 4;
    }
    if (code === 61) {
      return CodecUtil.PADDING_CODE;
    }
    if (!urlSafe && code === 43) {
      return 62;
    }
    if (!urlSafe && code === 47) {
      return 63;
    }
    if (urlSafe && code === 45) {
      return 62;
    }
    if (urlSafe && code === 95) {
      return 63;
    }
    return CodecUtil.INVALID_CODE;
  }

  /**
   * 校验字符值序列的填充位置与数量。
   *
   * @param values 字符值数组
   * @return boolean true 表示填充合法
   */
  private static validateValues(values: Array<number>): boolean {
    const paddingStart: number = CodecUtil.findPaddingStart(values);
    if (paddingStart < 0) {
      return false;
    }
    if (paddingStart === values.length) {
      return true;
    }
    if (values.length % 4 !== 0 || values.length - paddingStart > 2) {
      return false;
    }
    const position: number = paddingStart % 4;
    return position === 2 || position === 3;
  }

  /**
   * 查找填充起始位置，并校验填充后没有有效字符。
   *
   * @param values 字符值数组
   * @return number 填充起始下标，无填充时为数组长度，非法返回 -1
   */
  private static findPaddingStart(values: Array<number>): number {
    let paddingStart: number = values.length;
    for (let index = 0; index < values.length; index++) {
      const value: number = values[index];
      if (value === CodecUtil.INVALID_CODE) {
        return -1;
      }
      if (value === CodecUtil.PADDING_CODE) {
        if (paddingStart === values.length) {
          paddingStart = index;
        }
        continue;
      }
      if (paddingStart !== values.length) {
        return -1;
      }
    }
    return paddingStart;
  }

  /**
   * 把十六进制字符映射为 0-15 的值。
   *
   * @param ch 单个字符
   * @return number 0-15 的值，非法字符返回 -1
   */
  private static hexValue(ch: string): number {
    const code: number = ch.charCodeAt(0);
    if (code >= 48 && code <= 57) {
      return code - 48;
    }
    if (code >= 97 && code <= 102) {
      return code - 87;
    }
    if (code >= 65 && code <= 70) {
      return code - 55;
    }
    return -1;
  }

  /**
   * 去掉文本中的空白与控制字符。
   *
   * @param text 原始文本
   * @return string 去掉码点不大于 0x20 的字符后的文本
   */
  private static removeWhitespace(text: string): string {
    let result: string = '';
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      if (ch.charCodeAt(0) > 0x20) {
        result += ch;
      }
    }
    return result;
  }
}
