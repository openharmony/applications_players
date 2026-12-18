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

import { MediaFile } from '../bean/MediaFile';

export enum FileType {
  INVALID = 0,
  VIDEO = 2,
  AUDIO = 3
}

export class DeleteResult {
  public msg: string = ''
  public code: number = ResultCode.FAIL
}

export enum ResultCode {
  FAIL = -1,
  SUCCESS = 0
}

/**
 * 文件来源类型
 */
export enum FileSourceType {
  /**
   * 3D目录
   */
  PUBLIC_DIRECTORY = 0,
  /**
   * 媒体库
   */
  MEDIA_LIBRARY,
}

export enum PermissionsStat {
  ALL_PERMISSIONS_GRANTED,
  VIDEO_PERMISSIONS_GRANTED,
  AUDIO_PERMISSIONS_GRANTED,
  NONE_GRANTED
}

export interface MediaScanResult {
  audioFiles: MediaFile[];
  videoFiles: MediaFile[];
  audioPermission: boolean;
  videoPermission: boolean;
}

export enum FileAccessResult {
  OK = 0,
  AUDIO_PERMISSION_DENIED = 1,
  VIDEO_PERMISSION_DENIED = 2,
  FAILED = 3
}

// 数字转枚举
export function numberToFileSourceType(num: number): FileSourceType {
  switch (num) {
    case 0:
      return FileSourceType.PUBLIC_DIRECTORY;
    case 1:
      return FileSourceType.MEDIA_LIBRARY;
    default:
      throw new Error(`Invalid number: ${num}`);
  }
}