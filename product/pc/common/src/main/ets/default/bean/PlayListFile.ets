/*
* Copyright (c) 2026 SwanLink (Jiangsu) Technology Development Co., LTD.
* Licensed under the Apache License, Version 2.0 (the "License");
* you may not use this file except in compliance with the License.
* You may obtain a copy of the License at
*
*     http://www.apache.org/licenses/LICENSE-2.0
*
* Unless required by applicable law or agreed to in writing, software
* distributed under the License is distributed on an "AS IS" BASIS,
* WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
* See the License for the specific language governing permissions and
* limitations under the License.
*/

import { IPlayListFile } from '../Interface/IPlayListFile';

/**
 * 播放列表文件
 */
@Sendable
export class PlayListFile implements IPlayListFile {
  /**
   * 文件路径
   */
  public file_path: string;
  /**
   * 文件名称
   */
  public file_name: string;
  /**
   * 文件大小
   */
  public file_size: number;
  /**
   * 文件类型
   */
  public file_type: number;
  /**
   * 文件来源
   */
  public source_type: number;
  /**
   * 排序
   */
  public sort_order: number;

  constructor(value: IPlayListFile) {
    this.file_path = value.file_path;
    this.file_name = value.file_name;
    this.file_size = value.file_size;
    this.file_type = value.file_type;
    this.source_type = value.source_type;
    this.sort_order = value.sort_order;
  }
}