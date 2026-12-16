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

import { DeleteResult, FileAccessResult, FileSourceType, MediaScanResult } from '../constants/Constans';
import { MediaFile } from '../bean/MediaFile';
import { FileAccessServices } from '../services/FileAccessServices';
import { UserFileManagerServices } from '../services/UserFileManagerServices';
import { AUDIO_EXTENSIONS, VIDEO_EXTENSIONS } from '../config/MediaFileConfig';
import { hasAudioPermission, hasVideoPermission } from '../utils/PermissionUtils';
import { Log } from '../utils/Log';

const TAG = 'FileManager'

export class FileManager {
  private static instance: FileManager;
  private fAService = FileAccessServices.getInstance()
  private uSService = UserFileManagerServices.getInstance()

  /**
   * 单例构建
   *
   * @returns 单例对象
   */
  static getInstance() {
    if (!FileManager.instance) {
      FileManager.instance = new FileManager();
    }
    return FileManager.instance;
  }

  init(context: Context): void {
    this.fAService.init(context)
    this.uSService.init(context)
  }

  scanMediaFiles(): Promise<MediaScanResult> {
    return this.uSService.scanMediaFiles()
  }

  deleteFile(sourceType: FileSourceType, uri: string): Promise<DeleteResult> {
    if (sourceType == FileSourceType.PUBLIC_DIRECTORY) {
      return this.fAService.deleteFile(uri)
    } else {
      return this.uSService.deleteFile(uri)
    }
  }

  selectFile(fileNumber?: number | undefined): Promise<MediaFile[]> {
    return this.fAService.selectFile(fileNumber)
  }

  async isFileAccess(filePath: string): Promise<FileAccessResult> {
    try {
      if (filePath.startsWith('file://media/')) {
        const ext = filePath.split('.').pop()?.toLowerCase() ?? '';
        const isAudio = AUDIO_EXTENSIONS.includes(ext);
        const isVideo = VIDEO_EXTENSIONS.includes(ext);
        if (isAudio) {
          const ok = await hasAudioPermission();
          if (!ok) {
            return FileAccessResult.AUDIO_PERMISSION_DENIED;
          }
        }
        if (isVideo) {
          const ok = await hasVideoPermission();
          if (!ok) {
            return FileAccessResult.VIDEO_PERMISSION_DENIED;
          }
        }
        const canAccess = await this.uSService.isFileAccess(filePath);
        return canAccess ? FileAccessResult.OK : FileAccessResult.FAILED;
      }
      const canAccess = await this.fAService.isFileAccess(filePath);
      return canAccess ? FileAccessResult.OK : FileAccessResult.FAILED;
    } catch (err) {
      Log.showWarn(TAG, `isFileAccess failed, filePath=${filePath}, err=${JSON.stringify(err)}`);
      return FileAccessResult.FAILED;
    }
  }

  async dropFile(uris: string[]): Promise<MediaFile[]> {
    if (uris.length <= 0) {
      return []
    }
    if (uris[0].startsWith('file://media/')) {
      return this.uSService.getMediaFiles(uris)
    } else {
      return this.fAService.getMediaFiles(uris)
    }
  }

  getFileInfo(uri: string) {
    if (uri.startsWith('file://media/')) {
      return this.uSService.getMediaFileInfo(uri)
    } else {
      return this.fAService.getMediaFile(uri)
    }
  }
}