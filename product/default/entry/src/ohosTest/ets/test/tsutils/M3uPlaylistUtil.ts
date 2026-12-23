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
 * 纯字符串的 M3U/M3U8 播放列表文本工具类（仅用于测试辅助）。
 *
 * 不访问网络与文件，只负责播放列表文本与对象之间的转换。约定如下：
 * 1. 以 '#' 开头的行是注释或指令；只有非 '#' 开头的行才视为媒体地址。
 * 2. 支持 '#EXTM3U'、'#EXT-X-VERSION'、'#EXTINF' 与 '#EXT-X-STREAM-INF'。
 * 3. 属性采用 key=value 形式，值可以用双引号包裹，引号内支持反斜杠转义。
 * 4. 解析失败不会抛出异常，未知指令会被忽略。
 */

/**
 * M3U 扩展属性集合，保持插入顺序。
 */
export class M3uAttributes {
  private keys: Array<string> = [];
  private values: Array<string> = [];

  /**
   * 设置属性值，已存在时覆盖原值。
   *
   * @param key 属性名
   * @param value 属性值
   */
  public set(key: string, value: string): void {
    const index: number = this.keys.indexOf(key);
    if (index >= 0) {
      this.values[index] = value;
      return;
    }
    this.keys.push(key);
    this.values.push(value);
  }

  /**
   * 读取属性值，不存在时返回空字符串。
   *
   * @param key 属性名
   * @return string 属性值
   */
  public get(key: string): string {
    const index: number = this.keys.indexOf(key);
    if (index < 0) {
      return '';
    }
    return this.values[index];
  }

  /**
   * 判断属性是否存在。
   *
   * @param key 属性名
   * @return boolean true 表示存在
   */
  public has(key: string): boolean {
    return this.keys.indexOf(key) >= 0;
  }

  /**
   * 删除指定属性。
   *
   * @param key 属性名
   * @return boolean true 表示原先存在并已删除
   */
  public remove(key: string): boolean {
    const index: number = this.keys.indexOf(key);
    if (index < 0) {
      return false;
    }
    this.keys.splice(index, 1);
    this.values.splice(index, 1);
    return true;
  }

  /**
   * 返回属性数量。
   *
   * @return number 属性数量
   */
  public size(): number {
    return this.keys.length;
  }

  /**
   * 判断是否没有任何属性。
   *
   * @return boolean true 表示为空
   */
  public isEmpty(): boolean {
    return this.keys.length === 0;
  }

  /**
   * 返回属性名列表的浅拷贝。
   *
   * @return Array<string> 属性名列表
   */
  public getKeys(): Array<string> {
    return this.keys.slice();
  }

  /**
   * 返回属性值列表的浅拷贝。
   *
   * @return Array<string> 属性值列表
   */
  public getValues(): Array<string> {
    return this.values.slice();
  }

  /**
   * 复制全部属性。
   *
   * @return M3uAttributes 新的属性集合
   */
  public copy(): M3uAttributes {
    const result: M3uAttributes = new M3uAttributes();
    for (let index = 0; index < this.keys.length; index++) {
      result.set(this.keys[index], this.values[index]);
    }
    return result;
  }

  /**
   * 合并另一个属性集合，同名属性以另一个集合为准。
   *
   * @param other 另一个属性集合
   */
  public merge(other: M3uAttributes): void {
    for (let index = 0; index < other.keys.length; index++) {
      this.set(other.keys[index], other.values[index]);
    }
  }

  /**
   * 序列化为 "key=value" 文本，默认用逗号分隔。
   *
   * 值包含空白、逗号、引号或等号时会自动加双引号并转义。
   *
   * @param separator 属性之间的分隔符，默认 ','
   * @return string 序列化文本
   */
  public format(separator: string = ','): string {
    const parts: Array<string> = [];
    for (let index = 0; index < this.keys.length; index++) {
      parts.push(this.keys[index] + '=' + M3uAttributes.quoteValue(this.values[index]));
    }
    return parts.join(separator);
  }

  /**
   * 判断属性值是否需要加引号。
   *
   * @param value 属性值
   * @return boolean true 表示需要加引号
   */
  public static needsQuotes(value: string): boolean {
    if (value.length === 0) {
      return true;
    }
    for (let index = 0; index < value.length; index++) {
      const ch: string = value.charAt(index);
      if (ch === ' ' || ch === '\t' || ch === ',' || ch === '"' || ch === '=' ||
        ch === ';' || ch === '\n' || ch === '\r') {
        return true;
      }
    }
    return false;
  }

  /**
   * 把属性值转义并加双引号（需要时）。
   *
   * @param value 原始属性值
   * @return string 转义后的属性值
   */
  public static quoteValue(value: string): string {
    if (!M3uAttributes.needsQuotes(value)) {
      return value;
    }
    let escaped: string = '';
    for (let index = 0; index < value.length; index++) {
      const ch: string = value.charAt(index);
      if (ch === '"' || ch === '\\') {
        escaped += '\\' + ch;
      } else {
        escaped += ch;
      }
    }
    return '"' + escaped + '"';
  }
}

/**
 * M3U 播放列表中的一个条目。
 */
export class M3uEntry {
  public location: string = '';
  public title: string = '';
  public duration: number = -1;
  public attributes: M3uAttributes = new M3uAttributes();
  public isStream: boolean = false;

  constructor(location: string = '', title: string = '', duration: number = -1) {
    this.location = location;
    this.title = title;
    this.duration = duration;
  }
}

/**
 * M3U 播放列表对象。
 */
export class M3uPlaylist {
  public header: string = '';
  public version: number = 0;
  public isMaster: boolean = false;
  public entries: Array<M3uEntry> = [];

  /**
   * 返回条目数量。
   *
   * @return number 条目数量
   */
  public count(): number {
    return this.entries.length;
  }

  /**
   * 判断列表是否没有任何条目。
   *
   * @return boolean true 表示为空
   */
  public isEmpty(): boolean {
    return this.entries.length === 0;
  }

  /**
   * 返回所有条目的地址列表。
   *
   * @return Array<string> 地址列表
   */
  public getLocations(): Array<string> {
    const result: Array<string> = [];
    for (let index = 0; index < this.entries.length; index++) {
      result.push(this.entries[index].location);
    }
    return result;
  }

  /**
   * 累加所有条目的有效时长（大于 0 的时长）。
   *
   * @return number 总时长
   */
  public getTotalDuration(): number {
    let total: number = 0;
    for (let index = 0; index < this.entries.length; index++) {
      const duration: number = this.entries[index].duration;
      if (Number.isFinite(duration) && duration > 0) {
        total += duration;
      }
    }
    return total;
  }

  /**
   * 按地址查找第一个条目。
   *
   * @param location 媒体地址
   * @return M3uEntry | null 找到的条目，未找到返回 null
   */
  public findFirst(location: string): M3uEntry | null {
    for (let index = 0; index < this.entries.length; index++) {
      if (this.entries[index].location === location) {
        return this.entries[index];
      }
    }
    return null;
  }

  /**
   * 追加一个条目。
   *
   * @param entry 条目
   */
  public addEntry(entry: M3uEntry): void {
    this.entries.push(entry);
  }
}

/**
 * M3U/M3U8 文本解析与生成工具类。
 */
export class M3uPlaylistUtil {
  /**
   * 解析 M3U/M3U8 文本为播放列表对象。
   *
   * 支持 #EXTM3U、#EXT-X-VERSION、#EXTINF 与 #EXT-X-STREAM-INF；
   * 未知指令与普通注释会被忽略。空文本返回空列表。
   *
   * @param text 播放列表文本
   * @return M3uPlaylist 播放列表对象
   */
  public static parse(text: string): M3uPlaylist {
    const playlist: M3uPlaylist = new M3uPlaylist();
    const lines: Array<string> = M3uPlaylistUtil.splitLines(text);
    const extInfPrefix: string = '#EXTINF:';
    const streamInfPrefix: string = '#EXT-X-STREAM-INF:';
    const versionPrefix: string = '#EXT-X-VERSION:';
    let pendingTitle: string = '';
    let pendingDuration: number = -1;
    let pendingAttributes: M3uAttributes = new M3uAttributes();
    let hasExtInf: boolean = false;
    let pendingStream: boolean = false;
    let pendingStreamAttributes: M3uAttributes = new M3uAttributes();
    for (let index = 0; index < lines.length; index++) {
      const line: string = lines[index].trim();
      if (line.length === 0) {
        continue;
      }
      if (line === '#EXTM3U') {
        playlist.header = line;
        continue;
      }
      if (line.indexOf(versionPrefix) === 0) {
        const versionText: string = line.substring(versionPrefix.length).trim();
        const version: number = Number(versionText);
        if (Number.isFinite(version) && version >= 0) {
          playlist.version = Math.floor(version);
        }
        continue;
      }
      if (line.indexOf(streamInfPrefix) === 0) {
        playlist.isMaster = true;
        pendingStream = true;
        pendingStreamAttributes = M3uPlaylistUtil.parseAttributeText(
          line.substring(streamInfPrefix.length), ',');
        continue;
      }
      if (line.indexOf(extInfPrefix) === 0) {
        const parsed: M3uEntry = new M3uEntry();
        M3uPlaylistUtil.parseExtInf(line, parsed);
        pendingTitle = parsed.title;
        pendingDuration = parsed.duration;
        pendingAttributes = parsed.attributes;
        hasExtInf = true;
        continue;
      }
      if (line.charAt(0) === '#') {
        continue;
      }
      const entry: M3uEntry = new M3uEntry(line, pendingTitle, pendingDuration);
      if (pendingStream) {
        entry.isStream = true;
        entry.attributes.merge(pendingStreamAttributes);
      }
      if (hasExtInf) {
        entry.attributes.merge(pendingAttributes);
      }
      playlist.entries.push(entry);
      pendingTitle = '';
      pendingDuration = -1;
      pendingAttributes = new M3uAttributes();
      hasExtInf = false;
      pendingStream = false;
      pendingStreamAttributes = new M3uAttributes();
    }
    return playlist;
  }

  /**
   * 把播放列表对象生成 M3U 文本。
   *
   * 默认输出 '#EXTM3U' 头；播放列表带有 version 时输出 '#EXT-X-VERSION'。
   * 每行之间使用 '\n' 分隔，末尾不追加多余换行。
   *
   * @param playlist 播放列表对象
   * @param includeHeader 是否输出头部，默认 true
   * @return string M3U 文本
   */
  public static generate(playlist: M3uPlaylist, includeHeader: boolean = true): string {
    const lines: Array<string> = [];
    if (includeHeader) {
      lines.push(playlist.header.length > 0 ? playlist.header : '#EXTM3U');
      if (playlist.version > 0) {
        lines.push('#EXT-X-VERSION:' + playlist.version.toString());
      }
    }
    for (let index = 0; index < playlist.entries.length; index++) {
      const entry: M3uEntry = playlist.entries[index];
      if (entry.isStream) {
        const streamAttributes: string = entry.attributes.format(',');
        if (streamAttributes.length > 0) {
          lines.push('#EXT-X-STREAM-INF:' + streamAttributes);
        } else {
          lines.push('#EXT-X-STREAM-INF:');
        }
      } else {
        const attributes: string = entry.attributes.format(' ');
        let line: string = '#EXTINF:' + entry.duration.toString();
        if (attributes.length > 0) {
          line += ' ' + attributes;
        }
        line += ',' + entry.title;
        lines.push(line);
      }
      lines.push(entry.location);
    }
    return lines.join('\n');
  }

  /**
   * 判断文本是否像 M3U 播放列表（第一个非空行是 #EXTM3U，忽略大小写）。
   *
   * @param text 文本
   * @return boolean true 表示是 M3U 文本
   */
  public static isM3uText(text: string): boolean {
    const lines: Array<string> = M3uPlaylistUtil.splitLines(text);
    for (let index = 0; index < lines.length; index++) {
      const line: string = lines[index].trim();
      if (line.length === 0) {
        continue;
      }
      return line.toUpperCase() === '#EXTM3U';
    }
    return false;
  }

  /**
   * 解析属性文本为属性集合。
   *
   * 例如 'tvg-id="ch1" group-title="News"' 或
   * 'BANDWIDTH=1280000,RESOLUTION=640x360,CODECS="avc1,mp4a"'。
   * 引号内的分隔符与反斜杠转义会被正确处理，格式错误的片段会被跳过。
   *
   * @param text 属性文本
   * @param separator 属性分隔符，' ' 表示按空白分隔，',' 表示按逗号分隔
   * @return M3uAttributes 属性集合
   */
  public static parseAttributeText(text: string, separator: string = ' '): M3uAttributes {
    const attributes: M3uAttributes = new M3uAttributes();
    const commaMode: boolean = separator === ',';
    let index: number = 0;
    while (index < text.length) {
      while (index < text.length && M3uPlaylistUtil.isAttributeSeparator(text.charAt(index), commaMode)) {
        index++;
      }
      if (index >= text.length) {
        break;
      }
      let key: string = '';
      while (index < text.length) {
        const ch: string = text.charAt(index);
        if (ch === '=' || ch === '"' || M3uPlaylistUtil.isAttributeSeparator(ch, commaMode)) {
          break;
        }
        key += ch;
        index++;
      }
      if (key.length === 0 || index >= text.length || text.charAt(index) !== '=') {
        while (index < text.length && !M3uPlaylistUtil.isAttributeSeparator(text.charAt(index), commaMode)) {
          index++;
        }
        continue;
      }
      index++;
      let value: string = '';
      if (index < text.length && text.charAt(index) === '"') {
        index++;
        while (index < text.length) {
          const ch: string = text.charAt(index);
          if (ch === '\\' && index + 1 < text.length) {
            value += text.charAt(index + 1);
            index += 2;
            continue;
          }
          if (ch === '"') {
            index++;
            break;
          }
          value += ch;
          index++;
        }
        while (index < text.length && !M3uPlaylistUtil.isAttributeSeparator(text.charAt(index), commaMode)) {
          index++;
        }
      } else {
        while (index < text.length) {
          const ch: string = text.charAt(index);
          if (M3uPlaylistUtil.isAttributeSeparator(ch, commaMode)) {
            break;
          }
          value += ch;
          index++;
        }
      }
      attributes.set(key, value);
    }
    return attributes;
  }

  /**
   * 返回去重后的播放列表副本，相同地址只保留第一个条目。
   *
   * @param playlist 原播放列表
   * @return M3uPlaylist 去重后的新播放列表
   */
  public static deduplicate(playlist: M3uPlaylist): M3uPlaylist {
    const result: M3uPlaylist = new M3uPlaylist();
    result.header = playlist.header;
    result.version = playlist.version;
    result.isMaster = playlist.isMaster;
    const seen: Array<string> = [];
    for (let index = 0; index < playlist.entries.length; index++) {
      const entry: M3uEntry = playlist.entries[index];
      if (seen.indexOf(entry.location) >= 0) {
        continue;
      }
      seen.push(entry.location);
      result.entries.push(entry);
    }
    return result;
  }

  /**
   * 统计文本中的条目数量。
   *
   * @param text 播放列表文本
   * @return number 条目数量
   */
  public static countEntries(text: string): number {
    return M3uPlaylistUtil.parse(text).entries.length;
  }

  /**
   * 把文本按 '\r\n'、'\n'、'\r' 拆分为行数组。
   *
   * @param text 原文本
   * @return Array<string> 行数组
   */
  private static splitLines(text: string): Array<string> {
    const lines: Array<string> = [];
    let current: string = '';
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      if (ch === '\r') {
        if (index + 1 < text.length && text.charAt(index + 1) === '\n') {
          index++;
        }
        lines.push(current);
        current = '';
        continue;
      }
      if (ch === '\n') {
        lines.push(current);
        current = '';
        continue;
      }
      current += ch;
    }
    lines.push(current);
    return lines;
  }

  /**
   * 解析 #EXTINF 行，把时长、属性与标题写入 entry。
   *
   * @param line 完整的 #EXTINF 行
   * @param entry 用于承载解析结果的条目
   */
  private static parseExtInf(line: string, entry: M3uEntry): void {
    const prefix: string = '#EXTINF:';
    const rest: string = line.substring(prefix.length);
    const commaIndex: number = M3uPlaylistUtil.findCommaOutsideQuotes(rest);
    let params: string = rest;
    let title: string = '';
    if (commaIndex >= 0) {
      params = rest.substring(0, commaIndex);
      title = rest.substring(commaIndex + 1).trim();
    }
    entry.title = title;
    let durationEnd: number = 0;
    while (durationEnd < params.length && !M3uPlaylistUtil.isSpace(params.charAt(durationEnd))) {
      durationEnd++;
    }
    const durationText: string = params.substring(0, durationEnd).trim();
    if (durationText.length > 0) {
      const duration: number = Number(durationText);
      if (Number.isFinite(duration)) {
        entry.duration = duration;
      }
    }
    let attributeStart: number = durationEnd;
    while (attributeStart < params.length && M3uPlaylistUtil.isSpace(params.charAt(attributeStart))) {
      attributeStart++;
    }
    if (attributeStart < params.length) {
      entry.attributes = M3uPlaylistUtil.parseAttributeText(params.substring(attributeStart), ' ');
    }
  }

  /**
   * 查找不在双引号内的第一个逗号位置。
   *
   * @param text 文本
   * @return number 逗号下标，未找到返回 -1
   */
  private static findCommaOutsideQuotes(text: string): number {
    let inQuotes: boolean = false;
    for (let index = 0; index < text.length; index++) {
      const ch: string = text.charAt(index);
      if (ch === '\\' && inQuotes && index + 1 < text.length) {
        index++;
        continue;
      }
      if (ch === '"') {
        inQuotes = !inQuotes;
        continue;
      }
      if (ch === ',' && !inQuotes) {
        return index;
      }
    }
    return -1;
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
   * 判断字符是否为属性分隔符。
   *
   * @param ch 单个字符
   * @param commaMode true 表示逗号模式，仅逗号与空白是分隔符
   * @return boolean true 表示分隔符
   */
  private static isAttributeSeparator(ch: string, commaMode: boolean): boolean {
    if (M3uPlaylistUtil.isSpace(ch)) {
      return true;
    }
    return commaMode && ch === ',';
  }
}
