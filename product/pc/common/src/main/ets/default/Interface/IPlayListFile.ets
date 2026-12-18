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

/**
 * 播放列表文件接口定义
 */
export interface IPlayListFile {

  /**
   * 文件路径
   */
  filePath: string;

  /**
   * 文件名称
   */
  fileName: string;

  /**
   * 文件大小
   */
  fileSize: number;

  /**
   * 文件类型
   */
  fileType: number;

  /**
   * 文件来源
   */
  sourceType: number;

  /**
   * 排序
   */
  sortOrder: number;
}