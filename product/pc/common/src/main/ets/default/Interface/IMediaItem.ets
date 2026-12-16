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

import { FileSourceType, FileType } from '../constants/Constans'

/**
 * 媒体项接口定义
 */
export interface IMediaItem {
  /**
   * 资源统一标识符
   */
  uri: string;

  /**
   * 媒体名称
   */
  name: string;

  /**
   * 文件大小（单位：字节）
   */
  size: number;

  /**
   * 文件类型
   */
  type: FileType;

  /**
   * 文件来源类型
   */
  sourceType: FileSourceType;
}