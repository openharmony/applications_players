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
 * 纯字符串的轻量模板工具类（仅用于测试辅助）。
 *
 * 支持以下写法：
 * 1. 占位符 "{{key}}"：在键值表中查找并替换；键两侧的空白会被忽略。
 * 2. 默认值 "{{key|default}}"：键不存在时使用管道符后面的文本（原样保留）。
 * 3. 转义 "\{{"：输出字面量 "{{"，可以配合 escapeText 生成。
 * 4. 条件块 "{{#if flag}}...{{/if}}"：flag 为 true 时保留内部内容，否则删除；
 *    支持嵌套，由 renderConditional 处理。
 *
 * 模板工具不会递归展开被替换进去的值，也不会抛出异常；未闭合的占位符
 * 或条件块会原样保留。
 */

/**
 * 模板渲染与文本整理工具类。
 */
export class TemplateUtil {
  /**
   * 判断当前位置是否为转义的左花括号对。
   *
   * @param text 文本
   * @param index 当前下标
   * @return boolean true 表示转义的占位符起始标记
   */
  private static isEscapedOpen(text: string, index: number): boolean {
    return text.charAt(index) === '\\' && index + 2 < text.length &&
      text.charAt(index + 1) === '{' && text.charAt(index + 2) === '{';
  }

  /**
   * 判断当前位置是否为占位符起始标记。
   *
   * @param text 文本
   * @param index 当前下标
   * @return boolean true 表示占位符起始
   */
  private static isPlaceholderStart(text: string, index: number): boolean {
    return text.charAt(index) === '{' && index + 1 < text.length &&
      text.charAt(index + 1) === '{';
  }

  /**
   * 判断占位符内部文本是否为可渲染内容。
   *
   * @param inner 占位符内部文本
   * @return boolean true 表示普通占位符
   */
  private static isPlaceholderInner(inner: string): boolean {
    const trimmed: string = inner.trim();
    return trimmed.length > 0 && trimmed.charAt(0) !== '#' && trimmed.charAt(0) !== '/';
  }

  /**
   * 提取占位符的键名。
   *
   * @param inner 占位符内部文本
   * @return string 去空白后的键名
   */
  private static placeholderKey(inner: string): string {
    const pipeIndex: number = inner.indexOf('|');
    const rawKey: string = pipeIndex >= 0 ? inner.substring(0, pipeIndex) : inner;
    return rawKey.trim();
  }
  /**
   * 渲染模板中的 "{{key}}" 与 "{{key|default}}" 占位符。
   *
   * 键存在时使用对应的值（空字符串也会替换）；键不存在时，带默认值的占位符
   * 替换为默认值，否则根据 keepMissing 决定保留原占位符还是替换为空字符串。
   * 条件块标记（"{{#if ...}}"、"{{/if}}"）会被原样保留，留给 renderConditional。
   *
   * @param template 模板文本
   * @param values 键值表
   * @param keepMissing 键不存在且无默认值时的处理：true 保留占位符，false 替换为空
   * @return string 渲染后的文本
   */
  public static render(template: string, values: Map<string, string>, keepMissing: boolean = true): string {
    let result: string = '';
    let index: number = 0;
    while (index < template.length) {
      if (TemplateUtil.isEscapedOpen(template, index)) {
        result += '{{';
        index += 3;
        continue;
      }
      if (!TemplateUtil.isPlaceholderStart(template, index)) {
        result += template.charAt(index);
        index++;
        continue;
      }
      const closeIndex: number = template.indexOf('}}', index + 2);
      if (closeIndex < 0) {
        result += template.substring(index);
        break;
      }
      const inner: string = template.substring(index + 2, closeIndex);
      result += TemplateUtil.renderPlaceholder(inner, values, keepMissing);
      index = closeIndex + 2;
    }
    return result;
  }

  /**
   * 渲染单个占位符文本；条件块标记、空键与无法解析的内容原样返回。
   *
   * @param inner 占位符内部文本
   * @param values 键值表
   * @param keepMissing 键不存在且无默认值时是否保留占位符
   * @return string 替换结果
   */
  private static renderPlaceholder(inner: string, values: Map<string, string>, keepMissing: boolean): string {
    if (!TemplateUtil.isPlaceholderInner(inner)) {
      return '{{' + inner + '}}';
    }
    const key: string = TemplateUtil.placeholderKey(inner);
    if (key.length === 0) {
      return '{{' + inner + '}}';
    }
    const value: string | undefined = values.get(key);
    if (value !== undefined) {
      return value;
    }
    const pipeIndex: number = inner.indexOf('|');
    if (pipeIndex >= 0) {
      return inner.substring(pipeIndex + 1);
    }
    if (keepMissing) {
      return '{{' + inner + '}}';
    }
    return '';
  }

  /**
   * 对多个键值表逐个渲染同一模板并用分隔符连接。
   *
   * @param template 模板文本
   * @param items 键值表列表
   * @param separator 各渲染结果之间的分隔符，默认空字符串
   * @param keepMissing 缺失键是否保留占位符，默认 true
   * @return string 连接后的渲染结果
   */
  public static renderEach(template: string, items: Array<Map<string, string>>,
    separator: string = '', keepMissing: boolean = true): string {
    const rendered: Array<string> = [];
    for (let index = 0; index < items.length; index++) {
      rendered.push(TemplateUtil.render(template, items[index], keepMissing));
    }
    return rendered.join(separator);
  }

  /**
   * 处理条件块 "{{#if flag}}...{{/if}}"。
   *
   * flag 为 true 时保留内部内容并递归处理嵌套条件块，否则整体删除。
   * 条件块可以嵌套；缺少 "{{/if}}" 的块会从起始标记处原样保留。
   *
   * @param template 模板文本
   * @param flags 条件标记表，只有值为 true 时保留内部内容
   * @return string 处理后的文本
   */
  public static renderConditional(template: string, flags: Map<string, boolean>): string {
    return TemplateUtil.processConditionals(template, flags);
  }

  /**
   * 提取模板中所有占位符的键名（去重，按首次出现顺序）。
   *
   * 会忽略转义的 "\{{"、条件块标记与空键占位符；默认值不包含在键名中。
   *
   * @param template 模板文本
   * @return Array<string> 键名列表
   */
  public static extractKeys(template: string): Array<string> {
    const keys: Array<string> = [];
    let index: number = 0;
    while (index < template.length) {
      if (TemplateUtil.isEscapedOpen(template, index)) {
        index += 3;
        continue;
      }
      if (!TemplateUtil.isPlaceholderStart(template, index)) {
        index++;
        continue;
      }
      const closeIndex: number = template.indexOf('}}', index + 2);
      if (closeIndex < 0) {
        break;
      }
      const inner: string = template.substring(index + 2, closeIndex);
      if (TemplateUtil.isPlaceholderInner(inner)) {
        const key: string = TemplateUtil.placeholderKey(inner);
        if (key.length > 0 && keys.indexOf(key) < 0) {
          keys.push(key);
        }
      }
      index = closeIndex + 2;
    }
    return keys;
  }

  /**
   * 提取条件块中引用的条件名（去重，按首次出现顺序）。
   *
   * @param template 模板文本
   * @return Array<string> 条件名列表
   */
  public static extractConditionalKeys(template: string): Array<string> {
    const keys: Array<string> = [];
    const openPrefix: string = '{{#if ';
    let index: number = 0;
    while (index < template.length) {
      const start: number = template.indexOf(openPrefix, index);
      if (start < 0) {
        break;
      }
      const headerEnd: number = template.indexOf('}}', start + openPrefix.length);
      if (headerEnd < 0) {
        break;
      }
      const key: string = template.substring(start + openPrefix.length, headerEnd).trim();
      if (key.length > 0 && keys.indexOf(key) < 0) {
        keys.push(key);
      }
      index = headerEnd + 2;
    }
    return keys;
  }

  /**
   * 判断模板中是否存在指定键的占位符。
   *
   * @param template 模板文本
   * @param key 键名
   * @return boolean true 表示存在
   */
  public static hasPlaceholder(template: string, key: string): boolean {
    return TemplateUtil.extractKeys(template).indexOf(key) >= 0;
  }

  /**
   * 统计模板中的占位符数量（不去重，忽略条件块标记与转义）。
   *
   * @param template 模板文本
   * @return number 占位符数量
   */
  public static countPlaceholders(template: string): number {
    let count: number = 0;
    let index: number = 0;
    while (index < template.length) {
      if (TemplateUtil.isEscapedOpen(template, index)) {
        index += 3;
        continue;
      }
      if (!TemplateUtil.isPlaceholderStart(template, index)) {
        index++;
        continue;
      }
      const closeIndex: number = template.indexOf('}}', index + 2);
      if (closeIndex < 0) {
        break;
      }
      const inner: string = template.substring(index + 2, closeIndex);
      if (TemplateUtil.isPlaceholderInner(inner) && TemplateUtil.placeholderKey(inner).length > 0) {
        count++;
      }
      index = closeIndex + 2;
    }
    return count;
  }

  /**
   * 转义文本中的 "{{"，使其不会被当作占位符解析。
   *
   * @param text 原始文本
   * @return string 转义后的文本
   */
  public static escapeText(text: string): string {
    let result: string = '';
    let cursor: number = 0;
    while (cursor < text.length) {
      const position: number = text.indexOf('{{', cursor);
      if (position < 0) {
        result += text.substring(cursor);
        break;
      }
      result += text.substring(cursor, position) + '\\{{';
      cursor = position + 2;
    }
    return result;
  }

  /**
   * 给文本的每个非空行加上前缀。
   *
   * 空行保持为空，行与行之间用 '\n' 连接，末尾换行会被保留。
   *
   * @param text 原始文本
   * @param prefix 每行前缀
   * @return string 加前缀后的文本
   */
  public static indent(text: string, prefix: string): string {
    if (text.length === 0) {
      return '';
    }
    const lines: Array<string> = text.split('\n');
    const result: Array<string> = [];
    for (let index = 0; index < lines.length; index++) {
      if (lines[index].length === 0) {
        result.push('');
      } else {
        result.push(prefix + lines[index]);
      }
    }
    return result.join('\n');
  }

  /**
   * 截断文本到指定长度，超出部分用后缀替代。
   *
   * @param text 原始文本
   * @param maxLength 最大长度，小于等于 0 时返回空字符串
   * @param suffix 省略后缀，默认 "..."
   * @return string 截断后的文本
   */
  public static truncate(text: string, maxLength: number, suffix: string = '...'): string {
    if (maxLength <= 0) {
      return '';
    }
    if (text.length <= maxLength) {
      return text;
    }
    if (suffix.length >= maxLength) {
      return text.substring(0, maxLength);
    }
    return text.substring(0, maxLength - suffix.length) + suffix;
  }

  /**
   * 递归处理条件块。
   *
   * @param text 待处理文本
   * @param flags 条件标记表
   * @return string 处理后的文本
   */
  private static processConditionals(text: string, flags: Map<string, boolean>): string {
    const openPrefix: string = '{{#if ';
    const closeTag: string = '{{/if}}';
    let result: string = '';
    let cursor: number = 0;
    while (cursor < text.length) {
      const start: number = text.indexOf(openPrefix, cursor);
      if (start < 0) {
        result += text.substring(cursor);
        break;
      }
      result += text.substring(cursor, start);
      const headerEnd: number = text.indexOf('}}', start + openPrefix.length);
      if (headerEnd < 0) {
        result += text.substring(start);
        break;
      }
      const key: string = text.substring(start + openPrefix.length, headerEnd).trim();
      const end: number = TemplateUtil.findConditionalEnd(text, headerEnd + 2);
      if (key.length === 0 || end < 0) {
        result += text.substring(start);
        break;
      }
      const inner: string = text.substring(headerEnd + 2, end);
      const flag: boolean | undefined = flags.get(key);
      if (flag === true) {
        result += TemplateUtil.processConditionals(inner, flags);
      }
      cursor = end + closeTag.length;
    }
    return result;
  }

  /**
   * 查找与起始条件块匹配的 "{{/if}}" 位置，支持嵌套。
   *
   * @param text 文本
   * @param fromIndex 条件块内部起始下标
   * @return number 匹配的 "{{/if}}" 起始下标，未找到返回 -1
   */
  private static findConditionalEnd(text: string, fromIndex: number): number {
    const openPrefix: string = '{{#if ';
    const closeTag: string = '{{/if}}';
    let depth: number = 1;
    let index: number = fromIndex;
    while (index < text.length) {
      const nextOpen: number = text.indexOf(openPrefix, index);
      const nextClose: number = text.indexOf(closeTag, index);
      if (nextClose < 0) {
        return -1;
      }
      if (nextOpen >= 0 && nextOpen < nextClose) {
        depth++;
        index = nextOpen + openPrefix.length;
        continue;
      }
      depth--;
      if (depth === 0) {
        return nextClose;
      }
      index = nextClose + closeTag.length;
    }
    return -1;
  }
}
