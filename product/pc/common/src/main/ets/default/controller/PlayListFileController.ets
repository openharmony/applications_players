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

import { collections } from '@kit.ArkTS';
import { Log } from '../utils/Log';
import { MediaItem } from '../model/MediaItem';
import { PlayListFile } from '../bean/PlayListFile';
import { PlayListFileService } from '../services/PlayListFileService';

const TAG = 'PlayListFileController';

/**
 * 播放列表文件控制器
 */
export class PlayListFileController {
  private static instance: PlayListFileController;
  private playListFileService: PlayListFileService;

  private constructor() {
    this.playListFileService = PlayListFileService.getInstance();
  }

  public static getInstance(): PlayListFileController {
    if (!PlayListFileController.instance) {
      PlayListFileController.instance = new PlayListFileController();
    }
    return PlayListFileController.instance;
  }

  /**
   * 添加播放列表文件接口
   * @param files - 播放列表文件列表
   * @returns 添加数量
   */
  async addFiles(files: PlayListFile[]): Promise<number> {
    try {
      Log.showInfo(TAG, 'Adding files');
      if (!files || files.length === 0) {
        Log.showInfo(TAG, 'No files to add');
        return 0;
      }

      const count = await this.playListFileService.addPlayListFiles(files);

      if (count <= 0) {
        Log.showInfo(TAG, 'No files were added');
        return 0;
      }
      return count;
    } catch (error) {
      Log.showError(TAG, `Error adding files: ${JSON.stringify(error)}`);
      return 0;
    }
  }

  /**
   * 更新播放列表文件接口
   * @param files - 播放列表文件列表
   * @returns 更新数量
   */
  async updateFiles(files: PlayListFile[]): Promise<number> {
    try {
      Log.showInfo(TAG, 'Updating files');
      if (!files || files.length === 0) {
        Log.showInfo(TAG, 'No files to update');
        return 0;
      }

      const count = await this.playListFileService.updatePlayListFiles(files);

      if (count <= 0) {
        Log.showInfo(TAG, 'No files were updated');
        return 0;
      }
      return count;
    } catch (error) {
      Log.showError(TAG, `Error updating files: ${JSON.stringify(error)}`);
      return 0;
    }
  }

  /**
   * 获取所有媒体文件列表接口
   * @returns 文件列表
   */
  async getFileList(): Promise<collections.Array<PlayListFile> | undefined> {
    try {
      Log.showInfo(TAG, 'Getting all files list');

      const files = await this.playListFileService.getAllPlayListFiles();

      if (!files) {
        Log.showInfo(TAG, 'No files found');
        return;
      }

      Log.showInfo(TAG, `Found ${files.length} files`);
      return files;
    } catch (error) {
      Log.showError(TAG, `Error getting file list: ${JSON.stringify(error)}`);
      return;
    }
  }

  /**
   * 删除文件接口
   * @param fileIds - 文件 ID 数组
   * @returns 操作结果
   */
  async deleteFile(mediaItem: MediaItem): Promise<number> {
    try {
      Log.showInfo(TAG, `Deleting file: ${mediaItem.uri}`);

      const count = await this.playListFileService.removeFile(mediaItem);

      if (count <= 0) {
        Log.showInfo(TAG, 'No files were deleted');
        return 0;
      }

      Log.showInfo(TAG, `${count} files deleted successfully`);
      return count;
    } catch (error) {
      Log.showError(TAG, `Error batch deleting files: ${JSON.stringify(error)}`);
      return 0;
    }
  }

  /**
   * 批量删除文件接口
   * @param mediaItems - 文件数组
   * @returns 操作结果
   */
  async batchDeleteFiles(mediaItems: MediaItem[]): Promise<number> {
    try {
      Log.showInfo(TAG, `Batch deleting ${mediaItems.length} files`);

      const count = await this.playListFileService.batchRemoveFiles(mediaItems);

      if (count <= 0) {
        Log.showInfo(TAG, 'No files were deleted');
        return 0;
      }

      Log.showInfo(TAG, `${count} files deleted successfully`);
      return count;
    } catch (error) {
      Log.showError(TAG, `Error batch deleting files: ${JSON.stringify(error)}`);
      return 0;
    }
  }

  /**
   * 清空播放列表接口
   * @returns 操作结果
   */
  async clearPlaylist(): Promise<number> {
    try {
      Log.showInfo(TAG, 'Clear playlist');
      const count = await this.playListFileService.clearPlaylist();

      if (count <= 0) {
        Log.showInfo(TAG, 'No files were deleted');
        return 0;
      }

      Log.showInfo(TAG, `${count} files deleted successfully`);
      return count;
    } catch (error) {
      Log.showError(TAG, `Error batch deleting files: ${JSON.stringify(error)}`);
      return 0;
    }
  }
}
