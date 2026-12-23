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
 * 纯字符串路径工具类（仅用于测试辅助，不访问文件系统）。
 *
 * 所有方法都只做字符串层面的路径处理，不读写文件、不访问系统能力。
 * 约定如下：
 * 1. '/' 与 '\' 都视为路径分隔符，输出统一使用 '/'。
 * 2. 连续分隔符会被折叠，'.' 段会被忽略，'..' 段在规范路径中回退一级。
 * 3. 绝对路径以 '/' 开头；相对路径不保留结尾的 '/'.
 * 4. 空字符串保持为空字符串，不抛出异常。
 */
export class PathUtil {
  private static readonly SLASH: string = '/';
  private static readonly BACKSLASH: string = '\\';
  private static readonly DOT: string = '.';
  private static readonly DOT_DOT: string = '..';
  private static readonly ILLEGAL_FILE_NAME_CHARS: string = '<>:"/\\|?*';
  private static readonly MAX_UNIQUE_ATTEMPTS: number = 100000;
  private static readonly UNTITLED: string = 'untitled';

  /**
   * 规范化路径。
   *
   * 折叠重复分隔符、去掉 '.' 段、处理 '..' 回退，并统一使用 '/'。
   * 空字符串返回空字符串；无法继续回退的 '..' 会保留在相对路径开头。
   *
   * @param path 原始路径
   * @return string 规范化后的路径
   */
  public static normalize(path: string): string {
    if (path.length === 0) {
      return '';
    }
    const absolute: boolean = PathUtil.isSeparator(path.charAt(0));
    const rawSegments: Array<string> = PathUtil.rawSegments(path);
    const resolved: Array<string> = [];
    for (let index = 0; index < rawSegments.length; index++) {
      const segment: string = rawSegments[index];
      if (segment === PathUtil.DOT) {
        continue;
      }
      if (segment === PathUtil.DOT_DOT) {
        if (resolved.length > 0 && resolved[resolved.length - 1] !== PathUtil.DOT_DOT) {
          resolved.pop();
        } else if (!absolute) {
          resolved.push(PathUtil.DOT_DOT);
        }
        continue;
      }
      resolved.push(segment);
    }
    const joined: string = resolved.join(PathUtil.SLASH);
    if (absolute) {
      return PathUtil.SLASH + joined;
    }
    if (joined.length === 0) {
      return PathUtil.DOT;
    }
    return joined;
  }

  /**
   * 拼接多个路径片段并规范化。
   *
   * 空片段会被忽略；所有片段都为空时返回空字符串。
   *
   * @param parts 路径片段数组
   * @return string 拼接并规范化后的路径
   */
  public static join(parts: Array<string>): string {
    let combined: string = '';
    for (let index = 0; index < parts.length; index++) {
      const part: string = parts[index];
      if (part.length === 0) {
        continue;
      }
      if (combined.length === 0) {
        combined = part;
      } else {
        combined = combined + PathUtil.SLASH + part;
      }
    }
    if (combined.length === 0) {
      return '';
    }
    return PathUtil.normalize(combined);
  }

  /**
   * 返回路径所在的目录。
   *
   * 根目录返回 '/'；没有目录部分的相对路径返回 '.'；
   * 空字符串返回 '.'。
   *
   * @param path 原始路径
   * @return string 目录路径
   */
  public static dirname(path: string): string {
    const normalized: string = PathUtil.normalize(path);
    if (normalized.length === 0 || normalized === PathUtil.DOT) {
      return PathUtil.DOT;
    }
    if (normalized === PathUtil.SLASH) {
      return PathUtil.SLASH;
    }
    const slashIndex: number = normalized.lastIndexOf(PathUtil.SLASH);
    if (slashIndex < 0) {
      return PathUtil.DOT;
    }
    if (slashIndex === 0) {
      return PathUtil.SLASH;
    }
    return normalized.substring(0, slashIndex);
  }

  /**
   * 返回路径的最后一段（文件名）。
   *
   * 根目录、空字符串返回空字符串。
   *
   * @param path 原始路径
   * @return string 文件名
   */
  public static basename(path: string): string {
    const normalized: string = PathUtil.normalize(path);
    if (normalized.length === 0 || normalized === PathUtil.SLASH) {
      return '';
    }
    const slashIndex: number = normalized.lastIndexOf(PathUtil.SLASH);
    if (slashIndex < 0) {
      return normalized;
    }
    return normalized.substring(slashIndex + 1);
  }

  /**
   * 返回路径的扩展名（不含点）。
   *
   * 没有扩展名或隐藏文件（例如 ".gitignore"）返回空字符串。
   *
   * @param path 原始路径
   * @return string 扩展名
   */
  public static extname(path: string): string {
    const name: string = PathUtil.basename(path);
    const dotIndex: number = name.lastIndexOf(PathUtil.DOT);
    if (dotIndex <= 0) {
      return '';
    }
    return name.substring(dotIndex + 1);
  }

  /**
   * 去掉路径最后一段的扩展名。
   *
   * 扩展名为空时原样返回规范化后的路径。
   *
   * @param path 原始路径
   * @return string 去掉扩展名后的路径
   */
  public static stripExtension(path: string): string {
    const normalized: string = PathUtil.normalize(path);
    const extension: string = PathUtil.extname(normalized);
    if (extension.length === 0) {
      return normalized;
    }
    const cutIndex: number = normalized.length - extension.length - 1;
    if (cutIndex <= 0) {
      return normalized;
    }
    return normalized.substring(0, cutIndex);
  }

  /**
   * 替换路径最后一段的扩展名。
   *
   * 新扩展名可以不带头部的点；传空字符串表示去掉扩展名。
   * 路径没有文件名时原样返回。
   *
   * @param path 原始路径
   * @param extension 新扩展名（可带点）
   * @return string 替换扩展名后的路径
   */
  public static replaceExtension(path: string, extension: string): string {
    const normalized: string = PathUtil.normalize(path);
    if (normalized.length === 0 || normalized === PathUtil.SLASH || normalized === PathUtil.DOT) {
      return normalized;
    }
    const currentExtension: string = PathUtil.extname(normalized);
    let newExtension: string = extension;
    if (newExtension.length > 0 && newExtension.charAt(0) === PathUtil.DOT) {
      newExtension = newExtension.substring(1);
    }
    let stemEnd: number = normalized.length;
    if (currentExtension.length > 0) {
      stemEnd = normalized.length - currentExtension.length - 1;
    }
    if (stemEnd <= 0) {
      return normalized;
    }
    const stem: string = normalized.substring(0, stemEnd);
    if (newExtension.length === 0) {
      return stem;
    }
    return stem + PathUtil.DOT + newExtension;
  }

  /**
   * 判断路径是否为绝对路径。
   *
   * @param path 原始路径
   * @return boolean true 表示以 '/' 开头
   */
  public static isAbsolute(path: string): boolean {
    return path.length > 0 && PathUtil.isSeparator(path.charAt(0));
  }

  /**
   * 判断路径最后一段是否为隐藏文件或目录（以 '.' 开头且不是 '.'、'..'）。
   *
   * @param path 原始路径
   * @return boolean true 表示隐藏项
   */
  public static isHidden(path: string): boolean {
    const name: string = PathUtil.basename(path);
    if (name.length <= 1 || name.charAt(0) !== PathUtil.DOT) {
      return false;
    }
    return name !== PathUtil.DOT_DOT;
  }

  /**
   * 按规范化后的路径拆分目录段。
   *
   * 根路径返回空数组；相对路径可保留前导 '..' 段。
   *
   * @param path 原始路径
   * @return Array<string> 路径段数组
   */
  public static splitSegments(path: string): Array<string> {
    const normalized: string = PathUtil.normalize(path);
    if (normalized.length === 0 || normalized === PathUtil.DOT || normalized === PathUtil.SLASH) {
      return [];
    }
    let body: string = normalized;
    if (body.charAt(0) === PathUtil.SLASH) {
      body = body.substring(1);
    }
    return body.split(PathUtil.SLASH);
  }

  /**
   * 判断 child 是否位于 parent 目录之下（包含相等的情况）。
   *
   * 只做规范化后的段边界判断，"a/bc" 不属于 "a/b"。
   *
   * @param parent 父目录
   * @param child 子路径
   * @return boolean true 表示子路径位于父目录内
   */
  public static isSubPath(parent: string, child: string): boolean {
    const parentPath: string = PathUtil.normalize(parent);
    const childPath: string = PathUtil.normalize(child);
    if (parentPath.length === 0 || childPath.length === 0) {
      return false;
    }
    if (parentPath === childPath) {
      return true;
    }
    let prefix: string = parentPath;
    if (prefix.charAt(prefix.length - 1) !== PathUtil.SLASH) {
      prefix = prefix + PathUtil.SLASH;
    }
    return PathUtil.hasPrefix(childPath, prefix);
  }

  /**
   * 计算从 from 到 to 的相对路径。
   *
   * 两者绝对/相对属性不同或存在空路径时，直接返回规范化后的 to。
   * 完全相同时返回 '.'。
   *
   * @param from 起始路径
   * @param to 目标路径
   * @return string 相对路径
   */
  public static relative(from: string, to: string): string {
    const fromPath: string = PathUtil.normalize(from);
    const toPath: string = PathUtil.normalize(to);
    if (fromPath.length === 0 || toPath.length === 0) {
      return toPath;
    }
    if (PathUtil.isAbsolute(fromPath) !== PathUtil.isAbsolute(toPath)) {
      return toPath;
    }
    const fromSegments: Array<string> = PathUtil.splitSegments(fromPath);
    const toSegments: Array<string> = PathUtil.splitSegments(toPath);
    let common: number = 0;
    while (common < fromSegments.length && common < toSegments.length &&
      fromSegments[common] === toSegments[common]) {
      common++;
    }
    const parts: Array<string> = [];
    for (let index = common; index < fromSegments.length; index++) {
      parts.push(PathUtil.DOT_DOT);
    }
    for (let index = common; index < toSegments.length; index++) {
      parts.push(toSegments[index]);
    }
    if (parts.length === 0) {
      return PathUtil.DOT;
    }
    return parts.join(PathUtil.SLASH);
  }

  /**
   * 计算一组路径的最长公共目录。
   *
   * 路径列表为空、包含空路径或绝对路径与相对路径混用时返回空字符串。
   *
   * @param paths 路径列表
   * @return string 公共目录
   */
  public static commonDir(paths: Array<string>): string {
    if (paths.length === 0) {
      return '';
    }
    const first: string = PathUtil.normalize(paths[0]);
    if (first.length === 0) {
      return '';
    }
    const absolute: boolean = PathUtil.isAbsolute(first);
    let common: Array<string> = PathUtil.splitSegments(first);
    for (let index = 1; index < paths.length; index++) {
      const current: string = PathUtil.normalize(paths[index]);
      if (current.length === 0 || PathUtil.isAbsolute(current) !== absolute) {
        return '';
      }
      const segments: Array<string> = PathUtil.splitSegments(current);
      let keep: number = 0;
      while (keep < common.length && keep < segments.length && common[keep] === segments[keep]) {
        keep++;
      }
      common = common.slice(0, keep);
    }
    if (absolute) {
      return PathUtil.SLASH + common.join(PathUtil.SLASH);
    }
    if (common.length === 0) {
      return PathUtil.DOT;
    }
    return common.join(PathUtil.SLASH);
  }

  /**
   * 把反斜杠分隔符转换为正斜杠，不处理其他规范化。
   *
   * @param path 原始路径
   * @return string 仅替换分隔符后的路径
   */
  public static toForwardSlashes(path: string): string {
    let result: string = '';
    for (let index = 0; index < path.length; index++) {
      const ch: string = path.charAt(index);
      if (ch === PathUtil.BACKSLASH) {
        result += PathUtil.SLASH;
      } else {
        result += ch;
      }
    }
    return result;
  }

  /**
   * 把任意字符串转换为可用的文件名。
   *
   * 非法字符与控制字符替换为下划线，去掉首尾空白与末尾的点；
   * 结果为空、'.' 或 '..' 时返回 "untitled"。
   *
   * @param name 原始文件名
   * @return string 安全的文件名
   */
  public static sanitizeFileName(name: string): string {
    let result: string = '';
    for (let index = 0; index < name.length; index++) {
      const ch: string = name.charAt(index);
      const code: number = name.charCodeAt(index);
      const isControl: boolean = code < 32 || code === 127;
      if (isControl || PathUtil.ILLEGAL_FILE_NAME_CHARS.indexOf(ch) >= 0) {
        result += '_';
      } else {
        result += ch;
      }
    }
    result = result.trim();
    while (result.length > 0 && result.charAt(result.length - 1) === PathUtil.DOT) {
      result = result.substring(0, result.length - 1);
    }
    if (result.length === 0 || result === PathUtil.DOT || result === PathUtil.DOT_DOT) {
      return PathUtil.UNTITLED;
    }
    return result;
  }

  /**
   * 在已有文件名集合中生成不重复的文件名。
   *
   * 冲突时在主文件名后追加 " (序号)"，保留原扩展名；
   * 例如 "song.mp3" 冲突后依次尝试 "song (1).mp3"、"song (2).mp3"。
   *
   * @param existingNames 已存在的文件名集合（仅文件名）
   * @param candidate 候选文件名
   * @return string 不冲突的文件名
   */
  public static uniqueName(existingNames: Array<string>, candidate: string): string {
    if (candidate.length === 0) {
      return candidate;
    }
    if (existingNames.indexOf(candidate) < 0) {
      return candidate;
    }
    const dotIndex: number = candidate.lastIndexOf(PathUtil.DOT);
    const slashIndex: number = candidate.lastIndexOf(PathUtil.SLASH);
    let stem: string = candidate;
    let suffix: string = '';
    if (dotIndex > 0 && dotIndex > slashIndex + 1) {
      stem = candidate.substring(0, dotIndex);
      suffix = candidate.substring(dotIndex);
    }
    let counter: number = 1;
    while (counter <= PathUtil.MAX_UNIQUE_ATTEMPTS) {
      const name: string = stem + ' (' + counter.toString() + ')' + suffix;
      if (existingNames.indexOf(name) < 0) {
        return name;
      }
      counter++;
    }
    return candidate;
  }

  /**
   * 判断字符是否为路径分隔符。
   *
   * @param ch 单个字符
   * @return boolean true 表示 '/' 或 '\'
   */
  private static isSeparator(ch: string): boolean {
    return ch === PathUtil.SLASH || ch === PathUtil.BACKSLASH;
  }

  /**
   * 按分隔符拆分原始路径，忽略空段，不处理 '.' 与 '..'。
   *
   * @param path 原始路径
   * @return Array<string> 原始片段
   */
  private static rawSegments(path: string): Array<string> {
    const segments: Array<string> = [];
    let current: string = '';
    for (let index = 0; index < path.length; index++) {
      const ch: string = path.charAt(index);
      if (PathUtil.isSeparator(ch)) {
        if (current.length > 0) {
          segments.push(current);
          current = '';
        }
        continue;
      }
      current += ch;
    }
    if (current.length > 0) {
      segments.push(current);
    }
    return segments;
  }

  /**
   * 判断字符串是否以指定前缀开头。
   *
   * @param text 原字符串
   * @param prefix 前缀
   * @return boolean true 表示匹配
   */
  private static hasPrefix(text: string, prefix: string): boolean {
    if (prefix.length > text.length) {
      return false;
    }
    for (let index = 0; index < prefix.length; index++) {
      if (text.charAt(index) !== prefix.charAt(index)) {
        return false;
      }
    }
    return true;
  }
}
