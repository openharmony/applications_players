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
 * 纯数字的 32 位位运算工具类（仅用于测试辅助）。
 *
 * 约定如下：
 * 1. 所有位运算按 32 位无符号整数处理，输入先向下取整再截断为 32 位。
 * 2. 位下标范围为 0 到 31，0 表示最低位；越界下标在查询时返回 false，在修改时忽略。
 * 3. 文本形式不支持前导符号，二进制最多 32 位，十六进制最多 8 位。
 */

/**
 * 位标记集合，用于组合多个布尔标记。
 */
export class BitFlags {
  private value: number = 0;

  constructor(value: number = 0) {
    this.value = BitUtil.normalize(value);
  }

  /**
   * 判断指定下标对应的标记是否被设置。
   *
   * @param bit 位下标
   * @return boolean true 表示已设置
   */
  public has(bit: number): boolean {
    return BitUtil.hasBit(this.value, bit);
  }

  /**
   * 设置指定下标的标记。
   *
   * @param bit 位下标
   */
  public set(bit: number): void {
    this.value = BitUtil.setBit(this.value, bit);
  }

  /**
   * 清除指定下标的标记。
   *
   * @param bit 位下标
   */
  public clear(bit: number): void {
    this.value = BitUtil.clearBit(this.value, bit);
  }

  /**
   * 切换指定下标的标记。
   *
   * @param bit 位下标
   */
  public toggle(bit: number): void {
    this.value = BitUtil.toggleBit(this.value, bit);
  }

  /**
   * 清除全部标记。
   */
  public clearAll(): void {
    this.value = 0;
  }

  /**
   * 返回当前的无符号整数值。
   *
   * @return number 0 到 4294967295 的整数
   */
  public getValue(): number {
    return this.value;
  }

  /**
   * 返回已设置标记的数量。
   *
   * @return number 标记数量
   */
  public count(): number {
    return BitUtil.popcount(this.value);
  }

  /**
   * 判断是否没有任何标记。
   *
   * @return boolean true 表示没有标记
   */
  public isEmpty(): boolean {
    return this.value === 0;
  }

  /**
   * 判断两个标记集合是否完全相同。
   *
   * @param other 另一个标记集合
   * @return boolean true 表示相同
   */
  public equals(other: BitFlags): boolean {
    return this.value === other.value;
  }

  /**
   * 按从小到大顺序返回所有已设置的位下标。
   *
   * @return Array<number> 位下标数组
   */
  public toIndices(): Array<number> {
    const result: Array<number> = [];
    for (let bit = 0; bit < 32; bit++) {
      if (BitUtil.hasBit(this.value, bit)) {
        result.push(bit);
      }
    }
    return result;
  }

  /**
   * 与另一个集合做按位或运算。
   *
   * @param other 另一个集合
   */
  public union(other: BitFlags): void {
    this.value = (this.value | other.value) >>> 0;
  }

  /**
   * 与另一个集合做按位与运算。
   *
   * @param other 另一个集合
   */
  public intersect(other: BitFlags): void {
    this.value = (this.value & other.value) >>> 0;
  }

  /**
   * 去除另一个集合中已设置的标记。
   *
   * @param other 另一个集合
   */
  public except(other: BitFlags): void {
    this.value = (this.value & ~other.value) >>> 0;
  }

  /**
   * 返回当前标记集合的二进制文本。
   *
   * @param width 文本宽度，默认 32
   * @return string 二进制文本
   */
  public toBinary(width: number = 32): string {
    return BitUtil.toBinary(this.value, width);
  }

  /**
   * 按位下标数组构造标记集合。
   *
   * @param indices 位下标数组
   * @return BitFlags 新的标记集合
   */
  public static fromIndices(indices: Array<number>): BitFlags {
    const flags: BitFlags = new BitFlags(0);
    for (let index = 0; index < indices.length; index++) {
      flags.set(indices[index]);
    }
    return flags;
  }
}

/**
 * 32 位位运算工具类。
 */
export class BitUtil {
  private static readonly HEX_LOWER: string = '0123456789abcdef';
  private static readonly HEX_UPPER: string = '0123456789ABCDEF';
  private static readonly MAX_UINT32: number = 4294967295;
  private static readonly BIT_COUNT: number = 32;

  /**
   * 把任意数值规范化为 32 位无符号整数。
   *
   * @param value 数值
   * @return number 0 到 4294967295 的整数，非有限数按 0 处理
   */
  public static normalize(value: number): number {
    if (!Number.isFinite(value)) {
      return 0;
    }
    return Math.floor(value) >>> 0;
  }

  /**
   * 判断指定下标对应的位是否为 1。
   *
   * @param value 数值
   * @param index 位下标，0 到 31
   * @return boolean true 表示该位为 1
   */
  public static hasBit(value: number, index: number): boolean {
    if (!BitUtil.isValidIndex(index)) {
      return false;
    }
    return ((BitUtil.normalize(value) >>> index) & 1) === 1;
  }

  /**
   * 把指定下标对应的位置为 1。
   *
   * @param value 数值
   * @param index 位下标，0 到 31
   * @return number 修改后的无符号整数，下标非法时返回原值
   */
  public static setBit(value: number, index: number): number {
    const normalized: number = BitUtil.normalize(value);
    if (!BitUtil.isValidIndex(index)) {
      return normalized;
    }
    return (normalized | (1 << index)) >>> 0;
  }

  /**
   * 把指定下标对应的位清为 0。
   *
   * @param value 数值
   * @param index 位下标，0 到 31
   * @return number 修改后的无符号整数，下标非法时返回原值
   */
  public static clearBit(value: number, index: number): number {
    const normalized: number = BitUtil.normalize(value);
    if (!BitUtil.isValidIndex(index)) {
      return normalized;
    }
    return (normalized & ~(1 << index)) >>> 0;
  }

  /**
   * 反转指定下标对应的位。
   *
   * @param value 数值
   * @param index 位下标，0 到 31
   * @return number 修改后的无符号整数，下标非法时返回原值
   */
  public static toggleBit(value: number, index: number): number {
    const normalized: number = BitUtil.normalize(value);
    if (!BitUtil.isValidIndex(index)) {
      return normalized;
    }
    return (normalized ^ (1 << index)) >>> 0;
  }

  /**
   * 统计二进制中 1 的数量。
   *
   * @param value 数值
   * @return number 1 的个数，0 到 32
   */
  public static popcount(value: number): number {
    let current: number = BitUtil.normalize(value);
    let count: number = 0;
    while (current !== 0) {
      count += current & 1;
      current = current >>> 1;
    }
    return count;
  }

  /**
   * 返回表示该数值所需的二进制位数。
   *
   * @param value 数值
   * @return number 位数，0 返回 0
   */
  public static bitLength(value: number): number {
    let current: number = BitUtil.normalize(value);
    let length: number = 0;
    while (current > 0) {
      length++;
      current = Math.floor(current / 2);
    }
    return length;
  }

  /**
   * 返回最高位的位下标。
   *
   * @param value 数值
   * @return number 位下标，0 返回 -1
   */
  public static highestSetBit(value: number): number {
    return BitUtil.bitLength(value) - 1;
  }

  /**
   * 返回最低位的位下标。
   *
   * @param value 数值
   * @return number 位下标，0 返回 -1
   */
  public static lowestSetBit(value: number): number {
    const normalized: number = BitUtil.normalize(value);
    if (normalized === 0) {
      return -1;
    }
    for (let bit = 0; bit < BitUtil.BIT_COUNT; bit++) {
      if (((normalized >>> bit) & 1) === 1) {
        return bit;
      }
    }
    return -1;
  }

  /**
   * 统计最低位之前连续 0 的数量。
   *
   * @param value 数值
   * @return number 0 的个数，0 返回 32
   */
  public static countTrailingZeros(value: number): number {
    const lowest: number = BitUtil.lowestSetBit(value);
    if (lowest < 0) {
      return BitUtil.BIT_COUNT;
    }
    return lowest;
  }

  /**
   * 统计最高位之前连续 0 的数量。
   *
   * @param value 数值
   * @return number 0 的个数，0 返回 32
   */
  public static countLeadingZeros(value: number): number {
    return BitUtil.BIT_COUNT - BitUtil.bitLength(value);
  }

  /**
   * 返回低位全为 1、其余位为 0 的掩码。
   *
   * @param count 低位的数量，0 到 32
   * @return number 掩码，非法数量返回 0
   */
  public static bitMask(count: number): number {
    if (!Number.isFinite(count) || Math.floor(count) !== count) {
      return 0;
    }
    if (count <= 0 || count > BitUtil.BIT_COUNT) {
      return count === BitUtil.BIT_COUNT ? BitUtil.MAX_UINT32 : 0;
    }
    if (count === BitUtil.BIT_COUNT) {
      return BitUtil.MAX_UINT32;
    }
    return ((1 << count) - 1) >>> 0;
  }

  /**
   * 把 32 位无符号整数循环左移指定位数。
   *
   * @param value 数值
   * @param shift 移动位数，可为负数或超过 32
   * @return number 旋转后的无符号整数
   */
  public static rotateLeft(value: number, shift: number): number {
    const normalized: number = BitUtil.normalize(value);
    const amount: number = BitUtil.modulo32(shift);
    if (amount === 0) {
      return normalized;
    }
    return ((normalized << amount) | (normalized >>> (BitUtil.BIT_COUNT - amount))) >>> 0;
  }

  /**
   * 把 32 位无符号整数循环右移指定位数。
   *
   * @param value 数值
   * @param shift 移动位数，可为负数或超过 32
   * @return number 旋转后的无符号整数
   */
  public static rotateRight(value: number, shift: number): number {
    const normalized: number = BitUtil.normalize(value);
    const amount: number = BitUtil.modulo32(shift);
    if (amount === 0) {
      return normalized;
    }
    return ((normalized >>> amount) | (normalized << (BitUtil.BIT_COUNT - amount))) >>> 0;
  }

  /**
   * 按位反转 32 位无符号整数。
   *
   * @param value 数值
   * @return number 反转后的无符号整数
   */
  public static reverseBits(value: number): number {
    let current: number = BitUtil.normalize(value);
    let result: number = 0;
    for (let bit = 0; bit < BitUtil.BIT_COUNT; bit++) {
      result = (result << 1) | (current & 1);
      current = current >>> 1;
    }
    return result >>> 0;
  }

  /**
   * 返回固定宽度的二进制文本。
   *
   * @param value 数值
   * @param width 文本宽度，1 到 64，非法时使用 32
   * @return string 二进制文本
   */
  public static toBinary(value: number, width: number = BitUtil.BIT_COUNT): string {
    const safeWidth: number = BitUtil.safeWidth(width, BitUtil.BIT_COUNT, 64);
    const normalized: number = BitUtil.normalize(value);
    let result: string = '';
    for (let bit = safeWidth - 1; bit >= 0; bit--) {
      const bitValue: number = bit >= BitUtil.BIT_COUNT ? 0 : ((normalized >>> bit) & 1);
      result += String(bitValue);
    }
    return result;
  }

  /**
   * 解析二进制文本为无符号整数。
   *
   * @param text 二进制文本，可包含空白
   * @return number 无符号整数，空串、超长或含非法字符时返回 NaN
   */
  public static fromBinary(text: string): number {
    const cleaned: string = BitUtil.removeSpaces(text);
    if (cleaned.length === 0 || cleaned.length > BitUtil.BIT_COUNT) {
      return Number.NaN;
    }
    let value: number = 0;
    for (let index = 0; index < cleaned.length; index++) {
      const ch: string = cleaned.charAt(index);
      if (ch !== '0' && ch !== '1') {
        return Number.NaN;
      }
      value = ((value << 1) | (ch === '1' ? 1 : 0)) >>> 0;
    }
    return value;
  }

  /**
   * 返回固定宽度的十六进制文本。
   *
   * @param value 数值
   * @param width 文本宽度，1 到 8，非法时使用 8
   * @param upperCase 是否使用大写字母，默认 false
   * @return string 十六进制文本
   */
  public static toHex(value: number, width: number = 8, upperCase: boolean = false): string {
    const safeWidth: number = BitUtil.safeWidth(width, 8, 8);
    const table: string = upperCase ? BitUtil.HEX_UPPER : BitUtil.HEX_LOWER;
    const normalized: number = BitUtil.normalize(value);
    let result: string = '';
    for (let nibble = safeWidth - 1; nibble >= 0; nibble--) {
      const shift: number = nibble * 4;
      const part: number = shift >= 32 ? 0 : ((normalized >>> shift) & 0x0F);
      result += table.charAt(part);
    }
    return result;
  }

  /**
   * 解析十六进制文本为无符号整数。
   *
   * @param text 十六进制文本，可包含空白与 0x 前缀
   * @return number 无符号整数，空串、超长或含非法字符时返回 NaN
   */
  public static fromHex(text: string): number {
    const cleaned: string = BitUtil.removeSpaces(text);
    const body: string = BitUtil.stripHexPrefix(cleaned);
    if (body.length === 0 || body.length > 8) {
      return Number.NaN;
    }
    let value: number = 0;
    for (let index = 0; index < body.length; index++) {
      const part: number = BitUtil.hexValue(body.charAt(index));
      if (part < 0) {
        return Number.NaN;
      }
      value = ((value << 4) | part) >>> 0;
    }
    return value;
  }

  /**
   * 反转 32 位无符号整数的四个字节顺序。
   *
   * @param value 数值
   * @return number 反转后的无符号整数
   */
  public static swapBytes(value: number): number {
    const normalized: number = BitUtil.normalize(value);
    const first: number = normalized & 0xFF;
    const second: number = (normalized >>> 8) & 0xFF;
    const third: number = (normalized >>> 16) & 0xFF;
    const fourth: number = (normalized >>> 24) & 0xFF;
    return ((first << 24) | (second << 16) | (third << 8) | fourth) >>> 0;
  }

  /**
   * 交换 32 位无符号整数中每两个相邻字节的顺序。
   *
   * @param value 数值
   * @return number 交换后的无符号整数
   */
  public static swap16(value: number): number {
    const normalized: number = BitUtil.normalize(value);
    const first: number = normalized & 0xFF;
    const second: number = (normalized >>> 8) & 0xFF;
    const third: number = (normalized >>> 16) & 0xFF;
    const fourth: number = (normalized >>> 24) & 0xFF;
    return ((third << 24) | (fourth << 16) | (first << 8) | second) >>> 0;
  }

  /**
   * 判断数值是否为 2 的整数次幂。
   *
   * @param value 数值
   * @return boolean true 表示是 2 的整数次幂
   */
  public static isPowerOfTwo(value: number): boolean {
    const normalized: number = BitUtil.normalize(value);
    if (normalized === 0) {
      return false;
    }
    return (normalized & (normalized - 1)) === 0;
  }

  /**
   * 返回不小于该数值的最小 2 的整数次幂。
   *
   * @param value 数值
   * @return number 2 的整数次幂，0 返回 1，超出 32 位范围返回 0
   */
  public static nextPowerOfTwo(value: number): number {
    const normalized: number = BitUtil.normalize(value);
    if (normalized === 0) {
      return 1;
    }
    if (normalized > 0x80000000) {
      return 0;
    }
    let result: number = 1;
    while (result < normalized) {
      result = result * 2;
    }
    return result;
  }

  /**
   * 判断位下标是否合法。
   *
   * @param index 位下标
   * @return boolean true 表示在 0 到 31 范围内
   */
  private static isValidIndex(index: number): boolean {
    return Number.isFinite(index) && Math.floor(index) === index &&
      index >= 0 && index < BitUtil.BIT_COUNT;
  }

  /**
   * 把移动位数规范化为 0 到 31。
   *
   * @param shift 移动位数
   * @return number 0 到 31 的整数，非有限数按 0 处理
   */
  private static modulo32(shift: number): number {
    if (!Number.isFinite(shift)) {
      return 0;
    }
    const value: number = Math.floor(shift) % BitUtil.BIT_COUNT;
    return value < 0 ? value + BitUtil.BIT_COUNT : value;
  }

  /**
   * 计算文本宽度，非法时回退到默认值。
   *
   * @param width 输入宽度
   * @param fallback 默认宽度
   * @param maxWidth 最大宽度
   * @return number 规范化后的宽度
   */
  private static safeWidth(width: number, fallback: number, maxWidth: number): number {
    if (!Number.isFinite(width) || Math.floor(width) !== width) {
      return fallback;
    }
    if (width < 1) {
      return fallback;
    }
    return width > maxWidth ? maxWidth : width;
  }

  /**
   * 去掉文本中的空白字符。
   *
   * @param text 原始文本
   * @return string 去掉空白后的文本
   */
  private static removeSpaces(text: string): string {
    let result: string = '';
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      const code: number = ch.charCodeAt(0);
      if (code > 0x20) {
        result += ch;
      }
    }
    return result;
  }

  /**
   * 去掉十六进制文本开头的 0x 或 0X 前缀。
   *
   * @param text 已去空白的文本
   * @return string 去前缀后的文本
   */
  private static stripHexPrefix(text: string): string {
    if (text.length >= 2 && text.charAt(0) === '0' &&
      (text.charAt(1) === 'x' || text.charAt(1) === 'X')) {
      return text.substring(2);
    }
    return text;
  }

  /**
   * 把十六进制字符映射为 0 到 15 的值。
   *
   * @param ch 单个字符
   * @return number 字符值，非法字符返回 -1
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
}
