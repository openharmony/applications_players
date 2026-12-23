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
 * 纯数值的文件大小 / 码率格式化与解析工具类（仅用于测试辅助）。
 *
 * 不依赖系统能力，不读写文件。约定如下：
 * 1. "Size" 系列默认按 1024 进制并使用 KB/MB/GB/TB/PB 标签；
 *    "Iec" 系列按 1024 进制并使用 KiB/MiB/GiB/TiB/PiB 标签；
 *    "Si" 系列按 1000 进制并使用 KB/MB/GB/TB/PB 标签。
 * 2. 解析失败统一返回 -1，不抛出异常。
 * 3. 负数在格式化时保留负号；非有限值在格式化时按 0 处理。
 */
export class SizeUtil {
  private static readonly INVALID: number = -1;
  private static readonly MAX_SAFE_INTEGER: number = 9007199254740991;
  private static readonly BINARY_BASE: number = 1024;
  private static readonly DECIMAL_BASE: number = 1000;
  private static readonly BITS_PER_BYTE: number = 8;
  private static readonly MAX_DECIMALS: number = 6;
  private static readonly DEFAULT_DECIMALS: number = 2;
  private static readonly BINARY_UNITS: Array<string> = ['B', 'KB', 'MB', 'GB', 'TB', 'PB'];
  private static readonly IEC_UNITS: Array<string> = ['B', 'KiB', 'MiB', 'GiB', 'TiB', 'PiB'];
  private static readonly BITRATE_UNITS: Array<string> = ['bps', 'kbps', 'Mbps', 'Gbps', 'Tbps'];

  /**
   * 按 1024 进制格式化字节数为 "1.5 KB" 之类的文本。
   *
   * 单位标签为 B/KB/MB/GB/TB/PB；不足 1 KB 时只显示整数 B。
   * 小数部分最多保留 decimals 位（0 到 6，默认 2），并去掉末尾多余的 0。
   *
   * @param bytes 字节数
   * @param decimals 最多保留的小数位数，默认 2
   * @return string 格式化后的大小
   */
  public static formatSize(bytes: number, decimals: number = SizeUtil.DEFAULT_DECIMALS): string {
    return SizeUtil.scale(bytes, SizeUtil.BINARY_BASE, SizeUtil.BINARY_UNITS, decimals);
  }

  /**
   * 按 1000 进制格式化字节数为 "1.5 KB" 之类的文本。
   *
   * 单位标签为 B/KB/MB/GB/TB/PB；其余规则同 formatSize。
   *
   * @param bytes 字节数
   * @param decimals 最多保留的小数位数，默认 2
   * @return string 格式化后的大小
   */
  public static formatSiSize(bytes: number, decimals: number = SizeUtil.DEFAULT_DECIMALS): string {
    return SizeUtil.scale(bytes, SizeUtil.DECIMAL_BASE, SizeUtil.BINARY_UNITS, decimals);
  }

  /**
   * 按 1024 进制与 IEC 单位标签格式化字节数，例如 "1.5 KiB"。
   *
   * 单位标签为 B/KiB/MiB/GiB/TiB/PiB；其余规则同 formatSize。
   *
   * @param bytes 字节数
   * @param decimals 最多保留的小数位数，默认 2
   * @return string 格式化后的大小
   */
  public static formatIecSize(bytes: number, decimals: number = SizeUtil.DEFAULT_DECIMALS): string {
    return SizeUtil.scale(bytes, SizeUtil.BINARY_BASE, SizeUtil.IEC_UNITS, decimals);
  }

  /**
   * 把字节每秒的速率格式化为码率文本，例如 "128 kbps"。
   *
   * 先换算为 bit/s（乘以 8），再按 1000 进制选择 bps/kbps/Mbps/Gbps/Tbps。
   *
   * @param bytesPerSecond 每秒字节数
   * @param decimals 最多保留的小数位数，默认 2
   * @return string 格式化后的码率
   */
  public static formatBitrate(bytesPerSecond: number, decimals: number = SizeUtil.DEFAULT_DECIMALS): string {
    if (!Number.isFinite(bytesPerSecond)) {
      return '0 ' + SizeUtil.BITRATE_UNITS[0];
    }
    const bitsPerSecond: number = bytesPerSecond * SizeUtil.BITS_PER_BYTE;
    return SizeUtil.scale(bitsPerSecond, SizeUtil.DECIMAL_BASE, SizeUtil.BITRATE_UNITS, decimals);
  }

  /**
   * 解析带单位的大小文本为字节数（1024 进制）。
   *
   * 支持 B/byte/bytes、KB/KiB/K、MB/MiB/M、GB/GiB/G、TB/TiB/T、PB/PiB/P（不区分大小写），
   * 允许数字与单位之间有空格，允许逗号按三位分组。没有单位时按字节处理。
   * 空串、负数、非法分组、未知单位或溢出时返回 -1。
   *
   * @param text 大小文本
   * @return number 字节数，失败返回 -1
   */
  public static parseSize(text: string): number {
    return SizeUtil.parseWithBase(text, SizeUtil.BINARY_BASE, true);
  }

  /**
   * 解析带单位的大小文本为字节数（1000 进制）。
   *
   * 与 parseSize 的区别是拒绝 KiB/MiB/GiB/TiB/PiB 标签并使用 1000 进制倍率。
   *
   * @param text 大小文本
   * @return number 字节数，失败返回 -1
   */
  public static parseSiSize(text: string): number {
    return SizeUtil.parseWithBase(text, SizeUtil.DECIMAL_BASE, false);
  }

  /**
   * 判断字节数是否为合法大小（有限且非负）。
   *
   * @param bytes 字节数
   * @return boolean true 表示合法
   */
  public static isValidSize(bytes: number): boolean {
    return Number.isFinite(bytes) && bytes >= 0;
  }

  /**
   * 累加一组大小（字节），忽略负数与非有限值。
   *
   * @param sizes 大小数组
   * @return number 总字节数
   */
  public static sumSizes(sizes: Array<number>): number {
    let total: number = 0;
    for (let index = 0; index < sizes.length; index++) {
      const value: number = sizes[index];
      if (Number.isFinite(value) && value > 0) {
        total += value;
      }
    }
    return total;
  }

  /**
   * 把数值按指定进制缩放到合适单位并格式化。
   *
   * @param value 原始数值
   * @param base 进制（1000 或 1024）
   * @param units 单位标签数组
   * @param decimals 最多保留的小数位数
   * @return string 格式化结果
   */
  private static scale(value: number, base: number, units: Array<string>, decimals: number): string {
    if (!Number.isFinite(value)) {
      return '0 ' + units[0];
    }
    const isNegative: boolean = value < 0;
    let amount: number = isNegative ? -value : value;
    let unitIndex: number = 0;
    while (amount >= base && unitIndex < units.length - 1) {
      amount = amount / base;
      unitIndex++;
    }
    let digits: number = Math.floor(decimals);
    if (!Number.isFinite(digits)) {
      digits = SizeUtil.DEFAULT_DECIMALS;
    }
    if (digits < 0) {
      digits = 0;
    }
    if (digits > SizeUtil.MAX_DECIMALS) {
      digits = SizeUtil.MAX_DECIMALS;
    }
    let text: string;
    if (unitIndex === 0) {
      text = Math.round(amount).toString();
    } else {
      text = SizeUtil.stripTrailingZeros(amount.toFixed(digits));
      if (unitIndex < units.length - 1 && Number(text) >= base) {
        amount = amount / base;
        unitIndex++;
        text = SizeUtil.stripTrailingZeros(amount.toFixed(digits));
      }
    }
    const sign: string = isNegative ? '-' : '';
    return sign + text + ' ' + units[unitIndex];
  }

  /**
   * 去掉小数文本末尾多余的 0 与小数点。
   *
   * 例如 "1.500" -> "1.5"，"2.00" -> "2"。
   *
   * @param text 数字文本
   * @return string 去零后的文本
   */
  private static stripTrailingZeros(text: string): string {
    if (text.indexOf('.') < 0) {
      return text;
    }
    let end: number = text.length;
    while (end > 0 && text.charAt(end - 1) === '0') {
      end--;
    }
    if (end > 0 && text.charAt(end - 1) === '.') {
      end--;
    }
    return text.substring(0, end);
  }

  /**
   * 按指定进制解析大小文本。
   *
   * @param text 大小文本
   * @param base 进制（1000 或 1024）
   * @param allowIec 是否接受 KiB/MiB 等 IEC 单位
   * @return number 字节数，失败返回 -1
   */
  private static parseWithBase(text: string, base: number, allowIec: boolean): number {
    const trimmed: string = text.trim();
    if (trimmed.length === 0) {
      return SizeUtil.INVALID;
    }
    let index: number = 0;
    if (trimmed.charAt(0) === '+') {
      index = 1;
    }
    const numberEnd: number = SizeUtil.scanNumber(trimmed, index);
    if (numberEnd < 0) {
      return SizeUtil.INVALID;
    }
    const numberText: string = SizeUtil.normalizeNumber(trimmed, index, numberEnd);
    if (numberText.length === 0) {
      return SizeUtil.INVALID;
    }
    index = SizeUtil.skipSpaces(trimmed, numberEnd);
    const unit: string = trimmed.substring(index).trim();
    if (SizeUtil.containsSpace(unit)) {
      return SizeUtil.INVALID;
    }
    const power: number = SizeUtil.parseUnitPower(unit, allowIec);
    if (power < 0) {
      return SizeUtil.INVALID;
    }
    const numberValue: number = Number(numberText);
    if (!Number.isFinite(numberValue)) {
      return SizeUtil.INVALID;
    }
    const result: number = numberValue * Math.pow(base, power);
    if (!Number.isFinite(result) || result < 0 || result > SizeUtil.MAX_SAFE_INTEGER) {
      return SizeUtil.INVALID;
    }
    return Math.round(result);
  }

  /**
   * 扫描数字部分，允许数字、逗号与小数点；出现多个小数点返回 -1。
   *
   * @param text 文本
   * @param start 起始下标
   * @return number 数字结束下标，非法结构返回 -1
   */
  private static scanNumber(text: string, start: number): number {
    let index: number = start;
    let dotCount: number = 0;
    while (index < text.length) {
      const ch: string = text.charAt(index);
      if ((ch >= '0' && ch <= '9') || ch === ',') {
        index++;
        continue;
      }
      if (ch === '.') {
        if (dotCount > 0) {
          return -1;
        }
        dotCount++;
        index++;
        continue;
      }
      break;
    }
    return index;
  }

  /**
   * 校验数字文本并去掉合法的千分位逗号，非法文本返回空字符串。
   *
   * @param text 文本
   * @param start 起始下标
   * @param end 结束下标
   * @return string 规范化后的数字文本，非法返回空字符串
   */
  private static normalizeNumber(text: string, start: number, end: number): string {
    if (end <= start) {
      return '';
    }
    const raw: string = text.substring(start, end);
    if (raw.charAt(0) === '.' || raw.charAt(raw.length - 1) === '.') {
      return '';
    }
    if (!SizeUtil.hasDigit(raw)) {
      return '';
    }
    if (raw.indexOf(',') < 0) {
      return raw;
    }
    if (!SizeUtil.isValidGrouping(raw)) {
      return '';
    }
    return SizeUtil.removeCommas(raw);
  }

  /**
   * 判断文本中是否至少包含一位数字。
   *
   * @param text 文本
   * @return boolean true 表示包含数字
   */
  private static hasDigit(text: string): boolean {
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      if (ch >= '0' && ch <= '9') {
        return true;
      }
    }
    return false;
  }

  /**
   * 跳过空白字符，返回新的下标。
   *
   * @param text 文本
   * @param start 起始下标
   * @return number 新的下标
   */
  private static skipSpaces(text: string, start: number): number {
    let index: number = start;
    while (index < text.length && SizeUtil.isSpace(text.charAt(index))) {
      index++;
    }
    return index;
  }

  /**
   * 校验数字文本中的千分位逗号分组是否合法。
   *
   * 逗号只允许出现在整数部分，且首位 1 到 3 位、后续每组 3 位。
   *
   * @param numberText 数字文本（可含逗号与小数点）
   * @return boolean true 表示分组合法
   */
  private static isValidGrouping(numberText: string): boolean {
    const dotIndex: number = numberText.indexOf('.');
    const integerPart: string = dotIndex >= 0 ? numberText.substring(0, dotIndex) : numberText;
    if (dotIndex >= 0 && numberText.substring(dotIndex).indexOf(',') >= 0) {
      return false;
    }
    const groups: Array<string> = integerPart.split(',');
    if (groups.length < 2) {
      return true;
    }
    if (groups[0].length < 1 || groups[0].length > 3) {
      return false;
    }
    for (let index = 1; index < groups.length; index++) {
      if (groups[index].length !== 3) {
        return false;
      }
    }
    return true;
  }

  /**
   * 去掉字符串中的所有逗号。
   *
   * @param text 原字符串
   * @return string 去掉逗号后的字符串
   */
  private static removeCommas(text: string): string {
    let result: string = '';
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      if (ch !== ',') {
        result += ch;
      }
    }
    return result;
  }

  /**
   * 把单位文本转换为数量级（0 到 5），未知单位返回 -1。
   *
   * @param unit 单位文本
   * @param allowIec 是否接受 KiB/MiB 等 IEC 单位
   * @return number 数量级，未知单位返回 -1
   */
  private static parseUnitPower(unit: string, allowIec: boolean): number {
    const key: string = unit.toLowerCase();
    if (key === '' || key === 'b' || key === 'byte' || key === 'bytes') {
      return 0;
    }
    let core: string = key;
    let iec: boolean = false;
    if (key.length >= 2 && key.substring(key.length - 2) === 'ib') {
      iec = true;
      core = key.substring(0, key.length - 2);
    } else if (key.charAt(key.length - 1) === 'b') {
      core = key.substring(0, key.length - 1);
    }
    if (iec && !allowIec) {
      return SizeUtil.INVALID;
    }
    if (core.length !== 1) {
      return SizeUtil.INVALID;
    }
    const position: number = 'kmgtp'.indexOf(core);
    if (position < 0) {
      return SizeUtil.INVALID;
    }
    return position + 1;
  }

  /**
   * 判断字符是否为空白。
   *
   * @param ch 单个字符
   * @return boolean true 表示空白
   */
  private static isSpace(ch: string): boolean {
    return ch === ' ' || ch === '\t' || ch === '\n' || ch === '\r';
  }

  /**
   * 判断字符串中是否包含空白字符。
   *
   * @param text 字符串
   * @return boolean true 表示包含空白
   */
  private static containsSpace(text: string): boolean {
    for (let index = 0; index < text.length; index++) {
      if (SizeUtil.isSpace(text.charAt(index))) {
        return true;
      }
    }
    return false;
  }
}
