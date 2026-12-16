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

import { Log, StyleConstants, WarningDialog } from '@ohos/pc_common'
import { FileList } from '../components/FileList'
import { SettingBar } from '../components/SettingBar'
import { TitleNav } from '../components/TitleNav'
import { VideoListVM } from '../vm/VideoListVM'

const TAG = 'Video_VideoList'

@ComponentV2
export struct VideoList {
  private videoListVM: VideoListVM = VideoListVM.getInstance()
  private warningDialogController: CustomDialogController | undefined = undefined

  @Monitor('videoListVM.showErrorDialog')
  errorDialogStatChange() {
    Log.showInfo(TAG, ` errorDialogStatChange `);
    if (this.videoListVM.showErrorDialog) {
      this.openWarningDialog()
    }
  }

  build() {
    Column() {
      TitleNav()

      FileList()

      SettingBar()
    }
    .id(`${TAG}_Column`)
    .backgroundColor($r('app.color.bg_ListColor'))
    .width(StyleConstants.PERCENTAGE_30)
    .height(StyleConstants.PERCENTAGE_100)
  }

  openWarningDialog() {
    this.warningDialogController = new CustomDialogController({
      builder: WarningDialog({
        cancel: () => {
          this.warningDialogController?.close()
        },
        confirm: async () => {
          await this.videoListVM.deleteErrorPlayList()
          await this.videoListVM.deleteErrorMediaList()
          this.warningDialogController?.close()
          this.videoListVM.playMediaByIndex(this.videoListVM.currentPlayIndex)
        },
        errorMsg: this.videoListVM.errorMsg
      }),
      onWillDisappear: () => {
        this.videoListVM.showErrorDialog = false
        this.warningDialogController = undefined
      },
      autoCancel: false,
      isModal: true,
      width: $r('app.float.w_397'),
      height: $r('app.float.w_158'),
      cornerRadius: $r('app.float.w_12'),
      borderColor: $r('app.color.settingBorderColor'),
      borderWidth: $r('app.float.w_1'),
      backgroundColor: $r('app.color.settingBgColor')
    })
    this.warningDialogController.open()
  }
}