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
import { MediaFile } from '../bean/MediaFile';
import * as MediaFileDao from '../dao/MediaFileDao';
import { MediaItem } from '../model/MediaItem';

const TAG = 'MediaFileService';

/**
 * 媒体文件服务
 */
export class MediaFileService {
  private static instance: MediaFileService;
  private mediaFileMap: HashMap<string, MediaFile> = new HashMap();

  private constructor() {
  }

  public static getInstance(): MediaFileService {
    if (!MediaFileService.instance) {
      MediaFileService.instance = new MediaFileService();
    }
    return MediaFileService.instance;
  }

  /**
   * 批量导入媒体文件
   * @param mediaFiles - 媒体文件数组
   * @returns 成功导入的数量
   */
  async importMediaFiles(mediaItems: MediaFile[]): Promise<number> {
    try {
      Log.showDebug(TAG, `Starting to import ${mediaItems.length} media files`);
      const validFiles = this.filterNewMediaFiles(mediaItems);

      if (validFiles.length === 0) {
        Log.showWarn(TAG, 'No valid files to import');
        return 0;
      }

      const result = await MediaFileDao.insertMediaFile(validFiles);

      if (result > 0) {
        Log.showDebug(TAG, `Successfully imported ${result} media files`);
        validFiles.forEach(file => {
          this.mediaFileMap.set(file.file_path, file);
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
   * 获取单个媒体文件
   * @param fileId - 文件 ID
   * @returns 媒体文件对象，不存在返回 undefined
   */
  async getMediaFile(fileId: number): Promise<MediaFile | undefined> {
    try {
      const file = await MediaFileDao.getMediaFileById(fileId);
      if (file) {
        this.mediaFileMap.set(file.file_path, file);
      }
      return file;
    } catch (error) {
      Log.showError(TAG, `Error getting media file: ${JSON.stringify(error)}`);
      return;
    }
  }

  /**
   * 获取所有媒体文件
   * @returns 媒体文件数组
   */
  async getAllMediaFiles(): Promise<collections.Array<MediaFile> | undefined> {
    try {
      const files = await MediaFileDao.getAllMediaFiles();
      for (let file of files) {
        this.mediaFileMap.set(file.file_path, file);
      }
      return files;
    } catch (error) {
      Log.showError(TAG, `Error getting all media files: ${JSON.stringify(error)}`);
      return;
    }
  }

  /**
   * 删除媒体文件
   * @param fileId - 文件 ID
   * @returns 删除的记录数
   */
  async removeMediaFile(mediaItem: MediaItem): Promise<number> {
    try {
      Log.showDebug(TAG, `Deleting media file: ${mediaItem.uri}`);
      const file = this.mediaFileMap.get(mediaItem.uri);
      if (!file) {
        Log.showWarn(TAG, `Media file ${mediaItem.uri} does not exist`);
        return 0;
      }
      const result = await MediaFileDao.deleteMediaFile(file.file_path);
      if (result > 0) {
        this.mediaFileMap.remove(mediaItem.uri);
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
  async batchRemoveMediaFiles(mediaItems: MediaItem[]): Promise<number> {
    try {
      Log.showDebug(TAG, `Batch deleting ${mediaItems.length} media files`);

      let deleteCount = 0;
      for (const mediaItem of mediaItems) {
        const result = await this.removeMediaFile(mediaItem);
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
   * 根据文件路径查找媒体文件
   * @param filePath - 文件路径
   * @returns 媒体文件对象，不存在返回 undefined
   */
  async findMediaFileByPath(filePath: string): Promise<MediaFile | undefined> {
    try {
      let file: MediaFile | undefined = this.mediaFileMap.get(filePath);
      if (file) {
        Log.showDebug(TAG, `Found media file: ${file.file_path}`);
        return file;
      }
      file = await MediaFileDao.getMediaFileByPath(filePath);
      return file;
    } catch (error) {
      Log.showError(TAG, `Error finding media file by path: ${JSON.stringify(error)}`);
      return;
    }
  }

  /**
   * 根据文件类型筛选媒体文件
   * @param fileType - 文件类型
   * @returns 筛选后的媒体文件数组
   */
  async filterByFileType(fileType: number): Promise<collections.Array<MediaFile> | undefined> {
    try {
      const allFiles = await MediaFileDao.getAllMediaFiles();
      if (!allFiles) {
        return;
      }

      const filtered = new collections.Array<MediaFile>();
      let count = 0;

      for (let i = 0; i < allFiles.length; i++) {
        const file = allFiles[i];
        if (file && file.file_type === fileType) {
          filtered.push(file);
          count++;
        }
      }
      Log.showDebug(TAG, `Found ${count} files with type ${fileType}`);
      return filtered;
    } catch (error) {
      Log.showError(TAG, `Error filtering by file type: ${JSON.stringify(error)}`);
      return;
    }
  }

  /**
   * 筛选出不在 mediaFileMap 中的新媒体文件
   * @param mediaItems - 待筛选的媒体文件数组
   * @returns 不存在于 mediaFileMap 中的文件数组
   */
  private filterNewMediaFiles(mediaItems: MediaFile[]): collections.Array<MediaFile> {
    const mediaFiles = new collections.Array<MediaFile>();
    for (const file of mediaItems) {
      if (file && file.file_path.length > 0 && !this.mediaFileMap.hasKey(file.file_path)) {
        mediaFiles.push(file);
      }
    }
    Log.showDebug(TAG, `Found ${mediaFiles.length} new files not in mediaFileMap`);
    return mediaFiles;
  }


  /**
   * 检查文件是否已存在
   * @param filePath - 文件路径
   * @returns true 表示已存在，false 表示不存在
   */
  async isFileExists(filePath: string): Promise<boolean> {
    try {
      const existingFile = await this.findMediaFileByPath(filePath);
      return existingFile !== undefined;
    } catch (error) {
      Log.showError(TAG, `Error checking file exists: ${JSON.stringify(error)}`);
      return false;
    }
  }

  /**
   * 清空媒体文件列表
   * @returns 删除的记录数
   */
  async clearFiles(): Promise<number> {
    try {
      Log.showDebug(TAG, `Starting to clear files`);

      const result = await MediaFileDao.clearFiles();

      if (result > 0) {
        Log.showDebug(TAG, `Successfully cleared files`);
        this.mediaFileMap.clear();
      } else {
        Log.showError(TAG, 'Failed to clear files');
      }

      Log.showDebug(TAG, `Cleared files`);
      return result;
    } catch (error) {
      Log.showError(TAG, `Error in clear files: ${JSON.stringify(error)}`);
      return -1;
    }
  }
}
