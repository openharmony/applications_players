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

import { collections, HashMap } from '@kit.ArkTS';
import { Log } from '../utils/Log';
import * as PlayListFileDao from '../dao/PlayListFileDao';
import { PlayListFile } from '../bean/PlayListFile';
import { MediaItem } from '../model/MediaItem';

const TAG = 'PlayListFileService';

/**
 * 播放列表文件服务
 */
export class PlayListFileService {
  private static instance: PlayListFileService;
  private playListFileMap: HashMap<string, PlayListFile> = new HashMap();

  private constructor() {
  }

  public static getInstance(): PlayListFileService {
    if (!PlayListFileService.instance) {
      PlayListFileService.instance = new PlayListFileService();
    }
    return PlayListFileService.instance;
  }

  /**
   * 添加播放列表文件
   * @param files - 待添加的文件数组
   * @returns 添加的记录数
   */
  async addPlayListFiles(files: PlayListFile[]): Promise<number> {
    try {
      Log.showDebug(TAG, `Starting to add ${files.length} media files`);
      const validFiles = this.filterNewPlayListFiles(files);

      if (validFiles.length === 0) {
        Log.showWarn(TAG, 'No valid files to import');
        return 0;
      }

      const result = await PlayListFileDao.insertPlayListFiles(validFiles);

      if (result > 0) {
        Log.showDebug(TAG, `Successfully imported ${result} media files`);
        validFiles.forEach(file => {
          this.playListFileMap.set(file.file_path, file);
        });
      } else {
        Log.showError(TAG, 'Failed to import media files');
      }

      return result;
    } catch (error) {
      Log.showError(TAG, `Error in importMediaFiles: ${JSON.stringify(error)}`);
      return -1;
    }
  }

  /**
   * 更新播放列表文件
   * @param files - 待更新的文件数组
   * @returns 更新的记录数
   */
  async updatePlayListFiles(files: PlayListFile[]): Promise<number> {
    try {
      Log.showDebug(TAG, `Starting to update ${files.length} media files`);
      const validFiles = this.filterUpdatePlayListFiles(files);

      if (validFiles.length === 0) {
        Log.showWarn(TAG, 'No valid files to update');
        return 0;
      }

      const result = await PlayListFileDao.updatePlayListFiles(validFiles);

      if (result > 0) {
        Log.showDebug(TAG, `Successfully updated ${result} media files`);
        validFiles.forEach(file => {
          this.playListFileMap.set(file.file_path, file);
        });
      } else {
        Log.showError(TAG, 'Failed to update media files');
      }

      return result;
    } catch (error) {
      Log.showError(TAG, `Error in updateMediaFiles: ${JSON.stringify(error)}`);
      return -1;
    }
  }

  /**
   * 获取所有播放列表文件
   * @returns 播放列表文件数组
   */
  async getAllPlayListFiles(): Promise<collections.Array<PlayListFile> | undefined> {
    try {
      const files = await PlayListFileDao.getAllPlayListFiles();
      for (let file of files) {
        this.playListFileMap.set(file.file_path, file);
      }
      return files;
    } catch (error) {
      Log.showError(TAG, `Error getting all play list files: ${JSON.stringify(error)}`);
      return;
    }
  }

  /**
   * 删除播放列表文件
   * @param fileId - 文件 ID
   * @returns 删除的记录数
   */
  async removeFile(mediaItem: MediaItem): Promise<number> {
    try {
      Log.showDebug(TAG, `Deleting media file: ${mediaItem.uri}`);
      const file = this.playListFileMap.get(mediaItem.uri);
      if (!file) {
        Log.showWarn(TAG, `Media file ${mediaItem.uri} does not exist`);
        return 0;
      }
      const result = await PlayListFileDao.deleteFile(file.file_path);
      if (result > 0) {
        this.playListFileMap.remove(mediaItem.uri);
      }
      return result;
    } catch (error) {
      Log.showError(TAG, `Error deleting media file: ${JSON.stringify(error)}`);
      return -1;
    }
  }

  /**
   * 批量删除媒体文件
   * @param fileIds - 文件 ID 数组
   * @returns 删除的记录数
   */
  async batchRemoveFiles(files: MediaItem[]): Promise<number> {
    try {
      Log.showDebug(TAG, `Batch deleting ${files.length} media files`);

      let deleteCount = 0;
      for (const file of files) {
        const result = await this.removeFile(file);
        if (result > 0) {
          deleteCount += result;
        }
      }

      Log.showDebug(TAG, `Successfully deleted ${deleteCount} media files`);
      return deleteCount;
    } catch (error) {
      Log.showError(TAG, `Error batch deleting media files: ${JSON.stringify(error)}`);
      return -1;
    }
  }

  /**
   * 清空播放列表
   * @returns 删除的记录数
   */
  async clearPlaylist(): Promise<number> {
    try {
      Log.showDebug(TAG, `Starting to clear playlist`);

      const result = await PlayListFileDao.clearPlaylist();

      if (result > 0) {
        Log.showDebug(TAG, `Successfully cleared playlist`);
        this.playListFileMap.clear();
      } else {
        Log.showError(TAG, 'Failed to clear playlist');
      }

      Log.showDebug(TAG, `Cleared playlist`);
      return result;
    } catch (error) {
      Log.showError(TAG, `Error in clearPlaylist: ${JSON.stringify(error)}`);
      return -1;
    }
  }

  /**
   * 筛选出不在 playListFileMap 中的新文件
   * @param mediaItems - 待筛选的文件数组
   * @returns 不存在于 playListFileMap 中的文件数组
   */
  private filterNewPlayListFiles(mediaItems: PlayListFile[]): collections.Array<PlayListFile> {
    const playListFiles = new collections.Array<PlayListFile>();
    for (const file of mediaItems) {
      if (file && file.file_path.length > 0 && !this.playListFileMap.hasKey(file.file_path)) {
        playListFiles.push(file);
      }
    }
    Log.showDebug(TAG, `Found ${playListFiles.length} new files not in playListFileMap`);
    return playListFiles;
  }

  /**
   * 筛选出 playListFileMap 中已存在的文件
   * @param mediaItems - 待筛选的文件数组
   * @returns 已存在的文件数组
   *  */
  private filterUpdatePlayListFiles(mediaItems: PlayListFile[]): collections.Array<PlayListFile> {
    const playListFiles = new collections.Array<PlayListFile>();
    for (const file of mediaItems) {
      if (file && file.file_path.length > 0) {
        const existingFile = this.playListFileMap.get(file.file_path);
        if (existingFile && existingFile.sort_order !== file.sort_order) {
          playListFiles.push(file);
        }
      }
    }
    Log.showDebug(TAG, `Found ${playListFiles.length} update files in playListFileMap`);
    return playListFiles;
  }
}
