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

import { AUDIO_EXTENSIONS, VIDEO_EXTENSIONS } from '../config/MediaFileConfig'
import { FileType } from '../constants/Constans'

const TAG = 'FileUtils'

export class FileUtils {
  static getFileType(name: string): FileType {
    if (!name) {
      return FileType.INVALID
    }
    const index = name.lastIndexOf('.')
    if (index <= 0 || index === name.length - 1) {
      return FileType.INVALID
    }
    const ext = name.substring(index + 1).toLowerCase()
    if (AUDIO_EXTENSIONS.includes(ext)) {
      return FileType.AUDIO
    }
    if (VIDEO_EXTENSIONS.includes(ext)) {
      return FileType.VIDEO
    }
    return FileType.INVALID
  }

  static formatBytes(bytes: number, decimals = 1): string {
    if (!Number.isFinite(bytes) || bytes < 0) {
      return '0 KB';
    }
    if (bytes === 0) {
      return '0 KB';
    }

    const k = 1024;
    const units = ['B', 'KB', 'MB', 'GB', 'TB', 'PB'];

    // 计算当前单位
    let i = Math.floor(Math.log(bytes) / Math.log(k));
    i = Math.min(i, units.length - 1);

    let value = bytes / Math.pow(k, i);

    // 超过 1000MB 就自动用 GB 表示（例如 1023MB -> 0.99GB）
    const oneGB = Math.pow(k, 3); // 1GB
    const oneMB = Math.pow(k, 2); // 1MB
    if (bytes >= 1000 * oneMB && bytes < oneGB) {
      i = 3; // 强制用 GB
      value = bytes / oneGB;
    }

    // 格式化数字，如果小数部分全为0则只显示整数
    const formatted = parseFloat(value.toFixed(decimals));

    return `${formatted} ${units[i]}`;
  }

  static convertFileUris() {
  }
}