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
import { MediaFile } from '../bean/MediaFile';
import { MediaFileService } from '../services/MediaFileService';
import { MediaItem } from '../model/MediaItem';

const TAG = 'MediaFileController';

/**
 * 媒体文件控制器
 */
export class MediaFileController {
  private static instance: MediaFileController;
  private mediaFileService: MediaFileService;

  private constructor() {
    this.mediaFileService = MediaFileService.getInstance();
  }

  public static getInstance(): MediaFileController {
    if (!MediaFileController.instance) {
      MediaFileController.instance = new MediaFileController();
    }
    return MediaFileController.instance;
  }

  /**
   * 导入媒体文件接口
   * @param mediaFiles - 媒体文件列表
   * @returns 导入数量
   */
  async importFiles(mediaFiles: MediaFile[]): Promise<number> {
    try {
      Log.showInfo(TAG, 'Received import files request');

      if (!mediaFiles || mediaFiles.length === 0) {
        Log.showInfo(TAG, 'No files to import');
        return 0;
      }

      const count = await this.mediaFileService.importMediaFiles(mediaFiles);

      if (count <= 0) {
        Log.showInfo(TAG, 'No files were imported');
        return 0;
      }

      Log.showInfo(TAG, `Successfully imported ${count} files`);
      return count;
    } catch (error) {
      Log.showError(TAG, `Error in importFiles: ${JSON.stringify(error)}`);
      return 0;
    }
  }

  /**
   * 获取单个媒体文件详情接口
   * @param filePath - 文件路径
   * @returns 文件详情
   */
  async getFileDetail(filePath: string): Promise<MediaFile | undefined> {
    try {
      Log.showInfo(TAG, `Getting file detail for Path: ${filePath}`);

      const file = await this.mediaFileService.findMediaFileByPath(filePath);

      if (!file) {
        Log.showInfo(TAG, 'File not found');
        return;
      }

      Log.showInfo(TAG, `File found: ${JSON.stringify(file)}`);
      return file;
    } catch (error) {
      Log.showError(TAG, `Error getting file detail: ${JSON.stringify(error)}`);
      return;
    }
  }

  /**
   * 获取所有媒体文件列表接口
   * @returns 文件列表
   */
  async getFileList(): Promise<collections.Array<MediaFile> | undefined> {
    try {
      Log.showInfo(TAG, 'Getting all files list');

      const files = await this.mediaFileService.getAllMediaFiles();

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
   * 删除单个媒体文件接口
   * @param fileId - 文件 ID
   * @returns 删除结果
   */
  async deleteFile(mediaItem: MediaItem): Promise<boolean> {
    try {
      Log.showInfo(TAG, `Deleting file: ${mediaItem.uri}`);

      const result = await this.mediaFileService.removeMediaFile(mediaItem);

      if (result <= 0) {
        Log.showInfo(TAG, 'Failed to delete file or file not found');
        return false;
      }

      Log.showInfo(TAG, `File ${mediaItem.uri} deleted successfully`);
      return true;
    } catch (error) {
      Log.showError(TAG, `Error deleting file: ${JSON.stringify(error)}`);
      return false;
    }
  }

  /**
   * 批量删除媒体文件接口
   * @param fileIds - 文件 ID 数组
   * @returns 操作结果
   */
  async batchDeleteFiles(mediaItems: MediaItem[]): Promise<number> {
    try {
      Log.showInfo(TAG, `Batch deleting ${mediaItems.length} files`);

      const count = await this.mediaFileService.batchRemoveMediaFiles(mediaItems);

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
   * 按文件类型筛选接口
   * @param fileType - 文件类型
   * @returns 筛选结果
   */
  async filterByType(fileType: number): Promise<collections.Array<MediaFile> | undefined> {
    try {
      Log.showInfo(TAG, `Filtering files by type: ${fileType}`);

      const files = await this.mediaFileService.filterByFileType(fileType);

      if (!files || files.length === 0) {
        Log.showInfo(TAG, 'No files found');
        return;
      }

      Log.showInfo(TAG, `Found ${files.length} files`);
      return files;
    } catch (error) {
      Log.showError(TAG, `Error filtering by type: ${JSON.stringify(error)}`);
      return;
    }
  }

  /**
   * 检查文件是否已存在接口
   * @param filePath - 文件路径
   * @returns 是否存在
   */
  async checkFileExists(filePath: string): Promise<boolean> {
    try {
      Log.showInfo(TAG, `Checking file exists: ${filePath}`);

      const exists = await this.mediaFileService.isFileExists(filePath);

      Log.showInfo(TAG, `File exists: ${exists}`);
      return exists;
    } catch (error) {
      Log.showError(TAG, `Error checking file exists: ${JSON.stringify(error)}`);
      return false;
    }
  }

  /**
   * 清空文件接口
   * @returns 操作结果
   */
  async clearFiles(): Promise<number> {
    try {
      Log.showInfo(TAG, 'Clear files');
      const count = await this.mediaFileService.clearFiles();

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
