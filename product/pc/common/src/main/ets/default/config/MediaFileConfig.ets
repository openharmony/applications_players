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

// 视频文件扩展名
export const VIDEO_EXTENSIONS = [
  'mp4',
  'mkv',
  'ts',
  'fmp4',
  'flv',
  'ps',
  'avi',
  '3gp',
  '3g2',
  'm4v',
  'wmv',
  'vob',
  'mpg',
  'mpeg',
];

// 音频文件扩展名
export const AUDIO_EXTENSIONS = [
  'mp3',
  'aac',
  'm4a',
  'ogg',
  'wav',
  'amr',
  'flac',
  'ape',
  'wma',
];

// 媒体文件信息表公共列
export const FETCH_OPTIONS_COMMON_COLUMNS = [
  'size',
  'duration'
];

// 选择文件后缀过滤
export const SELECT_FILE_SUFFIX_FILTERS = [
  `视频|${VIDEO_EXTENSIONS.map(ext => `.${ext}`).join(',')}`,
  `音频|${AUDIO_EXTENSIONS.map(ext => `.${ext}`).join(',')}`,
];