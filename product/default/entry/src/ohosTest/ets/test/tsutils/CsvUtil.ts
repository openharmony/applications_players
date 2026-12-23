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
 * 纯字符串的 CSV 文本工具类（仅用于测试辅助）。
 *
 * 按 RFC 4180 的常见约定处理：
 * 1. 字段可用双引号包裹，引号内的分隔符与换行属于字段内容。
 * 2. 字段内的双引号用两个连续双引号("")表示。
 * 3. 行结束符支持 "\r\n"、"\n" 与 "\r"。
 * 4. 末尾换行不会产生多余的空行；未闭合的引号按宽松方式处理，不抛出异常。
 * 5. 分隔符必须是单个字符，否则回退为逗号。
 */

/**
 * 带引号字段的扫描结果。
 */
class CsvFieldResult {
  value: string = '';
  nextIndex: number = 0;

  constructor(value: string, nextIndex: number) {
    this.value = value;
    this.nextIndex = nextIndex;
  }
}

/**
 * CSV 解析、生成与查询工具类。
 */

export class CsvUtil {
  /**
   * 解析 CSV 文本为二维字符串数组。
   *
   * 空文本返回空数组；仅包含一个分隔符的文本（如 ","）返回一行两个空字段；
   * 形如 "\"\"" 的单个空字段行返回 [[""]]。
   *
   * @param text CSV 文本
   * @param delimiter 字段分隔符，默认 ','
   * @return Array<Array<string>> 行数组，每行是字段数组
   */
  public static parse(text: string, delimiter: string = ','): Array<Array<string>> {
    const separator: string = CsvUtil.normalizeDelimiter(delimiter);
    const rows: Array<Array<string>> = [];
    let row: Array<string> = [];
    let field: string = '';
    let recordTouched: boolean = false;
    let index: number = 0;
    while (index < text.length) {
      const ch: string = text.charAt(index);
      if (ch === '"' && field.length === 0) {
        recordTouched = true;
        const quoted: CsvFieldResult = CsvUtil.readQuotedField(text, index + 1);
        field += quoted.value;
        index = quoted.nextIndex;
        continue;
      }
      if (ch === separator) {
        row.push(field);
        field = '';
        index++;
        continue;
      }
      if (ch === '\r' || ch === '\n') {
        index = CsvUtil.skipNewline(text, index);
        row.push(field);
        field = '';
        rows.push(row);
        row = [];
        recordTouched = false;
        continue;
      }
      field += ch;
      index++;
    }
    if (field.length > 0 || row.length > 0 || recordTouched) {
      row.push(field);
      rows.push(row);
    }
    return rows;
  }

  /**
   * 读取引号字段内容，支持两个连续引号表示一个引号。
   *
   * @param text 文本
   * @param start 开引号之后的下标
   * @return CsvFieldResult 字段值与下一个扫描位置
   */
  private static readQuotedField(text: string, start: number): CsvFieldResult {
    let index: number = start;
    let value: string = '';
    while (index < text.length) {
      const ch: string = text.charAt(index);
      if (ch === '"') {
        if (CsvUtil.isEscapedQuote(text, index)) {
          value += '"';
          index += 2;
          continue;
        }
        return new CsvFieldResult(value, index + 1);
      }
      value += ch;
      index++;
    }
    return new CsvFieldResult(value, index);
  }

  /**
   * 判断当前位置的引号是否与下一个引号组成转义。
   *
   * @param text 文本
   * @param index 引号下标
   * @return boolean true 表示两个连续引号
   */
  private static isEscapedQuote(text: string, index: number): boolean {
    return index + 1 < text.length && text.charAt(index + 1) === '"';
  }

  /**
   * 跳过 CRLF 或单个换行符，返回下一行的起始下标。
   *
   * @param text 文本
   * @param index 换行符下标
   * @return number 下一行的起始下标
   */
  private static skipNewline(text: string, index: number): number {
    if (text.charAt(index) === '\r' && index + 1 < text.length &&
      text.charAt(index + 1) === '\n') {
      return index + 2;
    }
    return index + 1;
  }

  /**
   * 解析单行 CSV 文本，返回第一行的字段数组。
   *
   * @param line 单行文本
   * @param delimiter 字段分隔符，默认 ','
   * @return Array<string> 字段数组，空文本返回空数组
   */
  public static parseLine(line: string, delimiter: string = ','): Array<string> {
    const rows: Array<Array<string>> = CsvUtil.parse(line, delimiter);
    if (rows.length === 0) {
      return [];
    }
    return rows[0];
  }

  /**
   * 把二维字符串数组格式化为 CSV 文本。
   *
   * 行之间使用 lineEnding 连接，末尾不追加换行；单字段空行会用 "\"\"" 保留。
   * 字段含分隔符、双引号、换行或首尾空白时自动加双引号，内部双引号翻倍。
   *
   * @param rows 行数组
   * @param delimiter 字段分隔符，默认 ','
   * @param lineEnding 行结束符，默认 '\n'
   * @return string CSV 文本
   */
  public static format(rows: Array<Array<string>>, delimiter: string = ',', lineEnding: string = '\n'): string {
    const separator: string = CsvUtil.normalizeDelimiter(delimiter);
    const lines: Array<string> = [];
    for (let rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      const row: Array<string> = rows[rowIndex];
      const fields: Array<string> = [];
      for (let fieldIndex = 0; fieldIndex < row.length; fieldIndex++) {
        fields.push(CsvUtil.escapeField(row[fieldIndex], separator, row.length === 1));
      }
      lines.push(fields.join(separator));
    }
    return lines.join(lineEnding);
  }

  /**
   * 判断字段是否需要加双引号。
   *
   * 字段为空时返回 false（是否需要保留由 escapeField 的 forceQuote 参数决定）。
   * 字段含分隔符、双引号、回车、换行或首尾空白时返回 true。
   *
   * @param field 字段文本
   * @param delimiter 字段分隔符
   * @return boolean true 表示需要加引号
   */
  public static needsQuotes(field: string, delimiter: string = ','): boolean {
    if (field.length === 0) {
      return false;
    }
    const separator: string = CsvUtil.normalizeDelimiter(delimiter);
    const first: string = field.charAt(0);
    const last: string = field.charAt(field.length - 1);
    if (first === ' ' || first === '\t' || last === ' ' || last === '\t') {
      return true;
    }
    for (let index = 0; index < field.length; index++) {
      const ch: string = field.charAt(index);
      if (ch === separator || ch === '"' || ch === '\r' || ch === '\n') {
        return true;
      }
    }
    return false;
  }

  /**
   * 转义并（按需）引用单个字段。
   *
   * @param field 原始字段文本
   * @param delimiter 字段分隔符，默认 ','
   * @param forceQuote 为 true 时即使字段为空也输出 "\"\""
   * @return string 转义后的字段
   */
  public static escapeField(field: string, delimiter: string = ',', forceQuote: boolean = false): string {
    const separator: string = CsvUtil.normalizeDelimiter(delimiter);
    if (!forceQuote && !CsvUtil.needsQuotes(field, separator)) {
      return field;
    }
    let escaped: string = '';
    for (let index = 0; index < field.length; index++) {
      const ch: string = field.charAt(index);
      if (ch === '"') {
        escaped += '""';
      } else {
        escaped += ch;
      }
    }
    return '"' + escaped + '"';
  }

  /**
   * 在候选分隔符中检测最可能的分隔符。
   *
   * 只统计第一条记录（引号外）中各候选分隔符出现的次数，次数最多者获胜；
   * 次数相同时按候选顺序取靠前者；都没有出现时回退为 ','。
   *
   * @param text CSV 文本
   * @param candidates 候选分隔符列表，默认 [',', ';', '\t', '|']
   * @return string 检测到的分隔符
   */
  public static detectDelimiter(text: string, candidates: Array<string> = [',', ';', '\t', '|']): string {
    const validCandidates: Array<string> = [];
    for (let index = 0; index < candidates.length; index++) {
      if (candidates[index].length === 1) {
        validCandidates.push(candidates[index]);
      }
    }
    const counts: Array<number> = CsvUtil.countFirstRecord(text, validCandidates);
    let bestIndex: number = -1;
    for (let index = 0; index < counts.length; index++) {
      if (counts[index] > 0 && (bestIndex < 0 || counts[index] > counts[bestIndex])) {
        bestIndex = index;
      }
    }
    if (bestIndex < 0) {
      return ',';
    }
    return validCandidates[bestIndex];
  }

  /**
   * 统计第一条记录中每个候选分隔符出现的次数。
   *
   * @param text 文本
   * @param candidates 候选分隔符列表
   * @return Array<number> 与候选列表对应的出现次数
   */
  private static countFirstRecord(text: string, candidates: Array<string>): Array<number> {
    const counts: Array<number> = [];
    for (let index = 0; index < candidates.length; index++) {
      counts.push(0);
    }
    let index: number = 0;
    while (index < text.length) {
      const ch: string = text.charAt(index);
      if (ch === '"') {
        index = CsvUtil.skipQuotedRegion(text, index + 1);
        continue;
      }
      if (ch === '\r' || ch === '\n') {
        break;
      }
      CsvUtil.countInCandidates(ch, candidates, counts);
      index++;
    }
    return counts;
  }

  /**
   * 跳过引号区域，返回闭引号之后的位置。
   *
   * 连续两个引号视为转义引号并继续向后扫描；未找到闭引号时返回文本长度。
   *
   * @param text 文本
   * @param start 开引号之后的位置
   * @return number 闭引号之后的位置
   */
  private static skipQuotedRegion(text: string, start: number): number {
    let index: number = start;
    while (index < text.length) {
      const ch: string = text.charAt(index);
      if (ch === '"' && CsvUtil.isEscapedQuote(text, index)) {
        index += 2;
        continue;
      }
      if (ch === '"') {
        return index + 1;
      }
      index++;
    }
    return text.length;
  }

  /**
   * 将单个字符与候选分隔符逐一比较并累加计数。
   *
   * @param ch 当前字符
   * @param candidates 候选分隔符列表
   * @param counts 与候选列表对应的计数数组
   */
  private static countInCandidates(ch: string, candidates: Array<string>, counts: Array<number>): void {
    for (let candidateIndex = 0; candidateIndex < candidates.length; candidateIndex++) {
      if (ch === candidates[candidateIndex]) {
        counts[candidateIndex]++;
      }
    }
  }

  /**
   * 读取指定列的所有字段（跳过没有该列的行）。
   *
   * @param rows 行数组
   * @param columnIndex 列下标，从 0 开始
   * @return Array<string> 该列的字段列表
   */
  public static getColumn(rows: Array<Array<string>>, columnIndex: number): Array<string> {
    const result: Array<string> = [];
    if (columnIndex < 0) {
      return result;
    }
    for (let rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      const row: Array<string> = rows[rowIndex];
      if (columnIndex < row.length) {
        result.push(row[columnIndex]);
      }
    }
    return result;
  }

  /**
   * 读取指定单元格，越界时返回 fallback。
   *
   * @param rows 行数组
   * @param rowIndex 行下标
   * @param columnIndex 列下标
   * @param fallback 越界时的返回值，默认空字符串
   * @return string 单元格内容
   */
  public static getCell(rows: Array<Array<string>>, rowIndex: number, columnIndex: number, fallback: string = ''): string {
    if (rowIndex < 0 || rowIndex >= rows.length) {
      return fallback;
    }
    const row: Array<string> = rows[rowIndex];
    if (columnIndex < 0 || columnIndex >= row.length) {
      return fallback;
    }
    return row[columnIndex];
  }

  /**
   * 去掉所有字段都为空白（或字段为空）的行。
   *
   * @param rows 行数组
   * @return Array<Array<string>> 过滤后的行数组
   */
  public static dropEmptyRows(rows: Array<Array<string>>): Array<Array<string>> {
    const result: Array<Array<string>> = [];
    for (let rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      const row: Array<string> = rows[rowIndex];
      let hasContent: boolean = false;
      for (let fieldIndex = 0; fieldIndex < row.length; fieldIndex++) {
        if (row[fieldIndex].trim().length > 0) {
          hasContent = true;
          break;
        }
      }
      if (hasContent) {
        result.push(row);
      }
    }
    return result;
  }

  /**
   * 统计 CSV 文本包含的行数。
   *
   * @param text CSV 文本
   * @param delimiter 字段分隔符，默认 ','
   * @return number 行数
   */
  public static countRows(text: string, delimiter: string = ','): number {
    return CsvUtil.parse(text, delimiter).length;
  }

  /**
   * 转置行数组：把第 r 行第 c 列变为第 c 行第 r 列。
   *
   * 缺失的单元格用空字符串补齐；空数组返回空数组。
   *
   * @param rows 行数组
   * @return Array<Array<string>> 转置后的数组
   */
  public static transpose(rows: Array<Array<string>>): Array<Array<string>> {
    let maxColumns: number = 0;
    for (let rowIndex = 0; rowIndex < rows.length; rowIndex++) {
      if (rows[rowIndex].length > maxColumns) {
        maxColumns = rows[rowIndex].length;
      }
    }
    const result: Array<Array<string>> = [];
    for (let columnIndex = 0; columnIndex < maxColumns; columnIndex++) {
      const column: Array<string> = [];
      for (let rowIndex = 0; rowIndex < rows.length; rowIndex++) {
        column.push(CsvUtil.getCell(rows, rowIndex, columnIndex, ''));
      }
      result.push(column);
    }
    return result;
  }

  /**
   * 规范化分隔符，不是单个字符时回退为逗号。
   *
   * @param delimiter 传入的分隔符
   * @return string 规范化后的分隔符
   */
  private static normalizeDelimiter(delimiter: string): string {
    if (delimiter.length === 1) {
      return delimiter;
    }
    return ',';
  }
}
