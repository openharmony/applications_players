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
import { IMediaItem } from '../Interface/IMediaItem'
import { FileUtils } from '../utils/FileUtils'

@ObservedV2
export class MediaItem implements IMediaItem {
  // 资源uri
  public uri: string;
  // 资源名字
  public name: string;
  // 文件大小
  public size: number;
  // 文件类型
  public type: FileType;
  // 文件来源
  public sourceType: FileSourceType;
  // 文件大小格式化
  public sizeFormat: string = '';
  // uri格式化
  public uriFormat: string = '';
  // 是否选中
  @Trace public isSelected: boolean = false;
  // 是否添加到了播放列表
  @Trace public inPlaylist: boolean = false;
  // 排序
  public sort: number;

  constructor(option: IMediaItem, sort: number = -1) {
    this.name = option.name;
    this.uri = option.uri;
    this.size = option.size;
    this.type = option.type;
    this.sourceType = option.sourceType;
    this.sizeFormat = FileUtils.formatBytes(this.size);
    this.sort = sort;
  }
}