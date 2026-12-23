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
 * 纯字符串/数值的时长工具类（仅用于测试辅助，不访问系统时间）。
 *
 * 所有方法都不依赖系统时钟、不读写文件，只做毫秒数与字符串之间的转换。
 * 约定如下：
 * 1. 内部计算统一使用毫秒（number），负数或非有限值在格式化时按 0 处理。
 * 2. 解析失败统一返回 -1，不抛出异常。
 * 3. 时钟格式支持 "mm:ss" 与 "hh:mm:ss"；文本格式支持 "1h2m3s"、
 *    "1 小时 30 分钟"、"500ms" 以及纯数字（按秒处理）。
 */
export class DurationUtil {
  private static readonly INVALID: number = -1;
  private static readonly MAX_SAFE_MILLISECONDS: number = 9007199254740991;
  private static readonly MS_PER_SECOND: number = 1000;
  private static readonly MS_PER_MINUTE: number = 60000;
  private static readonly MS_PER_HOUR: number = 3600000;
  private static readonly MS_PER_DAY: number = 86400000;
  private static readonly SECONDS_PER_MINUTE: number = 60;
  private static readonly SECONDS_PER_HOUR: number = 3600;
  private static readonly SECONDS_PER_DAY: number = 86400;
  private static readonly MILLISECONDS_PER_SECOND: number = 1000;

  /**
   * 解析通用时长文本为毫秒。
   *
   * 支持时钟格式（"mm:ss"、"hh:mm:ss"）与带单位格式（"1h2m3s"、
   * "1.5s"、"500ms"、"1 小时 30 分钟"）。没有单位且只有一个数字时按秒处理。
   * 任何非法输入（空串、负数、未知单位、分钟/秒越界）返回 -1。
   *
   * @param text 时长文本
   * @return number 毫秒数，失败返回 -1
   */
  public static parseDuration(text: string): number {
    const trimmed: string = text.trim();
    if (trimmed.length === 0) {
      return DurationUtil.INVALID;
    }
    if (trimmed.indexOf(':') >= 0) {
      return DurationUtil.parseClock(trimmed);
    }
    let index: number = 0;
    let total: number = 0;
    let tokenCount: number = 0;
    while (index < trimmed.length) {
      index = DurationUtil.skipSpaces(trimmed, index);
      if (index >= trimmed.length) {
        break;
      }
      const numberEnd: number = DurationUtil.scanNumber(trimmed, index);
      if (numberEnd < 0 || !DurationUtil.isValidNumber(trimmed, index, numberEnd)) {
        return DurationUtil.INVALID;
      }
      const numberText: string = trimmed.substring(index, numberEnd);
      index = DurationUtil.skipSpaces(trimmed, numberEnd);
      const unitEnd: number = DurationUtil.scanUnit(trimmed, index);
      const unit: string = trimmed.substring(index, unitEnd);
      index = unitEnd;
      const multiplier: number = DurationUtil.tokenMultiplier(trimmed, index, unit, tokenCount);
      if (multiplier < 0) {
        return DurationUtil.INVALID;
      }
      const value: number = Number(numberText);
      if (!Number.isFinite(value)) {
        return DurationUtil.INVALID;
      }
      total += value * multiplier;
      tokenCount++;
    }
    if (tokenCount === 0) {
      return DurationUtil.INVALID;
    }
    const result: number = Math.round(total);
    if (!Number.isFinite(result) || result > DurationUtil.MAX_SAFE_MILLISECONDS) {
      return DurationUtil.INVALID;
    }
    return result;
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
    while (index < text.length && DurationUtil.isSpace(text.charAt(index))) {
      index++;
    }
    return index;
  }

  /**
   * 扫描数字部分，遇到非数字和点号时停止；出现多个小数点返回 -1。
   *
   * @param text 文本
   * @param start 起始下标
   * @return number 数字结束下标，非法结构返回 -1
   */
  private static scanNumber(text: string, start: number): number {
    let index: number = start;
    let dotSeen: boolean = false;
    while (index < text.length) {
      const ch: string = text.charAt(index);
      if (ch >= '0' && ch <= '9') {
        index++;
        continue;
      }
      if (ch === '.') {
        if (dotSeen) {
          return -1;
        }
        dotSeen = true;
        index++;
        continue;
      }
      break;
    }
    return index;
  }

  /**
   * 校验数字文本非空、至少包含一位数字且不以点号开头或结尾。
   *
   * @param text 文本
   * @param start 起始下标
   * @param end 结束下标
   * @return boolean true 表示合法
   */
  private static isValidNumber(text: string, start: number, end: number): boolean {
    if (end <= start) {
      return false;
    }
    const numberText: string = text.substring(start, end);
    if (numberText.charAt(0) === '.' || numberText.charAt(numberText.length - 1) === '.') {
      return false;
    }
    for (let index = 0; index < numberText.length; index++) {
      const ch: string = numberText.charAt(index);
      if (ch >= '0' && ch <= '9') {
        return true;
      }
    }
    return false;
  }

  /**
   * 扫描单位部分，遇到空白、数字或点号时停止。
   *
   * @param text 文本
   * @param start 起始下标
   * @return number 单位结束下标
   */
  private static scanUnit(text: string, start: number): number {
    let index: number = start;
    while (index < text.length) {
      const ch: string = text.charAt(index);
      if (DurationUtil.isSpace(ch) || (ch >= '0' && ch <= '9') || ch === '.') {
        break;
      }
      index++;
    }
    return index;
  }

  /**
   * 返回单位对应的毫秒倍率；无单位时只允许单个裸数字按秒处理。
   *
   * @param text 文本
   * @param index 单位结束后的下标
   * @param unit 单位文本
   * @param tokenCount 已解析的片段数
   * @return number 毫秒倍率，非法单位返回 -1
   */
  private static tokenMultiplier(text: string, index: number, unit: string, tokenCount: number): number {
    if (unit.length > 0) {
      return DurationUtil.unitMultiplier(unit);
    }
    if (tokenCount !== 0 || text.substring(index).trim().length > 0) {
      return DurationUtil.INVALID;
    }
    return DurationUtil.MS_PER_SECOND;
  }

  /**
   * 解析时钟格式时长（"mm:ss" 或 "hh:mm:ss"）为毫秒。
   *
   * 各段必须为非负整数；秒必须小于 60，三段格式中的分钟必须小于 60。
   * 两段格式中的分钟不限制大小。非法输入返回 -1。
   *
   * @param text 时钟文本
   * @return number 毫秒数，失败返回 -1
   */
  public static parseClock(text: string): number {
    const trimmed: string = text.trim();
    if (trimmed.length === 0) {
      return DurationUtil.INVALID;
    }
    const parts: Array<string> = trimmed.split(':');
    if (parts.length !== 2 && parts.length !== 3) {
      return DurationUtil.INVALID;
    }
    for (let index = 0; index < parts.length; index++) {
      if (!DurationUtil.isAllDigits(parts[index])) {
        return DurationUtil.INVALID;
      }
    }
    let hours: number = 0;
    let minutes: number = 0;
    let seconds: number = 0;
    if (parts.length === 2) {
      minutes = Number(parts[0]);
      seconds = Number(parts[1]);
    } else {
      hours = Number(parts[0]);
      minutes = Number(parts[1]);
      seconds = Number(parts[2]);
      if (minutes >= DurationUtil.SECONDS_PER_MINUTE) {
        return DurationUtil.INVALID;
      }
    }
    if (seconds >= DurationUtil.SECONDS_PER_MINUTE) {
      return DurationUtil.INVALID;
    }
    const total: number = hours * DurationUtil.MS_PER_HOUR +
      minutes * DurationUtil.MS_PER_MINUTE + seconds * DurationUtil.MS_PER_SECOND;
    if (!Number.isFinite(total) || total > DurationUtil.MAX_SAFE_MILLISECONDS) {
      return DurationUtil.INVALID;
    }
    return total;
  }

  /**
   * 格式化时钟时长："mm:ss"，小时大于 0 时为 "h:mm:ss"。
   *
   * 小于一秒的部分向下取整；负数或非有限值按 0 处理。
   *
   * @param milliseconds 毫秒数
   * @return string 时钟字符串
   */
  public static formatClock(milliseconds: number): string {
    const totalSeconds: number = Math.floor(DurationUtil.sanitize(milliseconds) / DurationUtil.MS_PER_SECOND);
    const seconds: number = totalSeconds % DurationUtil.SECONDS_PER_MINUTE;
    const totalMinutes: number = Math.floor(totalSeconds / DurationUtil.SECONDS_PER_MINUTE);
    const minutes: number = totalMinutes % DurationUtil.SECONDS_PER_MINUTE;
    const hours: number = Math.floor(totalMinutes / DurationUtil.SECONDS_PER_MINUTE);
    if (hours > 0) {
      return hours.toString() + ':' + DurationUtil.padZero(minutes, 2) + ':' +
        DurationUtil.padZero(seconds, 2);
    }
    return DurationUtil.padZero(minutes, 2) + ':' + DurationUtil.padZero(seconds, 2);
  }

  /**
   * 格式化固定带小时的时钟时长："hh:mm:ss"。
   *
   * @param milliseconds 毫秒数
   * @return string 时钟字符串
   */
  public static formatClockPadded(milliseconds: number): string {
    const totalSeconds: number = Math.floor(DurationUtil.sanitize(milliseconds) / DurationUtil.MS_PER_SECOND);
    const seconds: number = totalSeconds % DurationUtil.SECONDS_PER_MINUTE;
    const totalMinutes: number = Math.floor(totalSeconds / DurationUtil.SECONDS_PER_MINUTE);
    const minutes: number = totalMinutes % DurationUtil.SECONDS_PER_MINUTE;
    const hours: number = Math.floor(totalMinutes / DurationUtil.SECONDS_PER_MINUTE);
    return DurationUtil.padZero(hours, 2) + ':' + DurationUtil.padZero(minutes, 2) + ':' +
      DurationUtil.padZero(seconds, 2);
  }

  /**
   * 格式化带毫秒的时钟时长："mm:ss.mmm"，小时大于 0 时为 "h:mm:ss.mmm"。
   *
   * @param milliseconds 毫秒数
   * @return string 时钟字符串
   */
  public static formatClockWithMillis(milliseconds: number): string {
    const safe: number = DurationUtil.sanitize(milliseconds);
    const millisPart: number = safe % DurationUtil.MILLISECONDS_PER_SECOND;
    const totalSeconds: number = Math.floor(safe / DurationUtil.MILLISECONDS_PER_SECOND);
    const seconds: number = totalSeconds % DurationUtil.SECONDS_PER_MINUTE;
    const totalMinutes: number = Math.floor(totalSeconds / DurationUtil.SECONDS_PER_MINUTE);
    const minutes: number = totalMinutes % DurationUtil.SECONDS_PER_MINUTE;
    const hours: number = Math.floor(totalMinutes / DurationUtil.SECONDS_PER_MINUTE);
    let head: string;
    if (hours > 0) {
      head = hours.toString() + ':' + DurationUtil.padZero(minutes, 2) + ':' +
        DurationUtil.padZero(seconds, 2);
    } else {
      head = DurationUtil.padZero(minutes, 2) + ':' + DurationUtil.padZero(seconds, 2);
    }
    return head + '.' + DurationUtil.padZero(millisPart, 3);
  }

  /**
   * 格式化中文口语时长，例如 "1小时2分3秒"、"2天3小时"。
   *
   * 为 0 的部分省略；整体为 0 时返回 "0秒"；不足一秒的部分忽略。
   *
   * @param milliseconds 毫秒数
   * @return string 中文时长
   */
  public static formatSpoken(milliseconds: number): string {
    const totalSeconds: number = Math.floor(DurationUtil.sanitize(milliseconds) / DurationUtil.MS_PER_SECOND);
    const days: number = Math.floor(totalSeconds / DurationUtil.SECONDS_PER_DAY);
    const hours: number = Math.floor(totalSeconds / DurationUtil.SECONDS_PER_HOUR) % 24;
    const minutes: number = Math.floor(totalSeconds / DurationUtil.SECONDS_PER_MINUTE) % 60;
    const seconds: number = totalSeconds % DurationUtil.SECONDS_PER_MINUTE;
    const parts: Array<string> = [];
    if (days > 0) {
      parts.push(days.toString() + '天');
    }
    if (hours > 0) {
      parts.push(hours.toString() + '小时');
    }
    if (minutes > 0) {
      parts.push(minutes.toString() + '分');
    }
    if (seconds > 0) {
      parts.push(seconds.toString() + '秒');
    }
    if (parts.length === 0) {
      return '0秒';
    }
    return parts.join('');
  }

  /**
   * 格式化紧凑英文时长，例如 "1h2m3s"、"1d2h"。
   *
   * 为 0 的部分省略；整体为 0 时返回 "0s"；不足一秒的部分忽略。
   *
   * @param milliseconds 毫秒数
   * @return string 紧凑时长
   */
  public static formatCompact(milliseconds: number): string {
    const totalSeconds: number = Math.floor(DurationUtil.sanitize(milliseconds) / DurationUtil.MS_PER_SECOND);
    const days: number = Math.floor(totalSeconds / DurationUtil.SECONDS_PER_DAY);
    const hours: number = Math.floor(totalSeconds / DurationUtil.SECONDS_PER_HOUR) % 24;
    const minutes: number = Math.floor(totalSeconds / DurationUtil.SECONDS_PER_MINUTE) % 60;
    const seconds: number = totalSeconds % DurationUtil.SECONDS_PER_MINUTE;
    const parts: Array<string> = [];
    if (days > 0) {
      parts.push(days.toString() + 'd');
    }
    if (hours > 0) {
      parts.push(hours.toString() + 'h');
    }
    if (minutes > 0) {
      parts.push(minutes.toString() + 'm');
    }
    if (seconds > 0) {
      parts.push(seconds.toString() + 's');
    }
    if (parts.length === 0) {
      return '0s';
    }
    return parts.join('');
  }

  /**
   * 把整数左侧补零到指定宽度。
   *
   * 负数保留负号；宽度只计算数字部分；宽度大于 20 时按 20 处理；
   * 非有限值按 0 处理；数值本身超过宽度时不截断。
   *
   * @param value 数值
   * @param width 目标宽度
   * @return string 补零后的字符串
   */
  public static padZero(value: number, width: number): string {
    let targetWidth: number = Math.floor(width);
    if (!Number.isFinite(targetWidth) || targetWidth < 0) {
      targetWidth = 0;
    }
    if (targetWidth > 20) {
      targetWidth = 20;
    }
    const isNegative: boolean = value < 0;
    let text: string = '0';
    if (Number.isFinite(value)) {
      text = Math.floor(Math.abs(value)).toString();
    }
    while (text.length < targetWidth) {
      text = '0' + text;
    }
    return isNegative ? '-' + text : text;
  }

  /**
   * 四舍五入到最近的整秒（毫秒）。
   *
   * 负数或非有限值返回 0。
   *
   * @param milliseconds 毫秒数
   * @return number 整秒毫秒数
   */
  public static roundToSecond(milliseconds: number): number {
    if (!Number.isFinite(milliseconds) || milliseconds <= 0) {
      return 0;
    }
    return Math.round(milliseconds / DurationUtil.MS_PER_SECOND) * DurationUtil.MS_PER_SECOND;
  }

  /**
   * 累加一组时长（毫秒），忽略负数与非有限值。
   *
   * @param durations 时长数组
   * @return number 总毫秒数
   */
  public static sumDurations(durations: Array<number>): number {
    let total: number = 0;
    for (let index = 0; index < durations.length; index++) {
      const value: number = durations[index];
      if (Number.isFinite(value) && value > 0) {
        total += value;
      }
    }
    return total;
  }

  /**
   * 把毫秒数限制在 [minimum, maximum] 区间内。
   *
   * 若 minimum 大于 maximum 会自动交换；非有限值按区间下限处理。
   *
   * @param milliseconds 毫秒数
   * @param minimum 下限
   * @param maximum 上限
   * @return number 区间内的毫秒数
   */
  public static clampDuration(milliseconds: number, minimum: number, maximum: number): number {
    let low: number = minimum;
    let high: number = maximum;
    if (!Number.isFinite(low)) {
      low = 0;
    }
    if (!Number.isFinite(high)) {
      high = low;
    }
    if (low > high) {
      const temp: number = low;
      low = high;
      high = temp;
    }
    const value: number = Number.isFinite(milliseconds) ? milliseconds : low;
    if (value < low) {
      return low;
    }
    if (value > high) {
      return high;
    }
    return value;
  }

  /**
   * 判断毫秒数是否为合法时长（有限且非负）。
   *
   * @param milliseconds 毫秒数
   * @return boolean true 表示合法
   */
  public static isValidDuration(milliseconds: number): boolean {
    return Number.isFinite(milliseconds) && milliseconds >= 0;
  }

  /**
   * 把毫秒数向下取整为整秒数。
   *
   * 负数或非有限值返回 0。
   *
   * @param milliseconds 毫秒数
   * @return number 整秒数
   */
  public static millisecondsToSeconds(milliseconds: number): number {
    return Math.floor(DurationUtil.sanitize(milliseconds) / DurationUtil.MS_PER_SECOND);
  }

  /**
   * 把非法或负数毫秒数归一为 0。
   *
   * @param milliseconds 毫秒数
   * @return number 非负且有限的毫秒数
   */
  private static sanitize(milliseconds: number): number {
    if (!Number.isFinite(milliseconds) || milliseconds <= 0) {
      return 0;
    }
    return milliseconds;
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
   * 判断字符串是否全部由数字组成且非空。
   *
   * @param text 字符串
   * @return boolean true 表示全为数字
   */
  private static isAllDigits(text: string): boolean {
    if (text.length === 0) {
      return false;
    }
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      if (ch < '0' || ch > '9') {
        return false;
      }
    }
    return true;
  }

  /**
   * 把单位文本转换为毫秒倍率。
   *
   * 支持中英文单位：毫秒/ms，秒/s/sec/secs/second/seconds，
   * 分/m/分钟/min/mins/minute/minutes，时/h/小时/hr/hrs/hour/hours，
   * 天/d/day/days。未知单位返回 -1。
   *
   * @param unit 单位文本
   * @return number 毫秒倍率，未知单位返回 -1
   */
  private static unitMultiplier(unit: string): number {
    const key: string = unit.toLowerCase();
    switch (key) {
      case 'ms':
      case '毫秒':
        return 1;
      case 's':
      case 'sec':
      case 'secs':
      case 'second':
      case 'seconds':
      case '秒':
        return DurationUtil.MS_PER_SECOND;
      case 'm':
      case 'min':
      case 'mins':
      case 'minute':
      case 'minutes':
      case '分':
      case '分钟':
        return DurationUtil.MS_PER_MINUTE;
      case 'h':
      case 'hr':
      case 'hrs':
      case 'hour':
      case 'hours':
      case '时':
      case '小时':
        return DurationUtil.MS_PER_HOUR;
      case 'd':
      case 'day':
      case 'days':
      case '天':
        return DurationUtil.MS_PER_DAY;
      default:
        return -1;
    }
  }
}
