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
 * 自然排序工具类。
 *
 * 自然排序（Natural Sort）会把字符串中的连续数字按数值大小而不是字典序比较，
 * 因此 "track2.mp3" 会排在 "track10.mp3" 之前。该工具只依赖纯字符串运算，
 * 不访问任何系统能力、不修改全局状态，供测试代码复用。
 *
 * 排序规则约定如下：
 * 1. 连续数字段按数值大小比较，数值相等时前导零较少的排在前面。
 * 2. 非数字字符默认按 ASCII 不区分大小写比较（A 与 a 视为相等）。
 * 3. 不区分大小写比较完全相等时，不额外区分大小写，保持原序（稳定排序）。
 * 4. 数字字符与非数字字符直接按字符编码比较，与普通字典序保持一致。
 */
export class NaturalSortUtil {
  private static readonly CODE_ZERO: number = 48;
  private static readonly CODE_NINE: number = 57;
  private static readonly CODE_UPPER_A: number = 65;
  private static readonly CODE_UPPER_Z: number = 90;
  private static readonly CODE_LOWER_A: number = 97;
  private static readonly CODE_LOWER_Z: number = 122;
  private static readonly UPPER_TO_LOWER: number = 32;

  /**
   * 自然比较两个字符串（不区分 ASCII 大小写）。
   *
   * @param left 左操作数
   * @param right 右操作数
   * @return number 小于 0 表示 left 在前，等于 0 表示相等，大于 0 表示 right 在前
   */
  public static compare(left: string, right: string): number {
    return NaturalSortUtil.compareInternal(left, right, true);
  }

  /**
   * 自然比较两个字符串（区分 ASCII 大小写）。
   *
   * 数字段仍然按数值比较，非数字字符按原始字符编码比较。
   *
   * @param left 左操作数
   * @param right 右操作数
   * @return number 比较结果
   */
  public static compareCaseSensitive(left: string, right: string): number {
    return NaturalSortUtil.compareInternal(left, right, false);
  }

  /**
   * 自然比较两个纯数字字符串（允许任意长度，不转换为 Number 以避免溢出）。
   *
   * 规则与前导零处理同数字段比较：先比较有效数字长度，再逐位比较；
   * 数值相等时前导零较少的字符串排在前面。
   *
   * @param left 左数字字符串
   * @param right 右数字字符串
   * @return number 比较结果
   */
  public static compareNumericStrings(left: string, right: string): number {
    return NaturalSortUtil.compareDigitRanges(left, 0, left.length, right, 0, right.length);
  }

  /**
   * 判断 left 是否自然小于 right。
   *
   * @param left 左操作数
   * @param right 右操作数
   * @return boolean true 表示 left 排在 right 之前
   */
  public static isNaturalLess(left: string, right: string): boolean {
    return NaturalSortUtil.compare(left, right) < 0;
  }

  /**
   * 返回按自然顺序排序后的新数组，不修改入参。
   *
   * @param values 待排序字符串集合
   * @return Array<string> 排序后的新数组
   */
  public static sort(values: Array<string>): Array<string> {
    const result: Array<string> = [];
    for (let index = 0; index < values.length; index++) {
      result.push(values[index]);
    }
    NaturalSortUtil.sortInPlace(result);
    return result;
  }

  /**
   * 原地按自然顺序排序字符串数组。
   *
   * 使用带比较器的 Array.prototype.sort，比较结果相等时保持原有相对顺序。
   *
   * @param values 待排序数组
   */
  public static sortInPlace(values: Array<string>): void {
    values.sort((left: string, right: string): number => {
      return NaturalSortUtil.compare(left, right);
    });
  }

  /**
   * 返回按自然顺序排列后的下标数组，不修改入参。
   *
   * 结果用于在不重排原始数据的前提下获取访问顺序；比较结果相等时
   * 按下标从小到大排列，保证输出稳定可预期。
   *
   * @param values 原始字符串集合
   * @return Array<number> 自然顺序下标数组
   */
  public static sortedIndices(values: Array<string>): Array<number> {
    const indices: Array<number> = [];
    for (let index = 0; index < values.length; index++) {
      indices.push(index);
    }
    indices.sort((leftIndex: number, rightIndex: number): number => {
      const result: number = NaturalSortUtil.compare(values[leftIndex], values[rightIndex]);
      if (result !== 0) {
        return result;
      }
      return leftIndex - rightIndex;
    });
    return indices;
  }

  /**
   * 按“主文件名优先、扩展名其次”的规则比较两个文件名。
   *
   * 例如 "track2.mp3" 与 "track10.mp3" 先比较主文件名；主文件名相等时
   * 再比较扩展名。目录分隔符之后的最后一段才被视为文件名。
   *
   * @param left 左文件名（可包含目录）
   * @param right 右文件名（可包含目录）
   * @return number 比较结果
   */
  public static compareFileNames(left: string, right: string): number {
    const leftParts: Array<string> = NaturalSortUtil.splitFileName(left);
    const rightParts: Array<string> = NaturalSortUtil.splitFileName(right);
    const stemResult: number = NaturalSortUtil.compareInternal(leftParts[0], rightParts[0], true);
    if (stemResult !== 0) {
      return stemResult;
    }
    return NaturalSortUtil.compareInternal(leftParts[1], rightParts[1], true);
  }

  /**
   * 自然比较核心实现。
   *
   * @param left 左操作数
   * @param right 右操作数
   * @param ignoreCase 是否忽略 ASCII 大小写
   * @return number 比较结果
   */
  private static compareInternal(left: string, right: string, ignoreCase: boolean): number {
    let leftIndex: number = 0;
    let rightIndex: number = 0;
    while (leftIndex < left.length && rightIndex < right.length) {
      const leftCode: number = left.charCodeAt(leftIndex);
      const rightCode: number = right.charCodeAt(rightIndex);
      const leftIsDigit: boolean = NaturalSortUtil.isDigit(leftCode);
      const rightIsDigit: boolean = NaturalSortUtil.isDigit(rightCode);
      if (leftIsDigit && rightIsDigit) {
        const leftEnd: number = NaturalSortUtil.scanDigitEnd(left, leftIndex);
        const rightEnd: number = NaturalSortUtil.scanDigitEnd(right, rightIndex);
        const digitResult: number = NaturalSortUtil.compareDigitRanges(left, leftIndex, leftEnd,
          right, rightIndex, rightEnd);
        if (digitResult !== 0) {
          return digitResult;
        }
        leftIndex = leftEnd;
        rightIndex = rightEnd;
        continue;
      }
      const charResult: number = NaturalSortUtil.compareChars(leftCode, rightCode, ignoreCase);
      if (charResult !== 0) {
        return charResult;
      }
      leftIndex++;
      rightIndex++;
    }
    if (leftIndex < left.length) {
      return 1;
    }
    if (rightIndex < right.length) {
      return -1;
    }
    return 0;
  }

  /**
   * 判断字符编码是否为 ASCII 数字。
   *
   * @param code 字符编码
   * @return boolean true 表示 0~9
   */
  private static isDigit(code: number): boolean {
    return code >= NaturalSortUtil.CODE_ZERO && code <= NaturalSortUtil.CODE_NINE;
  }

  /**
   * 判断字符编码是否为 ASCII 字母。
   *
   * @param code 字符编码
   * @return boolean true 表示 A~Z 或 a~z
   */
  private static isAsciiLetter(code: number): boolean {
    const isUpper: boolean = code >= NaturalSortUtil.CODE_UPPER_A && code <= NaturalSortUtil.CODE_UPPER_Z;
    const isLower: boolean = code >= NaturalSortUtil.CODE_LOWER_A && code <= NaturalSortUtil.CODE_LOWER_Z;
    return isUpper || isLower;
  }

  /**
   * 把 ASCII 大写字母转换为小写，其他字符原样返回。
   *
   * @param code 字符编码
   * @return number 转换后的字符编码
   */
  private static toLowerAscii(code: number): number {
    if (code >= NaturalSortUtil.CODE_UPPER_A && code <= NaturalSortUtil.CODE_UPPER_Z) {
      return code + NaturalSortUtil.UPPER_TO_LOWER;
    }
    return code;
  }

  /**
   * 比较两个字符编码。
   *
   * @param leftCode 左字符编码
   * @param rightCode 右字符编码
   * @param ignoreCase 是否忽略 ASCII 大小写
   * @return number 比较结果
   */
  private static compareChars(leftCode: number, rightCode: number, ignoreCase: boolean): number {
    let left: number = leftCode;
    let right: number = rightCode;
    if (ignoreCase) {
      left = NaturalSortUtil.toLowerAscii(left);
      right = NaturalSortUtil.toLowerAscii(right);
    }
    if (left < right) {
      return -1;
    }
    if (left > right) {
      return 1;
    }
    return 0;
  }

  /**
   * 从起始位置向后扫描连续数字，返回数字段结束下标（不包含）。
   *
   * @param text 原始字符串
   * @param start 数字段起始下标
   * @return number 数字段结束下标
   */
  private static scanDigitEnd(text: string, start: number): number {
    let index: number = start;
    while (index < text.length && NaturalSortUtil.isDigit(text.charCodeAt(index))) {
      index++;
    }
    return index;
  }

  /**
   * 比较两个字符串中的数字段区间。
   *
   * 先跳过前导零，再按有效数字长度比较，长度相同则逐位比较；
   * 数值相等时前导零较少的（原始区间更短的）排在前面。
   *
   * @param left 左字符串
   * @param leftStart 左区间起始下标
   * @param leftEnd 左区间结束下标（不含）
   * @param right 右字符串
   * @param rightStart 右区间起始下标
   * @param rightEnd 右区间结束下标（不含）
   * @return number 比较结果
   */
  private static compareDigitRanges(left: string, leftStart: number, leftEnd: number,
    right: string, rightStart: number, rightEnd: number): number {
    let leftFirst: number = leftStart;
    while (leftFirst < leftEnd && left.charCodeAt(leftFirst) === NaturalSortUtil.CODE_ZERO) {
      leftFirst++;
    }
    let rightFirst: number = rightStart;
    while (rightFirst < rightEnd && right.charCodeAt(rightFirst) === NaturalSortUtil.CODE_ZERO) {
      rightFirst++;
    }
    const leftDigits: number = leftEnd - leftFirst;
    const rightDigits: number = rightEnd - rightFirst;
    if (leftDigits !== rightDigits) {
      return leftDigits < rightDigits ? -1 : 1;
    }
    for (let offset = 0; offset < leftDigits; offset++) {
      const leftCode: number = left.charCodeAt(leftFirst + offset);
      const rightCode: number = right.charCodeAt(rightFirst + offset);
      if (leftCode !== rightCode) {
        return leftCode < rightCode ? -1 : 1;
      }
    }
    const leftRawLength: number = leftEnd - leftStart;
    const rightRawLength: number = rightEnd - rightStart;
    if (leftRawLength !== rightRawLength) {
      return leftRawLength < rightRawLength ? -1 : 1;
    }
    return 0;
  }

  /**
   * 拆分文件名与扩展名。
   *
   * 返回数组第一个元素为主文件名，第二个元素为扩展名（不含点）。
   * 没有扩展名、隐藏文件（以点开头且没有其他点）时扩展名为空字符串。
   * 目录分隔符以 '/'、'\' 为准，扩展名只取最后一个路径段之后的部分。
   *
   * @param value 完整路径或文件名
   * @return Array<string> [主文件名, 扩展名]
   */
  private static splitFileName(value: string): Array<string> {
    let segmentStart: number = 0;
    for (let index = 0; index < value.length; index++) {
      const code: number = value.charCodeAt(index);
      if (code === 47 || code === 92) {
        segmentStart = index + 1;
      }
    }
    const dotIndex: number = value.lastIndexOf('.');
    if (dotIndex <= segmentStart) {
      return [value.substring(segmentStart), ''];
    }
    const stem: string = value.substring(segmentStart, dotIndex);
    const extension: string = value.substring(dotIndex + 1);
    return [stem, extension];
  }

  /**
   * 判断字符串是否为空或仅包含空白字符。
   *
   * @param value 待检查字符串
   * @return boolean true 表示可视为空
   */
  public static isBlank(value: string): boolean {
    if (value.length === 0) {
      return true;
    }
    for (let index = 0; index < value.length; index++) {
      const code: number = value.charCodeAt(index);
      const isWhitespace: boolean = code === 32 || code === 9 || code === 10 || code === 13;
      if (!isWhitespace) {
        return false;
      }
    }
    return true;
  }

  /**
   * 判断字符串是否仅由 ASCII 字母组成。
   *
   * @param value 待检查字符串
   * @return boolean true 表示非空且每个字符都是 ASCII 字母
   */
  public static isAsciiAlpha(value: string): boolean {
    if (value.length === 0) {
      return false;
    }
    for (let index = 0; index < value.length; index++) {
      if (!NaturalSortUtil.isAsciiLetter(value.charCodeAt(index))) {
        return false;
      }
    }
    return true;
  }

  /**
   * 把字符串中的 ASCII 大写字母转换为小写，其他字符保持不变。
   *
   * @param value 原始字符串
   * @return string 转换后的字符串
   */
  public static toLowerAsciiString(value: string): string {
    let result: string = '';
    for (let index = 0; index < value.length; index++) {
      const code: number = NaturalSortUtil.toLowerAscii(value.charCodeAt(index));
      result += String.fromCharCode(code);
    }
    return result;
  }

  /**
   * 去掉字符串两端空白并转小写，常用于生成自然排序的补充键。
   *
   * @param value 原始字符串
   * @return string 规范化后的字符串
   */
  public static normalizeKey(value: string): string {
    return NaturalSortUtil.toLowerAsciiString(value.trim());
  }
}
