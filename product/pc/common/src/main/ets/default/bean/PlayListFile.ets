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
  public filePath: string;
  /**
   * 文件名称
   */
  public fileName: string;
  /**
   * 文件大小
   */
  public fileSize: number;
  /**
   * 文件类型
   */
  public fileType: number;
  /**
   * 文件来源
   */
  public sourceType: number;
  /**
   * 排序
   */
  public sortOrder: number;

  constructor(value: IPlayListFile) {
    this.filePath = value.filePath;
    this.fileName = value.fileName;
    this.fileSize = value.fileSize;
    this.fileType = value.fileType;
    this.sourceType = value.sourceType;
    this.sortOrder = value.sortOrder;
  }
}