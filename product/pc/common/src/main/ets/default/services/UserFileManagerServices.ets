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

import { userFileManager } from '@kit.CoreFileKit';
import { DeleteResult, FileSourceType, FileType, MediaScanResult, ResultCode } from '../constants/Constans';
import { IBaseFile, IMediaFileManager } from '../Interface/IFileManager';
import { MediaFile } from '../bean/MediaFile';
import { Log } from '../utils/Log';
import { dataSharePredicates } from '@kit.ArkData';
import { FileUtils } from '../utils/FileUtils';
import { BusinessError } from '@kit.BasicServicesKit';
import { AUDIO_EXTENSIONS, FETCH_OPTIONS_COMMON_COLUMNS, VIDEO_EXTENSIONS } from '../config/MediaFileConfig';
import { hasAudioPermission, hasVideoPermission } from '../utils/PermissionUtils';

const TAG = 'UserFileManagerServices'

export class UserFileManagerServices implements IBaseFile, IMediaFileManager {
  private static instance: UserFileManagerServices;
  private userFileManager: userFileManager.UserFileManager | undefined = undefined;

  /**
   * 单例构建
   *
   * @returns 单例对象
   */
  static getInstance() {
    if (!UserFileManagerServices.instance) {
      UserFileManagerServices.instance = new UserFileManagerServices();
    }
    return UserFileManagerServices.instance;
  }

  init(context: Context) {
    this.createUserFileManager(context)
  }

  async scanMediaFiles(): Promise<MediaScanResult> {
    const audioOk = await hasAudioPermission();
    const videoOk = await hasVideoPermission();
    let audioFiles: MediaFile[] = [];
    let videoFiles: MediaFile[] = [];
    const tasks: Promise<void>[] = [];
    if (audioOk) {
      tasks.push(
        this.scanAudioFiles().then(files => {
          audioFiles = files;
        })
      );
    }
    if (videoOk) {
      tasks.push(
        this.scanVideoFiles().then(files => {
          videoFiles = files;
        })
      );
    }
    await Promise.all(tasks);
    return {
      audioFiles,
      videoFiles,
      audioPermission: audioOk,
      videoPermission: videoOk,
    };
  }

  private scanAudioFiles(): Promise<MediaFile[]> {
    return new Promise<MediaFile[]>(async (resolve, reject) => {
      let fileList: MediaFile[] = []
      let fetchResult: userFileManager.FetchResult<userFileManager.FileAsset> | null = null
      try {
        if (!this.userFileManager) {
          Log.showError(TAG, 'scanAudioFiles | userFileManager is undefined')
          resolve(fileList)
          return
        }
        let predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
        let fetchPhotoOption: userFileManager.FetchOptions = {
          // 查询字段,uri,displayName,fileType为默认字段,别的字段不在这里添加时不会返回
          fetchColumns: FETCH_OPTIONS_COMMON_COLUMNS,
          // 查询条件
          predicates: predicates
        }
        // 根据名称搜索  时间排序
        const audioResult = await this.userFileManager.getAudioAssets(fetchPhotoOption);
        fetchResult = audioResult;
        let asset: userFileManager.FileAsset[] = await audioResult.getAllObject();
        for (let i = 0; i < asset.length; i++) {
          let type = FileUtils.getFileType(asset[i].displayName)
          Log.showInfo(TAG, 'type: ' + type + ' uri: ' + asset[i].uri)
          if (type != FileType.INVALID) {
            let mediaFile: MediaFile = new MediaFile({
              filePath: asset[i].uri,
              fileName: asset[i].displayName,
              fileSize: asset[i].get('size') as number,
              fileType: type,
              sourceType: FileSourceType.MEDIA_LIBRARY,
            })
            fileList.push(mediaFile)
          }
        }
        Log.showInfo(TAG, 'scanAudioFiles:length ' + fileList.length)
        resolve(fileList)
      } catch (e) {
        Log.showError(TAG, 'scanAudioFiles failed: ' + JSON.stringify(e));
        reject(e)
      } finally {
        fetchResult?.close()
      }
    })
  }

  private scanVideoFiles(): Promise<MediaFile[]> {
    return new Promise<MediaFile[]>(async (resolve, reject) => {
      let fileList: MediaFile[] = []
      let fetchResult: userFileManager.FetchResult<userFileManager.FileAsset> | null = null
      try {
        if (!this.userFileManager) {
          Log.showError(TAG, 'scanVideoFiles | userFileManager is undefined')
          resolve(fileList)
          return
        }
        let predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
        let fetchPhotoOption: userFileManager.FetchOptions = {
          // 查询字段,uri,displayName,fileType为默认字段,别的字段不在这里添加时不会返回
          fetchColumns: FETCH_OPTIONS_COMMON_COLUMNS,
          // 查询条件
          predicates: predicates
        }
        const VIDEO_EXTENSIONS_ALL = VIDEO_EXTENSIONS.flatMap(ext => [
          ext,
          ext.toUpperCase()
        ]);
        predicates.equalTo('media_type', userFileManager.FileType.VIDEO).and()
          .in('media_suffix', VIDEO_EXTENSIONS_ALL)
        // 根据名称搜索  时间排序
        const videoResult = await this.userFileManager.getPhotoAssets(fetchPhotoOption);
        fetchResult = videoResult;
        let asset: userFileManager.FileAsset[] = await videoResult.getAllObject();
        for (let i = 0; i < asset.length; i++) {
          Log.showInfo(TAG,
            'scanVideoFiles： uri ' + JSON.stringify(asset[i].uri) + ' fileType: ' + JSON.stringify(asset[i].fileType))
          let mediaFile: MediaFile = new MediaFile({
            filePath: asset[i].uri,
            fileName: asset[i].displayName,
            fileSize: asset[i].get('size') as number,
            fileType: asset[i].fileType,
            sourceType: FileSourceType.MEDIA_LIBRARY,
          })
          fileList.push(mediaFile)
        }
        Log.showInfo(TAG, 'scanVideoFiles:length ' + fileList.length)
        resolve(fileList)
      } catch (e) {
        Log.showError(TAG, 'scanVideoFiles failed: ' + JSON.stringify(e));
        reject(e)
      } finally {
        fetchResult?.close()
      }
    })
  }

  deleteFile(uri: string): Promise<DeleteResult> {
    return new Promise<DeleteResult>(async (resolve, reject) => {
      try {
        if (!this.userFileManager) {
          Log.showError(TAG, 'delete | userFileManager is undefined')
          reject({
            msg: 'userFileManager is undefined',
            code: ResultCode.FAIL
          })
          return
        }
        await this.userFileManager.delete(uri)
        resolve({
          msg: 'delete success',
          code: ResultCode.SUCCESS
        })
      } catch (err) {
        let error = err as BusinessError
        Log.showError(TAG, `delete err: ${JSON.stringify(error)}`)
        reject(error)
      }
    })
  }

  /**
   * 获取图库文件信息
   *
   * @param uri 文件(夹)的uri
   * @returns 文件信息
   * */
  getMediaFileInfo(uri: string): Promise<MediaFile> {
    return new Promise<MediaFile>(async (resolve, reject) => {
      let fetchResult: userFileManager.FetchResult<userFileManager.FileAsset> | null = null
      try {
        if (!this.userFileManager) {
          Log.showError(TAG, 'getVideoFileInfo | userFileManager is undefined')
          reject()
          return
        }
        let predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
        let fetchPhotoOption: userFileManager.FetchOptions = {
          // 查询字段,uri,displayName,fileType为默认字段,别的字段不在这里添加时不会返回
          fetchColumns: FETCH_OPTIONS_COMMON_COLUMNS,
          // 查询条件
          predicates: predicates
        }
        predicates.equalTo('uri', uri)
        // 根据名称搜索  时间排序
        const ext = uri.substring(uri.lastIndexOf('.') + 1).toLowerCase();
        const isVideo = VIDEO_EXTENSIONS.includes(ext);
        const isAudio = AUDIO_EXTENSIONS.includes(ext);
        if (isVideo) {
          fetchResult = await this.userFileManager.getPhotoAssets(fetchPhotoOption);
        }
        if (isAudio) {
          fetchResult = await this.userFileManager.getAudioAssets(fetchPhotoOption)
        }
        if (fetchResult) {
          let asset: userFileManager.FileAsset = await fetchResult.getFirstObject();
          let mediaFile: MediaFile = new MediaFile({
            filePath: asset.uri,
            fileName: asset.displayName,
            fileSize: asset.get('size') as number,
            fileType: asset.fileType,
            sourceType: FileSourceType.MEDIA_LIBRARY,
          })
          resolve(mediaFile)
        }
        reject()
      } catch (e) {
        Log.showError(TAG, 'getVideoFileInfo failed: ' + JSON.stringify(e));
        reject(e)
      } finally {
        fetchResult?.close()
      }
    })
  }

  isFileAccess(uri: string) {
    return new Promise<boolean>(async (resolve, reject) => {
      let fetchResult: userFileManager.FetchResult<userFileManager.FileAsset> | null = null
      try {
        if (!this.userFileManager) {
          Log.showError(TAG, 'getVideoFileInfo | userFileManager is undefined')
          reject()
          return
        }
        let predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
        let fetchPhotoOption: userFileManager.FetchOptions = {
          // 查询字段,uri,displayName,fileType为默认字段,别的字段不在这里添加时不会返回
          fetchColumns: FETCH_OPTIONS_COMMON_COLUMNS,
          // 查询条件
          predicates: predicates
        }
        predicates.equalTo('uri', uri)
        // 根据名称搜索  时间排序
        const ext = uri.substring(uri.lastIndexOf('.') + 1).toLowerCase();
        const isVideo = VIDEO_EXTENSIONS.includes(ext);
        const isAudio = AUDIO_EXTENSIONS.includes(ext);
        if (isVideo) {
          fetchResult = await this.userFileManager.getPhotoAssets(fetchPhotoOption);
        }
        if (isAudio) {
          fetchResult = await this.userFileManager.getAudioAssets(fetchPhotoOption)
        }
        if (fetchResult) {
          resolve(fetchResult.getCount() > 0)
        } else {
          reject()
        }
      } catch (e) {
        Log.showError(TAG, 'getVideoFileInfo failed: ' + JSON.stringify(e));
        reject(e)
      } finally {
        fetchResult?.close()
      }
    })
  }

  async getMediaFiles(uris: string[]): Promise<MediaFile[]> {
    Log.showInfo(TAG, `getMediaFiles start, uris.length=${uris?.length ?? 0}`)
    if (!this.userFileManager) {
      Log.showError(TAG, 'getMediaFiles | userFileManager is undefined')
      return []
    }
    if (!uris || uris.length === 0) {
      Log.showInfo(TAG, 'getMediaFiles | uris is empty')
      return []
    }
    let fetchResult: userFileManager.FetchResult<userFileManager.FileAsset> | null = null
    try {
      let predicates: dataSharePredicates.DataSharePredicates =
        new dataSharePredicates.DataSharePredicates()
      Log.showInfo(TAG, `getMediaFiles | query uris=${JSON.stringify(uris)}`)
      let fetchPhotoOption: userFileManager.FetchOptions = {
        fetchColumns: FETCH_OPTIONS_COMMON_COLUMNS,
        predicates: predicates
      }
      // 一次性查询多个 uri
      predicates.beginWrap()
      for (let i = 0; i < uris.length; i++) {
        if (i > 0) {
          predicates.or()
        }
        predicates.equalTo('uri', uris[i])
      }
      predicates.endWrap()
      Log.showInfo(TAG, `getMediaFiles | fetchColumns=${JSON.stringify(FETCH_OPTIONS_COMMON_COLUMNS)}`)
      const result = await this.userFileManager.getPhotoAssets(fetchPhotoOption)
      fetchResult = result
      if (!result) {
        Log.showError(TAG, 'getMediaFiles | fetchResult is null')
        return []
      }
      const mediaFiles: MediaFile[] = []
      let asset: userFileManager.FileAsset[] = await result.getAllObject();
      for (let i = 0; i < asset.length; i++) {
        Log.showInfo(TAG,
          'scanVideoFiles： uri ' + JSON.stringify(asset[i].uri) + ' fileType: ' + JSON.stringify(asset[i].fileType))
        let mediaFile: MediaFile = new MediaFile({
          filePath: asset[i].uri,
          fileName: asset[i].displayName,
          fileSize: asset[i].get('size') as number,
          fileType: asset[i].fileType,
          sourceType: FileSourceType.MEDIA_LIBRARY,
        })
        mediaFiles.push(mediaFile)
      }
      return mediaFiles
    } catch (e) {
      Log.showError(TAG, `getMediaFiles failed: ${JSON.stringify(e)}`)
      return []
    } finally {
      fetchResult?.close()
    }
  }

  /**
   *
   * 创建用户数据管理对象
   */
  private createUserFileManager(context: Context) {
    try {
      // 创建只连接媒体库服务的helper对象
      this.userFileManager = userFileManager.getUserFileMgr(context)
      if (!this.userFileManager) {
        Log.showError(TAG, 'createUserFileManager interface returns an undefined object')
      }
    } catch (error) {
      Log.showError(TAG, 'createUserFileManager failed, errCode:' + error.code + ', errMessage:' + error.message);
    }
  }
}