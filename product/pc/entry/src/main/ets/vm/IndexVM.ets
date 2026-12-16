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

import { FileAccessResult, Log, MediaPlayerController, PermissionsStat, PlayerEventState } from '@ohos/pc_common';
import { PlayerVM } from './PlayerVM';
import { common } from '@kit.AbilityKit';


const TAG = 'IndexVM'

@ObservedV2
export class IndexVM {
  private static instance: IndexVM;
  public mediaPlayerController: MediaPlayerController;
  public isExternalLaunch: boolean = false
  @Trace public permissionsStat: PermissionsStat = PermissionsStat.NONE_GRANTED
  @Trace public showPermissionDialog: boolean = false
  @Trace public isPreviousEnabled: boolean = false
  @Trace public isPlayEnabled: boolean = false
  @Trace public isNextEnabled: boolean = false

  static getInstance(): IndexVM {
    Log.showInfo(TAG, ` getInstance `);
    if (!IndexVM.instance) {
      IndexVM.instance = new IndexVM();
    }
    return IndexVM.instance;
  }

  private constructor() {
    Log.showInfo(TAG, ` constructor `);
    this.mediaPlayerController = MediaPlayerController.getInstance();
    this.mediaPlayerController.on(TAG, (state, param) => {
      switch (state) {
        case PlayerEventState.PERMISSION_DENIED:
          const state = param as FileAccessResult
          if (state == FileAccessResult.AUDIO_PERMISSION_DENIED) {
            this.permissionsStat = PermissionsStat.VIDEO_PERMISSIONS_GRANTED
          } else if (state == FileAccessResult.VIDEO_PERMISSION_DENIED) {
            this.permissionsStat = PermissionsStat.AUDIO_PERMISSIONS_GRANTED
          }
          this.showPermissionDialog = true
          break
      }
    })
  }

  // 页面销毁时统一收口退出清理；内部消化异常，调用方无需 await。
  async onDestroy(): Promise<void> {
    Log.showError(TAG, ` onDestroy `)
    this.mediaPlayerController.off(TAG)
    try {
      // 先摘掉 PlayerVM 的监听，避免后续停止播放的状态回调驱动已销毁的界面。
      PlayerVM.getInstance().onDestroy()
    } catch (error) {
      // 界面资源释放失败不能阻断进度保存与会话销毁。
      Log.showError(TAG, ` onDestroy ui release error : ${JSON.stringify(error)} `)
    }
    try {
      // 停止播放会把状态重置为 IDLE，进度必须在释放前落盘；
      // 页面销毁与窗口销毁先后不定，数据库可能已关闭，失败只记录不阻断释放。
      await this.mediaPlayerController.saveLastPlaybackInfo()
      await this.mediaPlayerController.releaseForExit()
    } catch (error) {
      Log.showError(TAG, ` onDestroy release error : ${JSON.stringify(error)} `)
    }
  }
}