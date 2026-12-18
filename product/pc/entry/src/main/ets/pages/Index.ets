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

import {
  reqPermissionsFromUser,
  StyleConstants,
  Log,
  PermissionsStat,
  jumpSettingsPrivacy,
} from '@ohos/pc_common'
import { Player } from './Player'
import { VideoList } from './VideoList'
import { common } from '@kit.AbilityKit'
import { PermissionJumpDialog } from '@ohos/pc_common'
import { VideoListVM } from '../vm/VideoListVM'
import { IndexVM } from '../vm/IndexVM'
import { KeyCode } from '@kit.InputKit'

const TAG = 'Video_Index'

@Entry
@ComponentV2
struct Index {
  @Provider('isExpand') isExpand: boolean = true
  private indexVM: IndexVM = IndexVM.getInstance()
  // 权限未授予弹框
  private pmJumpDialogController: CustomDialogController | undefined

  aboutToAppear(): void {
    // 外部 URI 启动时延后到扫描申请权限，其余启动保持原流程。
    if (!this.indexVM.isExternalLaunch) {
      reqPermissionsFromUser(this.getUIContext().getHostContext() as common.UIAbilityContext, (permissionsStat) => {
        this.indexVM.permissionsStat = permissionsStat
      });
    }
    setTimeout(async (): Promise<void> => {
      const videoListVM = VideoListVM.getInstance();
      // 先完成播放列表恢复或清空，避免媒体库按旧列表生成已添加标识。
      await videoListVM.initPlayerResList();
      await videoListVM.initMediaResList();
    }, 500)
  }

  aboutToDisappear(): void {
    this.pmJumpDialogController = undefined
    this.indexVM.onDestroy()
  }

  @Monitor('indexVM.showPermissionDialog')
  permissionsStatChange() {
    Log.showInfo(TAG, ` permissionsStatChange `);
    if (this.indexVM.showPermissionDialog) {
      this.openPmJumpDialog(this.indexVM.permissionsStat)
    }
  }

  openPmJumpDialog(permissionsStat: PermissionsStat) {
    this.pmJumpDialogController = new CustomDialogController({
      builder: PermissionJumpDialog({
        permissionsStat: permissionsStat,
        callBack: () => {
          jumpSettingsPrivacy(this.getUIContext().getHostContext() as common.UIAbilityContext)
        }
      }),
      onWillDisappear: () => {
        this.indexVM.showPermissionDialog = false
        this.pmJumpDialogController = undefined
      },
      autoCancel: false,
      isModal: true,
      width: $r('app.float.w_450'),
      height: $r('app.float.wh_200'),
      cornerRadius: $r('app.float.w_12'),
      borderColor: $r('app.color.settingBorderColor'),
      borderWidth: $r('app.float.w_1'),
      backgroundColor: $r('app.color.settingBgColor')
    })
    this.pmJumpDialogController.open()
  }

  build() {
    Row() {
      if (this.isExpand) {
        VideoList()
      }
      Player()
    }
    .id(`${TAG}_Row`)
    .width(StyleConstants.PERCENTAGE_100)
    .height(StyleConstants.PERCENTAGE_100)
    .onKeyEvent((event) => {
      Log.showInfo(TAG, ` onKeyEvent event : ${JSON.stringify(event)} `);
      if (event.keyCode == KeyCode.KEYCODE_ESCAPE) {
        event.stopPropagation()
      }
    })
  }
}