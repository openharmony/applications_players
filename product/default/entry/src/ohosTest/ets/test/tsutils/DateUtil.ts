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
 * 纯数字的日期与时间工具类（仅用于测试辅助）。
 *
 * 约定如下：
 * 1. 所有日期按 UTC 日历字段解释与计算，时间戳单位为毫秒。
 * 2. 支持的年份范围为 1 到 9999，非法日期或时间返回 NaN。
 * 3. 解析文本支持的格式为 "yyyy-MM-dd"、"yyyy/MM/dd"、
 *    "yyyy-MM-dd HH:mm"、"yyyy-MM-ddTHH:mm:ss" 以及可选的 ".SSS" 与结尾 "Z"。
 * 4. 格式化占位符支持 yyyy、MM、dd、HH、mm、ss、SSS，其余字符原样输出。
 */

/**
 * 拆分后的日期字段。
 */
export class DateParts {
  public year: number = 0;
  public month: number = 1;
  public day: number = 1;
  public hour: number = 0;
  public minute: number = 0;
  public second: number = 0;
  public millisecond: number = 0;

  constructor(year: number = 0, month: number = 1, day: number = 1, hour: number = 0,
    minute: number = 0, second: number = 0, millisecond: number = 0) {
    this.year = year;
    this.month = month;
    this.day = day;
    this.hour = hour;
    this.minute = minute;
    this.second = second;
    this.millisecond = millisecond;
  }

  /**
   * 把当前字段转换为时间戳。
   *
   * @return number 时间戳，字段非法时返回 NaN
   */
  public toTimestamp(): number {
    return DateUtil.toTimestamp(this.year, this.month, this.day,
      this.hour, this.minute, this.second, this.millisecond);
  }

  /**
   * 判断两个日期字段是否完全相同。
   *
   * @param other 另一组日期字段
   * @return boolean true 表示所有字段都相同
   */
  public equals(other: DateParts): boolean {
    return this.year === other.year && this.month === other.month &&
      this.day === other.day && this.hour === other.hour &&
      this.minute === other.minute && this.second === other.second &&
      this.millisecond === other.millisecond;
  }

  /**
   * 按指定模式格式化当前字段。
   *
   * @param pattern 格式化模式
   * @return string 格式化结果，字段非法时返回空串
   */
  public format(pattern: string = 'yyyy-MM-dd HH:mm:ss'): string {
    return DateUtil.formatDate(this.toTimestamp(), pattern);
  }
}

/**
 * 文本拆分后的日期部分与时间部分。
 */
class DateTextSplit {
  public dateText: string = '';
  public timeText: string = '';

  constructor(dateText: string, timeText: string) {
    this.dateText = dateText;
    this.timeText = timeText;
  }
}

/**
 * 日期与时间工具类。
 */
export class DateUtil {
  /**
   * 表示非法日期的时间戳。
   */
  public static readonly INVALID_DATE: number = Number.NaN;
  private static readonly MS_PER_SECOND: number = 1000;
  private static readonly MS_PER_MINUTE: number = 60000;
  private static readonly MS_PER_HOUR: number = 3600000;
  private static readonly MS_PER_DAY: number = 86400000;
  private static readonly MIN_YEAR: number = 1;
  private static readonly MAX_YEAR: number = 9999;
  private static readonly DAY_NAMES_ZH: Array<string> =
    ['星期日', '星期一', '星期二', '星期三', '星期四', '星期五', '星期六'];
  private static readonly DAY_NAMES_EN: Array<string> =
    ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

  /**
   * 判断年份是否为闰年。
   *
   * @param year 年份，必须是 1 到 9999 的整数
   * @return boolean true 表示闰年
   */
  public static isLeapYear(year: number): boolean {
    if (!DateUtil.isIntegerValue(year) || year < DateUtil.MIN_YEAR || year > DateUtil.MAX_YEAR) {
      return false;
    }
    if (year % 400 === 0) {
      return true;
    }
    if (year % 100 === 0) {
      return false;
    }
    return year % 4 === 0;
  }

  /**
   * 返回指定年月的天数。
   *
   * @param year 年份
   * @param month 月份，1 到 12
   * @return number 天数，非法年月返回 0
   */
  public static daysInMonth(year: number, month: number): number {
    if (!DateUtil.isIntegerValue(year) || !DateUtil.isIntegerValue(month)) {
      return 0;
    }
    if (month < 1 || month > 12) {
      return 0;
    }
    if (month === 2) {
      return DateUtil.isLeapYear(year) ? 29 : 28;
    }
    if (month === 4 || month === 6 || month === 9 || month === 11) {
      return 30;
    }
    return 31;
  }

  /**
   * 判断年月日是否为合法日期。
   *
   * @param year 年份
   * @param month 月份
   * @param day 日期
   * @return boolean true 表示合法日期
   */
  public static isValidDate(year: number, month: number, day: number): boolean {
    if (!DateUtil.isIntegerValue(year) || year < DateUtil.MIN_YEAR || year > DateUtil.MAX_YEAR) {
      return false;
    }
    if (!DateUtil.isIntegerValue(month) || !DateUtil.isIntegerValue(day)) {
      return false;
    }
    if (month < 1 || month > 12) {
      return false;
    }
    return day >= 1 && day <= DateUtil.daysInMonth(year, month);
  }

  /**
   * 判断时分秒与毫秒是否为合法时间。
   *
   * @param hour 小时，0 到 23
   * @param minute 分钟，0 到 59
   * @param second 秒，0 到 59
   * @param millisecond 毫秒，0 到 999
   * @return boolean true 表示合法时间
   */
  public static isValidTime(hour: number, minute: number, second: number,
    millisecond: number = 0): boolean {
    if (!DateUtil.isIntegerValue(hour) || !DateUtil.isIntegerValue(minute) ||
      !DateUtil.isIntegerValue(second) || !DateUtil.isIntegerValue(millisecond)) {
      return false;
    }
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return false;
    }
    if (second < 0 || second > 59) {
      return false;
    }
    return millisecond >= 0 && millisecond <= 999;
  }

  /**
   * 把年月日与时间字段转换为 UTC 时间戳。
   *
   * @param year 年份
   * @param month 月份
   * @param day 日期
   * @param hour 小时，默认 0
   * @param minute 分钟，默认 0
   * @param second 秒，默认 0
   * @param millisecond 毫秒，默认 0
   * @return number 时间戳，字段非法时返回 NaN
   */
  public static toTimestamp(year: number, month: number, day: number,
    hour: number = 0, minute: number = 0, second: number = 0, millisecond: number = 0): number {
    if (!DateUtil.isValidDate(year, month, day)) {
      return DateUtil.INVALID_DATE;
    }
    if (!DateUtil.isValidTime(hour, minute, second, millisecond)) {
      return DateUtil.INVALID_DATE;
    }
    if (year >= 100) {
      return Date.UTC(year, month - 1, day, hour, minute, second, millisecond);
    }
    const date: Date = new Date(0);
    date.setUTCFullYear(year, month - 1, day);
    date.setUTCHours(hour, minute, second, millisecond);
    return date.getTime();
  }

  /**
   * 把时间戳拆分为 UTC 日期字段。
   *
   * @param timestamp 时间戳
   * @return DateParts | null 日期字段，非法时间戳返回 null
   */
  public static getParts(timestamp: number): DateParts | null {
    if (!Number.isFinite(timestamp)) {
      return null;
    }
    const date: Date = new Date(timestamp);
    if (Number.isNaN(date.getTime())) {
      return null;
    }
    return new DateParts(date.getUTCFullYear(), date.getUTCMonth() + 1, date.getUTCDate(),
      date.getUTCHours(), date.getUTCMinutes(), date.getUTCSeconds(), date.getUTCMilliseconds());
  }

  /**
   * 按模式格式化时间戳。
   *
   * @param timestamp 时间戳
   * @param pattern 格式化模式，默认 "yyyy-MM-dd HH:mm:ss"
   * @return string 格式化结果，非法时间戳返回空串
   */
  public static formatDate(timestamp: number, pattern: string = 'yyyy-MM-dd HH:mm:ss'): string {
    const parts: DateParts | null = DateUtil.getParts(timestamp);
    if (parts === null) {
      return '';
    }
    let result: string = '';
    let index: number = 0;
    while (index < pattern.length) {
      const token: string = DateUtil.matchToken(pattern, index);
      if (token.length === 0) {
        result += pattern.charAt(index);
        index++;
        continue;
      }
      result += DateUtil.formatToken(token, parts);
      index += token.length;
    }
    return result;
  }

  /**
   * 解析日期时间文本为 UTC 时间戳。
   *
   * @param text 日期时间文本
   * @return number 时间戳，非法文本返回 NaN
   */
  public static parseDate(text: string): number {
    const trimmed: string = text.trim();
    if (trimmed.length === 0) {
      return DateUtil.INVALID_DATE;
    }
    const split: DateTextSplit = DateUtil.splitDateTime(trimmed);
    const dateParts: Array<number> | null = DateUtil.parseDatePart(split.dateText);
    if (dateParts === null) {
      return DateUtil.INVALID_DATE;
    }
    let timeParts: Array<number> = [0, 0, 0, 0];
    if (split.timeText.length > 0) {
      const parsedTime: Array<number> | null = DateUtil.parseTimePart(split.timeText);
      if (parsedTime === null) {
        return DateUtil.INVALID_DATE;
      }
      timeParts = parsedTime;
    }
    return DateUtil.toTimestamp(dateParts[0], dateParts[1], dateParts[2],
      timeParts[0], timeParts[1], timeParts[2], timeParts[3]);
  }

  /**
   * 判断文本是否为可解析的日期时间。
   *
   * @param text 日期时间文本
   * @return boolean true 表示解析成功
   */
  public static isValidDateText(text: string): boolean {
    return !Number.isNaN(DateUtil.parseDate(text));
  }

  /**
   * 把时间戳格式化为 yyyy-MM-dd。
   *
   * @param timestamp 时间戳
   * @return string 日期文本，非法时间戳返回空串
   */
  public static toIsoDate(timestamp: number): string {
    return DateUtil.formatDate(timestamp, 'yyyy-MM-dd');
  }

  /**
   * 把时间戳格式化为 yyyy-MM-ddTHH:mm:ss.SSSZ。
   *
   * @param timestamp 时间戳
   * @return string ISO 风格文本，非法时间戳返回空串
   */
  public static toIsoDateTime(timestamp: number): string {
    const parts: DateParts | null = DateUtil.getParts(timestamp);
    if (parts === null) {
      return '';
    }
    return DateUtil.formatDate(timestamp, 'yyyy-MM-dd') + 'T' +
      DateUtil.formatDate(timestamp, 'HH:mm:ss.SSS') + 'Z';
  }

  /**
   * 返回时间戳在当年中的第几天。
   *
   * @param timestamp 时间戳
   * @return number 1 到 366，非法时间戳返回 -1
   */
  public static dayOfYear(timestamp: number): number {
    const parts: DateParts | null = DateUtil.getParts(timestamp);
    if (parts === null) {
      return -1;
    }
    const yearStart: number = DateUtil.toTimestamp(parts.year, 1, 1);
    const current: number = DateUtil.toTimestamp(parts.year, parts.month, parts.day);
    if (Number.isNaN(yearStart) || Number.isNaN(current)) {
      return -1;
    }
    return Math.round((current - yearStart) / DateUtil.MS_PER_DAY) + 1;
  }

  /**
   * 返回时间戳对应的星期索引。
   *
   * @param timestamp 时间戳
   * @return number 0 表示星期日，6 表示星期六，非法时间戳返回 -1
   */
  public static dayOfWeek(timestamp: number): number {
    const parts: DateParts | null = DateUtil.getParts(timestamp);
    if (parts === null) {
      return -1;
    }
    return new Date(timestamp).getUTCDay();
  }

  /**
   * 返回时间戳对应的星期名称。
   *
   * @param timestamp 时间戳
   * @param chinese 是否返回中文名称，默认 true
   * @return string 星期名称，非法时间戳返回空串
   */
  public static dayOfWeekName(timestamp: number, chinese: boolean = true): string {
    const index: number = DateUtil.dayOfWeek(timestamp);
    if (index < 0) {
      return '';
    }
    return chinese ? DateUtil.DAY_NAMES_ZH[index] : DateUtil.DAY_NAMES_EN[index];
  }

  /**
   * 返回时间戳所在 UTC 日期的零点时间戳。
   *
   * @param timestamp 时间戳
   * @return number 当天零点时间戳，非法时间戳返回 NaN
   */
  public static startOfDay(timestamp: number): number {
    const parts: DateParts | null = DateUtil.getParts(timestamp);
    if (parts === null) {
      return DateUtil.INVALID_DATE;
    }
    return DateUtil.toTimestamp(parts.year, parts.month, parts.day);
  }

  /**
   * 返回时间戳所在 UTC 月份的第一天零点时间戳。
   *
   * @param timestamp 时间戳
   * @return number 当月第一天零点时间戳，非法时间戳返回 NaN
   */
  public static startOfMonth(timestamp: number): number {
    const parts: DateParts | null = DateUtil.getParts(timestamp);
    if (parts === null) {
      return DateUtil.INVALID_DATE;
    }
    return DateUtil.toTimestamp(parts.year, parts.month, 1);
  }

  /**
   * 返回时间戳所在周的起始零点时间戳。
   *
   * @param timestamp 时间戳
   * @param sundayFirst 是否以星期日作为一周的开始，默认 true
   * @return number 周起始零点时间戳，非法时间戳返回 NaN
   */
  public static startOfWeek(timestamp: number, sundayFirst: boolean = true): number {
    const parts: DateParts | null = DateUtil.getParts(timestamp);
    if (parts === null) {
      return DateUtil.INVALID_DATE;
    }
    const base: number = DateUtil.toTimestamp(parts.year, parts.month, parts.day);
    if (Number.isNaN(base)) {
      return DateUtil.INVALID_DATE;
    }
    const day: number = new Date(timestamp).getUTCDay();
    const offset: number = sundayFirst ? day : (day + 6) % 7;
    return base - offset * DateUtil.MS_PER_DAY;
  }

  /**
   * 为时间戳增加指定天数。
   *
   * @param timestamp 时间戳
   * @param days 天数，可为负数
   * @return number 新时间戳，参数非法返回 NaN
   */
  public static addDays(timestamp: number, days: number): number {
    const parts: DateParts | null = DateUtil.getParts(timestamp);
    if (parts === null || !DateUtil.isIntegerValue(days)) {
      return DateUtil.INVALID_DATE;
    }
    const base: number = DateUtil.toTimestamp(parts.year, parts.month, parts.day,
      parts.hour, parts.minute, parts.second, parts.millisecond);
    if (Number.isNaN(base)) {
      return DateUtil.INVALID_DATE;
    }
    return base + days * DateUtil.MS_PER_DAY;
  }

  /**
   * 为时间戳增加指定月数，目标日期超过当月天数时自动收敛到月末。
   *
   * @param timestamp 时间戳
   * @param months 月数，可为负数
   * @return number 新时间戳，参数非法返回 NaN
   */
  public static addMonths(timestamp: number, months: number): number {
    const parts: DateParts | null = DateUtil.getParts(timestamp);
    if (parts === null || !DateUtil.isIntegerValue(months)) {
      return DateUtil.INVALID_DATE;
    }
    const total: number = parts.year * 12 + (parts.month - 1) + months;
    const newYear: number = Math.floor(total / 12);
    const newMonth: number = total - newYear * 12 + 1;
    const maxDay: number = DateUtil.daysInMonth(newYear, newMonth);
    const newDay: number = parts.day > maxDay ? maxDay : parts.day;
    return DateUtil.toTimestamp(newYear, newMonth, newDay,
      parts.hour, parts.minute, parts.second, parts.millisecond);
  }

  /**
   * 为时间戳增加指定年数，2 月 29 日遇到平年时收敛到 2 月 28 日。
   *
   * @param timestamp 时间戳
   * @param years 年数，可为负数
   * @return number 新时间戳，参数非法返回 NaN
   */
  public static addYears(timestamp: number, years: number): number {
    if (!DateUtil.isIntegerValue(years)) {
      return DateUtil.INVALID_DATE;
    }
    return DateUtil.addMonths(timestamp, years * 12);
  }

  /**
   * 计算两个时间戳之间相差的整天数。
   *
   * @param from 起始时间戳
   * @param to 结束时间戳
   * @return number 相差天数，参数非法返回 NaN
   */
  public static diffDays(from: number, to: number): number {
    if (!Number.isFinite(from) || !Number.isFinite(to)) {
      return DateUtil.INVALID_DATE;
    }
    const start: number = DateUtil.startOfDay(from);
    const end: number = DateUtil.startOfDay(to);
    if (Number.isNaN(start) || Number.isNaN(end)) {
      return DateUtil.INVALID_DATE;
    }
    return (end - start) / DateUtil.MS_PER_DAY;
  }

  /**
   * 判断两个时间戳是否落在同一个 UTC 日期。
   *
   * @param left 时间戳
   * @param right 时间戳
   * @return boolean true 表示同一天
   */
  public static isSameDay(left: number, right: number): boolean {
    const leftStart: number = DateUtil.startOfDay(left);
    const rightStart: number = DateUtil.startOfDay(right);
    if (Number.isNaN(leftStart) || Number.isNaN(rightStart)) {
      return false;
    }
    return leftStart === rightStart;
  }

  /**
   * 判断两个时间戳是否落在同一个 UTC 年月。
   *
   * @param left 时间戳
   * @param right 时间戳
   * @return boolean true 表示同年同月
   */
  public static isSameMonth(left: number, right: number): boolean {
    const leftParts: DateParts | null = DateUtil.getParts(left);
    const rightParts: DateParts | null = DateUtil.getParts(right);
    if (leftParts === null || rightParts === null) {
      return false;
    }
    return leftParts.year === rightParts.year && leftParts.month === rightParts.month;
  }

  /**
   * 把时间戳格式化为相对当前时间的描述。
   *
   * @param timestamp 目标时间戳
   * @param now 当前时间戳
   * @return string 相对时间描述，非法参数返回空串
   */
  public static formatRelative(timestamp: number, now: number): string {
    if (!Number.isFinite(timestamp) || !Number.isFinite(now)) {
      return '';
    }
    const diff: number = now - timestamp;
    if (diff < 0) {
      return DateUtil.formatDate(timestamp, 'yyyy-MM-dd HH:mm');
    }
    if (diff < DateUtil.MS_PER_MINUTE) {
      return '刚刚';
    }
    if (diff < DateUtil.MS_PER_HOUR) {
      return Math.floor(diff / DateUtil.MS_PER_MINUTE) + '分钟前';
    }
    if (diff < DateUtil.MS_PER_DAY) {
      return Math.floor(diff / DateUtil.MS_PER_HOUR) + '小时前';
    }
    if (diff < 30 * DateUtil.MS_PER_DAY) {
      return Math.floor(diff / DateUtil.MS_PER_DAY) + '天前';
    }
    return DateUtil.formatDate(timestamp, 'yyyy-MM-dd');
  }

  /**
   * 判断数值是否为有限整数。
   *
   * @param value 数值
   * @return boolean true 表示有限整数
   */
  private static isIntegerValue(value: number): boolean {
    return Number.isFinite(value) && Math.floor(value) === value;
  }

  /**
   * 按固定宽度补零。
   *
   * @param value 数值
   * @param width 目标宽度
   * @return string 补零后的文本
   */
  private static padNumber(value: number, width: number): string {
    const negative: boolean = value < 0;
    let text: string = String(Math.floor(Math.abs(value)));
    while (text.length < width) {
      text = '0' + text;
    }
    return negative ? '-' + text : text;
  }

  /**
   * 匹配模式串当前位置的占位符。
   *
   * @param pattern 模式串
   * @param index 当前下标
   * @return string 匹配到的占位符，没有匹配时返回空串
   */
  private static matchToken(pattern: string, index: number): string {
    const three: string = pattern.substring(index, index + 3);
    if (three === 'SSS') {
      return 'SSS';
    }
    const four: string = pattern.substring(index, index + 4);
    if (four === 'yyyy') {
      return 'yyyy';
    }
    const two: string = pattern.substring(index, index + 2);
    if (two === 'MM' || two === 'dd' || two === 'HH' || two === 'mm' || two === 'ss') {
      return two;
    }
    return '';
  }

  /**
   * 把占位符替换为对应字段文本。
   *
   * @param token 占位符
   * @param parts 日期字段
   * @return string 替换结果
   */
  private static formatToken(token: string, parts: DateParts): string {
    if (token === 'yyyy') {
      return DateUtil.padNumber(parts.year, 4);
    }
    if (token === 'MM') {
      return DateUtil.padNumber(parts.month, 2);
    }
    if (token === 'dd') {
      return DateUtil.padNumber(parts.day, 2);
    }
    if (token === 'HH') {
      return DateUtil.padNumber(parts.hour, 2);
    }
    if (token === 'mm') {
      return DateUtil.padNumber(parts.minute, 2);
    }
    if (token === 'ss') {
      return DateUtil.padNumber(parts.second, 2);
    }
    if (token === 'SSS') {
      return DateUtil.padNumber(parts.millisecond, 3);
    }
    return token;
  }

  /**
   * 把日期时间文本拆分为日期部分与时间部分，并去掉结尾时区标记。
   *
   * @param text 已去除首尾空白的文本
   * @return DateTextSplit 拆分结果
   */
  private static splitDateTime(text: string): DateTextSplit {
    let dateText: string = text;
    let timeText: string = '';
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      if (ch === 'T' || ch === ' ') {
        dateText = text.substring(0, index).trim();
        timeText = text.substring(index + 1).trim();
        break;
      }
    }
    dateText = DateUtil.stripTrailingZone(dateText);
    timeText = DateUtil.stripTrailingZone(timeText);
    return new DateTextSplit(dateText, timeText);
  }

  /**
   * 去掉文本结尾的 'Z' 或 'z' 标记。
   *
   * @param text 文本
   * @return string 去掉时区标记后的文本
   */
  private static stripTrailingZone(text: string): string {
    if (text.length === 0) {
      return text;
    }
    const last: string = text.charAt(text.length - 1);
    if (last === 'Z' || last === 'z') {
      return text.substring(0, text.length - 1).trim();
    }
    return text;
  }

  /**
   * 解析日期部分为年、月、日数组。
   *
   * @param text 日期文本
   * @return Array<number> | null 年、月、日数组，非法返回 null
   */
  private static parseDatePart(text: string): Array<number> | null {
    const separator: string = DateUtil.findDateSeparator(text);
    if (separator.length === 0) {
      return null;
    }
    const first: number = text.indexOf(separator);
    const second: number = text.indexOf(separator, first + 1);
    if (first <= 0 || second <= first + 1 || second >= text.length - 1) {
      return null;
    }
    const year: number = DateUtil.parseDigits(text.substring(0, first));
    const month: number = DateUtil.parseDigits(text.substring(first + 1, second));
    const day: number = DateUtil.parseDigits(text.substring(second + 1));
    if (year < 0 || month < 0 || day < 0) {
      return null;
    }
    return [year, month, day];
  }

  /**
   * 返回日期文本中使用的分隔符。
   *
   * @param text 日期文本
   * @return string 分隔符，未找到返回空串
   */
  private static findDateSeparator(text: string): string {
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      const code: number = ch.charCodeAt(0);
      if (code >= 48 && code <= 57) {
        continue;
      }
      if (ch === '-' || ch === '/' || ch === '.') {
        return ch;
      }
      return '';
    }
    return '';
  }

  /**
   * 解析时间部分为时、分、秒、毫秒数组。
   *
   * @param text 时间文本
   * @return Array<number> | null 时间字段数组，非法返回 null
   */
  private static parseTimePart(text: string): Array<number> | null {
    let core: string = text;
    let millisecond: number = 0;
    const dotIndex: number = text.indexOf('.');
    if (dotIndex >= 0) {
      core = text.substring(0, dotIndex);
      const fraction: string = text.substring(dotIndex + 1);
      if (fraction.length === 0 || fraction.length > 3) {
        return null;
      }
      const digits: number = DateUtil.parseDigits(fraction);
      if (digits < 0) {
        return null;
      }
      millisecond = DateUtil.scaleFraction(fraction.length, digits);
    }
    const parts: Array<string> = core.split(':');
    if (parts.length !== 2 && parts.length !== 3) {
      return null;
    }
    const hour: number = DateUtil.parseDigits(parts[0]);
    const minute: number = DateUtil.parseDigits(parts[1]);
    const second: number = parts.length === 3 ? DateUtil.parseDigits(parts[2]) : 0;
    if (hour < 0 || minute < 0 || second < 0) {
      return null;
    }
    return [hour, minute, second, millisecond];
  }

  /**
   * 把小数部分的数字按位数换算为毫秒。
   *
   * @param length 小数位数，1 到 3
   * @param digits 小数数字
   * @return number 毫秒数
   */
  private static scaleFraction(length: number, digits: number): number {
    if (length === 1) {
      return digits * 100;
    }
    if (length === 2) {
      return digits * 10;
    }
    return digits;
  }

  /**
   * 解析连续数字文本为整数。
   *
   * @param text 数字文本
   * @return number 整数值，空串或含非数字字符时返回 -1
   */
  private static parseDigits(text: string): number {
    if (text.length === 0) {
      return -1;
    }
    let value: number = 0;
    for (let index = 0; index < text.length; index++) {
      const code: number = text.charCodeAt(index);
      if (code < 48 || code > 57) {
        return -1;
      }
      value = value * 10 + (code - 48);
    }
    return value;
  }
}
