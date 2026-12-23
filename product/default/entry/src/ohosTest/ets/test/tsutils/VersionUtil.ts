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
 * 纯字符串的版本号解析与比较工具类（仅用于测试辅助）。
 *
 * 采用 Semantic Versioning 的常见规则并做了宽松处理：
 * 1. 版本文本可带前缀 'v'/'V'，核心数字允许 1~3 段（"1"、"1.2"、"1.2.3"）。
 * 2. 支持预发布后缀（"-beta.1"）与构建元数据（"+build.5"）；
 *    比较版本时忽略构建元数据，没有预发布后缀的版本高于带预发布后缀的版本。
 * 3. 约束表达式支持 =、>、>=、<、<=、!=、^、~，空格分隔表示同时满足（AND），
 *    "||" 分隔表示任意一组满足即可（OR）。
 * 4. 非法版本排在任何合法版本之后，两个非法版本比较结果为相等；不会抛出异常。
 */

/**
 * 版本号对象。
 */
export class Version {
  public major: number = 0;
  public minor: number = 0;
  public patch: number = 0;
  public prerelease: string = '';
  public build: string = '';

  constructor(major: number = 0, minor: number = 0, patch: number = 0,
    prerelease: string = '', build: string = '') {
    this.major = major;
    this.minor = minor;
    this.patch = patch;
    this.prerelease = prerelease;
    this.build = build;
  }

  /**
   * 生成规范化的版本文本（保留预发布后缀与构建元数据）。
   *
   * @return string 版本文本，如 "1.2.3-beta.1+build.5"
   */
  public format(): string {
    let text: string = this.major.toString() + '.' + this.minor.toString() + '.' + this.patch.toString();
    if (this.prerelease.length > 0) {
      text += '-' + this.prerelease;
    }
    if (this.build.length > 0) {
      text += '+' + this.build;
    }
    return text;
  }

  /**
   * 判断是否为预发布版本。
   *
   * @return boolean true 表示带预发布后缀
   */
  public isPrerelease(): boolean {
    return this.prerelease.length > 0;
  }
}

/**
 * 比较器的操作符与版本文本。
 */
class ComparatorSpec {
  op: string = '=';
  rest: string = '';

  constructor(op: string, rest: string) {
    this.op = op;
    this.rest = rest;
  }
}

/**
 * 版本号解析、比较与约束匹配工具类。
 */

export class VersionUtil {
  /**
   * 解析版本文本，失败返回 null。
   *
   * @param text 版本文本，如 "1.2.3"、"v2"、"1.0.0-beta.1+build"
   * @return Version | null 解析结果，非法时返回 null
   */
  public static parse(text: string): Version | null {
    let value: string = text.trim();
    if (value.length === 0) {
      return null;
    }
    const first: string = value.charAt(0);
    if (first === 'v' || first === 'V') {
      value = value.substring(1);
    }
    if (value.length === 0) {
      return null;
    }
    let build: string = '';
    const plusIndex: number = value.indexOf('+');
    if (plusIndex >= 0) {
      build = value.substring(plusIndex + 1);
      value = value.substring(0, plusIndex);
      if (build.length === 0) {
        return null;
      }
    }
    let prerelease: string = '';
    const dashIndex: number = value.indexOf('-');
    if (dashIndex >= 0) {
      prerelease = value.substring(dashIndex + 1);
      value = value.substring(0, dashIndex);
      if (prerelease.length === 0) {
        return null;
      }
    }
    if (value.length === 0) {
      return null;
    }
    const parts: Array<string> = value.split('.');
    if (parts.length < 1 || parts.length > 3) {
      return null;
    }
    const numbers: Array<number> = [];
    for (let index = 0; index < parts.length; index++) {
      const number: number = VersionUtil.parseCoreNumber(parts[index]);
      if (number < 0) {
        return null;
      }
      numbers.push(number);
    }
    const major: number = numbers.length > 0 ? numbers[0] : 0;
    const minor: number = numbers.length > 1 ? numbers[1] : 0;
    const patch: number = numbers.length > 2 ? numbers[2] : 0;
    return new Version(major, minor, patch, prerelease, build);
  }

  /**
   * 判断版本文本是否合法。
   *
   * @param text 版本文本
   * @return boolean true 表示合法
   */
  public static isValid(text: string): boolean {
    return VersionUtil.parse(text) !== null;
  }

  /**
   * 比较两个版本对象。
   *
   * @param left 左版本
   * @param right 右版本
   * @return number 小于返回 -1，等于返回 0，大于返回 1
   */
  public static compare(left: Version, right: Version): number {
    if (left.major !== right.major) {
      return left.major < right.major ? -1 : 1;
    }
    if (left.minor !== right.minor) {
      return left.minor < right.minor ? -1 : 1;
    }
    if (left.patch !== right.patch) {
      return left.patch < right.patch ? -1 : 1;
    }
    return VersionUtil.comparePrerelease(left.prerelease, right.prerelease);
  }

  /**
   * 比较两个版本文本（非法版本排在合法版本之后）。
   *
   * @param left 左版本文本
   * @param right 右版本文本
   * @return number 小于返回 -1，等于返回 0，大于返回 1
   */
  public static compareText(left: string, right: string): number {
    const leftVersion: Version | null = VersionUtil.parse(left);
    const rightVersion: Version | null = VersionUtil.parse(right);
    if (leftVersion === null && rightVersion === null) {
      return 0;
    }
    if (leftVersion === null) {
      return 1;
    }
    if (rightVersion === null) {
      return -1;
    }
    return VersionUtil.compare(leftVersion, rightVersion);
  }

  /**
   * 判断左版本是否高于右版本。
   *
   * @param left 左版本文本
   * @param right 右版本文本
   * @return boolean true 表示左版本更高
   */
  public static isGreater(left: string, right: string): boolean {
    return VersionUtil.compareText(left, right) > 0;
  }

  /**
   * 判断左版本是否低于右版本。
   *
   * @param left 左版本文本
   * @param right 右版本文本
   * @return boolean true 表示左版本更低
   */
  public static isLess(left: string, right: string): boolean {
    return VersionUtil.compareText(left, right) < 0;
  }

  /**
   * 判断两个版本是否语义相等（构建元数据不参与比较）。
   *
   * @param left 左版本文本
   * @param right 右版本文本
   * @return boolean true 表示相等
   */
  public static isEqual(left: string, right: string): boolean {
    const leftVersion: Version | null = VersionUtil.parse(left);
    const rightVersion: Version | null = VersionUtil.parse(right);
    if (leftVersion === null || rightVersion === null) {
      return false;
    }
    return VersionUtil.compare(leftVersion, rightVersion) === 0;
  }

  /**
   * 判断版本是否为正式版（不带预发布后缀）。
   *
   * @param text 版本文本
   * @return boolean true 表示是合法且不带预发布后缀的版本
   */
  public static isStable(text: string): boolean {
    const version: Version | null = VersionUtil.parse(text);
    if (version === null) {
      return false;
    }
    return version.prerelease.length === 0;
  }

  /**
   * 升级主版本号，次版本号与修订号清零，并去掉预发布后缀与构建元数据。
   *
   * @param version 原版本
   * @return Version 新版本
   */
  public static bumpMajor(version: Version): Version {
    return new Version(version.major + 1, 0, 0);
  }

  /**
   * 升级次版本号，修订号清零，并去掉预发布后缀与构建元数据。
   *
   * @param version 原版本
   * @return Version 新版本
   */
  public static bumpMinor(version: Version): Version {
    return new Version(version.major, version.minor + 1, 0);
  }

  /**
   * 升级修订号，并去掉预发布后缀与构建元数据。
   *
   * @param version 原版本
   * @return Version 新版本
   */
  public static bumpPatch(version: Version): Version {
    return new Version(version.major, version.minor, version.patch + 1);
  }

  /**
   * 判断版本是否满足约束表达式。
   *
   * 约束由 "||" 分隔为若干组，任一组满足即返回 true；组内以空白分隔多个比较器，
   * 全部满足才算该组满足。支持 =、>、>=、<、<=、!=、^、~ 与裸版本号（视为 =）。
   * 版本或约束非法时返回 false。
   *
   * @param version 版本文本
   * @param constraint 约束表达式，如 ">=1.2.0 <2.0.0 || ^0.3.0"
   * @return boolean true 表示满足约束
   */
  public static satisfies(version: string, constraint: string): boolean {
    const parsedVersion: Version | null = VersionUtil.parse(version);
    if (parsedVersion === null) {
      return false;
    }
    const groups: Array<string> = constraint.split('||');
    for (let groupIndex = 0; groupIndex < groups.length; groupIndex++) {
      const comparators: Array<string> = VersionUtil.splitWhitespace(groups[groupIndex]);
      if (comparators.length === 0) {
        continue;
      }
      let allMatched: boolean = true;
      for (let index = 0; index < comparators.length; index++) {
        if (!VersionUtil.matchesComparator(parsedVersion, comparators[index])) {
          allMatched = false;
          break;
        }
      }
      if (allMatched) {
        return true;
      }
    }
    return false;
  }

  /**
   * 按约束过滤版本文本，保持原有顺序。
   *
   * @param versions 版本文本列表
   * @param constraint 约束表达式
   * @return Array<string> 满足约束的版本列表
   */
  public static filterSatisfying(versions: Array<string>, constraint: string): Array<string> {
    const result: Array<string> = [];
    for (let index = 0; index < versions.length; index++) {
      if (VersionUtil.satisfies(versions[index], constraint)) {
        result.push(versions[index]);
      }
    }
    return result;
  }

  /**
   * 返回版本列表中最高版本的原始文本。
   *
   * @param versions 版本文本列表
   * @return string | null 最高版本原始文本，没有合法版本时返回 null
   */
  public static maxVersion(versions: Array<string>): string | null {
    let bestText: string | null = null;
    let bestVersion: Version | null = null;
    for (let index = 0; index < versions.length; index++) {
      const current: Version | null = VersionUtil.parse(versions[index]);
      if (current === null) {
        continue;
      }
      if (bestVersion === null) {
        bestVersion = current;
        bestText = versions[index];
        continue;
      }
      if (VersionUtil.compare(current, bestVersion) > 0) {
        bestVersion = current;
        bestText = versions[index];
      }
    }
    return bestText;
  }

  /**
   * 返回版本列表中最低版本的原始文本。
   *
   * @param versions 版本文本列表
   * @return string | null 最低版本原始文本，没有合法版本时返回 null
   */
  public static minVersion(versions: Array<string>): string | null {
    let bestText: string | null = null;
    let bestVersion: Version | null = null;
    for (let index = 0; index < versions.length; index++) {
      const current: Version | null = VersionUtil.parse(versions[index]);
      if (current === null) {
        continue;
      }
      if (bestVersion === null) {
        bestVersion = current;
        bestText = versions[index];
        continue;
      }
      if (VersionUtil.compare(current, bestVersion) < 0) {
        bestVersion = current;
        bestText = versions[index];
      }
    }
    return bestText;
  }

  /**
   * 返回升序排序后的版本列表副本（非法版本排在最后，相等版本保持原顺序）。
   *
   * @param versions 版本文本列表
   * @return Array<string> 排序后的新数组
   */
  public static sortVersions(versions: Array<string>): Array<string> {
    const result: Array<string> = versions.slice();
    for (let index = 1; index < result.length; index++) {
      const current: string = result[index];
      let position: number = index - 1;
      while (position >= 0 && VersionUtil.compareText(result[position], current) > 0) {
        result[position + 1] = result[position];
        position--;
      }
      result[position + 1] = current;
    }
    return result;
  }

  /**
   * 判断版本是否满足单个比较器。
   *
   * @param version 已解析的版本
   * @param comparator 单个比较器，如 ">=1.2.0"、"^1.2.3"
   * @return boolean true 表示满足
   */
  public static matchesComparator(version: Version, comparator: string): boolean {
    const text: string = comparator.trim();
    if (text.length === 0) {
      return false;
    }
    const spec: ComparatorSpec = VersionUtil.splitComparator(text);
    const target: Version | null = VersionUtil.parse(spec.rest);
    if (target === null) {
      return false;
    }
    const order: number = VersionUtil.compare(version, target);
    const simple: number = VersionUtil.simpleMatch(spec.op, order);
    if (simple >= 0) {
      return simple === 1;
    }
    return VersionUtil.rangeMatch(spec.op, version, target, order);
  }

  /**
   * 拆分比较器前缀与版本文本。
   *
   * @param text 去除首尾空白后的比较器
   * @return ComparatorSpec 操作符与剩余文本
   */
  private static splitComparator(text: string): ComparatorSpec {
    if (text.length >= 2) {
      const two: string = text.substring(0, 2);
      if (two === '>=' || two === '<=' || two === '!=' || two === '<>') {
        return new ComparatorSpec(two, text.substring(2));
      }
    }
    const first: string = text.charAt(0);
    if (first === '>' || first === '<' || first === '=' || first === '^' || first === '~') {
      return new ComparatorSpec(first, text.substring(1));
    }
    return new ComparatorSpec('=', text);
  }

  /**
   * 处理简单比较操作符，返回 -1 表示需要走范围比较。
   *
   * @param op 操作符
   * @param order 版本比较结果
   * @return number 1 满足，0 不满足，-1 范围操作符
   */
  private static simpleMatch(op: string, order: number): number {
    if (op === '=') {
      return order === 0 ? 1 : 0;
    }
    if (op === '!=' || op === '<>') {
      return order !== 0 ? 1 : 0;
    }
    if (op === '>') {
      return order > 0 ? 1 : 0;
    }
    if (op === '>=') {
      return order >= 0 ? 1 : 0;
    }
    if (op === '<') {
      return order < 0 ? 1 : 0;
    }
    if (op === '<=') {
      return order <= 0 ? 1 : 0;
    }
    return -1;
  }

  /**
   * 处理 ^ 与 ~ 范围操作符。
   *
   * @param op 操作符
   * @param version 待判断版本
   * @param target 目标版本
   * @param order 版本比较结果
   * @return boolean true 表示满足
   */
  private static rangeMatch(op: string, version: Version, target: Version, order: number): boolean {
    if (op === '^') {
      return order >= 0 && VersionUtil.compare(version, VersionUtil.caretUpper(target)) < 0;
    }
    if (op === '~') {
      const upper: Version = new Version(target.major, target.minor + 1, 0);
      return order >= 0 && VersionUtil.compare(version, upper) < 0;
    }
    return false;
  }

  /**
   * 返回 ^ 操作符对应的上界版本（不含）。
   *
   * @param target 目标版本
   * @return Version 上界版本
   */
  private static caretUpper(target: Version): Version {
    if (target.major > 0) {
      return new Version(target.major + 1, 0, 0);
    }
    if (target.minor > 0) {
      return new Version(0, target.minor + 1, 0);
    }
    return new Version(0, 0, target.patch + 1);
  }

  /**
   * 比较两个预发布后缀。
   *
   * @param left 左预发布后缀
   * @param right 右预发布后缀
   * @return number 小于返回 -1，等于返回 0，大于返回 1
   */
  private static comparePrerelease(left: string, right: string): number {
    if (left === right) {
      return 0;
    }
    if (left.length === 0) {
      return 1;
    }
    if (right.length === 0) {
      return -1;
    }
    const leftParts: Array<string> = left.split('.');
    const rightParts: Array<string> = right.split('.');
    const count: number = leftParts.length > rightParts.length ? leftParts.length : rightParts.length;
    for (let index = 0; index < count; index++) {
      if (index >= leftParts.length) {
        return -1;
      }
      if (index >= rightParts.length) {
        return 1;
      }
      const leftPart: string = leftParts[index];
      const rightPart: string = rightParts[index];
      const leftNumeric: boolean = VersionUtil.isNumericIdentifier(leftPart);
      const rightNumeric: boolean = VersionUtil.isNumericIdentifier(rightPart);
      if (leftNumeric && rightNumeric) {
        const leftNumber: number = Number(leftPart);
        const rightNumber: number = Number(rightPart);
        if (leftNumber !== rightNumber) {
          return leftNumber < rightNumber ? -1 : 1;
        }
        continue;
      }
      if (leftNumeric) {
        return -1;
      }
      if (rightNumeric) {
        return 1;
      }
      const compared: number = VersionUtil.compareAscii(leftPart, rightPart);
      if (compared !== 0) {
        return compared;
      }
    }
    return 0;
  }

  /**
   * 解析核心数字段，非法时返回 -1。
   *
   * @param part 数字段文本
   * @return number 解析出的数值，非法时返回 -1
   */
  private static parseCoreNumber(part: string): number {
    if (part.length === 0) {
      return -1;
    }
    for (let index = 0; index < part.length; index++) {
      const code: number = part.charCodeAt(index);
      if (code < 0x30 || code > 0x39) {
        return -1;
      }
    }
    const value: number = Number(part);
    if (!Number.isFinite(value) || value < 0 || Math.floor(value) !== value) {
      return -1;
    }
    return value;
  }

  /**
   * 判断预发布标识是否为纯数字。
   *
   * @param identifier 标识文本
   * @return boolean true 表示非空的纯数字标识
   */
  private static isNumericIdentifier(identifier: string): boolean {
    if (identifier.length === 0) {
      return false;
    }
    for (let index = 0; index < identifier.length; index++) {
      const code: number = identifier.charCodeAt(index);
      if (code < 0x30 || code > 0x39) {
        return false;
      }
    }
    return true;
  }

  /**
   * 按字符编码比较两个 ASCII 字符串。
   *
   * @param left 左字符串
   * @param right 右字符串
   * @return number 小于返回 -1，等于返回 0，大于返回 1
   */
  private static compareAscii(left: string, right: string): number {
    const count: number = left.length < right.length ? left.length : right.length;
    for (let index = 0; index < count; index++) {
      const leftCode: number = left.charCodeAt(index);
      const rightCode: number = right.charCodeAt(index);
      if (leftCode !== rightCode) {
        return leftCode < rightCode ? -1 : 1;
      }
    }
    if (left.length === right.length) {
      return 0;
    }
    return left.length < right.length ? -1 : 1;
  }

  /**
   * 按空白字符拆分文本，忽略连续空白。
   *
   * @param text 文本
   * @return Array<string> 拆分结果
   */
  private static splitWhitespace(text: string): Array<string> {
    const parts: Array<string> = [];
    let current: string = '';
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      if (ch === ' ' || ch === '\t' || ch === '\n' || ch === '\r') {
        if (current.length > 0) {
          parts.push(current);
          current = '';
        }
        continue;
      }
      current += ch;
    }
    if (current.length > 0) {
      parts.push(current);
    }
    return parts;
  }
}
