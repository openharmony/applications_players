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

import {  picker } from '@kit.CoreFileKit';
import fs from '@ohos.file.fs';
import { Log } from '../utils/Log';
import { IBaseFile, IFileAccess } from '../Interface/IFileManager';
import { DeleteResult, FileSourceType, ResultCode } from '../constants/Constans';
import { MediaFile } from '../bean/MediaFile';
import { FileUtils } from '../utils/FileUtils';
import { UserFileManagerServices } from './UserFileManagerServices';
import { SELECT_FILE_SUFFIX_FILTERS } from '../config/MediaFileConfig';

const TAG = 'FileAccessServices'

export class FileAccessServices implements IBaseFile, IFileAccess {
  private static instance: FileAccessServices;
  private commonContext: Context | null = null

  /**
   * 单例构建
   *
   * @returns 单例对象
   */
  static getInstance() {
    if (!FileAccessServices.instance) {
      FileAccessServices.instance = new FileAccessServices();
    }
    return FileAccessServices.instance;
  }

  /**
   * 初始化化
   *
   * @param context 上下文
   */
  init(context: Context) {
    this.commonContext = context
  }

  async isFileAccess(uri: string): Promise<boolean> {
    let file: fs.File | undefined = undefined;
    try {
      file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
      return true;
    } catch (err) {
      let error = err as BusinessError;
      Log.showError(TAG, `isFileAccess failed: ${JSON.stringify(error)}`);
      return false;
    } finally {
      if (file) {
        try {
          fs.closeSync(file);
        } catch (closeErr) {
          Log.showError(TAG, `close file failed: ${JSON.stringify(closeErr)}`);
        }
      }
    }
  }

  selectFile(fileNumber?: number | undefined): Promise<MediaFile[]> {
    return new Promise<MediaFile[]>(async (resolve, reject) => {
      if (!this.commonContext) {
        reject()
        Log.showError(TAG, 'commonContext is null')
        return
      }
      try {
        let documentSelectOptions = new picker.DocumentSelectOptions();
        documentSelectOptions.fileSuffixFilters = SELECT_FILE_SUFFIX_FILTERS;
        documentSelectOptions.maxSelectNumber = fileNumber ?? 1
        let documentPicker = new picker.DocumentViewPicker(this.commonContext);
        documentPicker.select(documentSelectOptions).then((documentSelectResult: string[]) => {
          resolve(Promise.all(documentSelectResult.map((value) => {
            if (value.startsWith('file://media')) {
              return UserFileManagerServices.getInstance().getMediaFileInfo(value)
            } else {
              return this.getMediaFile(value)
            }
          })))
        })
      } catch (error) {
        let err: BusinessError = error as BusinessError;
        Log.showError(TAG, `DocumentViewPicker failed with err, code is: ${err.code}, message is: ${err.message}`)
        reject(error)
      }
    })
  }

  async getMediaFiles(uris: string[]): Promise<MediaFile[]> {
    if (!uris || uris.length <= 0) {
      throw new Error('uris is empty');
    }
    const tasks = uris.map((uri) => this.getMediaFile(uri));
    return await Promise.all(tasks);
  }

  async getMediaFile(uri: string): Promise<MediaFile> {
    let file: fs.File | undefined = undefined;
    try {
      file = fs.openSync(uri, fs.OpenMode.READ_ONLY);
      const stat = fs.statSync(file.fd);
      const fileName = this.getFileNameFromUri(uri);
      const fileType = FileUtils.getFileType(fileName);
      return new MediaFile({
        file_path: uri,
        file_name: fileName,
        file_size: stat.size,
        file_type: fileType,
        source_type: FileSourceType.PUBLIC_DIRECTORY,
      });
    } catch (err) {
      let error = err as BusinessError;
      Log.showError(TAG, `getMediaFile failed: ${JSON.stringify(error)}`);
      throw new Error(`getMediaFile failed: ${JSON.stringify(error)}`);
    } finally {
      if (file) {
        try {
          fs.closeSync(file);
        } catch (closeErr) {
          Log.showError(TAG, `close file failed: ${JSON.stringify(closeErr)}`);
        }
      }
    }
  }

  // 无权限删除公共目录，先保留
  async deleteFile(uri: string): Promise<DeleteResult> {
    try {
      fs.unlinkSync(uri);
      return {
        msg: 'delete success',
        code: ResultCode.SUCCESS
      };
    } catch (err) {
      let error = err as BusinessError;
      Log.showError(TAG, `deleteFile failed: ${JSON.stringify(error)}`);
      return {
        msg: `delete failed: ${error.message}`,
        code: ResultCode.FAIL
      };
    }
  }

  private getFileNameFromUri(uri: string): string {
    try {
      const decodeUri = decodeURIComponent(uri);
      const index = decodeUri.lastIndexOf('/');
      if (index >= 0 && index < decodeUri.length - 1) {
        return decodeUri.substring(index + 1);
      }
      return decodeUri;
    } catch (err) {
      Log.showError(TAG, `getFileNameFromUri failed: ${JSON.stringify(err)}`);
      return uri;
    }
  }
}