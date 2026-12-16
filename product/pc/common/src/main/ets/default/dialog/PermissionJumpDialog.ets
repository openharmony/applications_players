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

import { Callback } from '@kit.BasicServicesKit';
import { PermissionsStat } from '../constants/Constans';
import { StyleConstants } from '../constants/StyleConstants';

const TAG = 'PermissionJumpDialog'

@CustomDialog
export struct PermissionJumpDialog {
  controller?: CustomDialogController;
  tipMsg: Resource = $r('app.string.no_all_permission_dialog');
  permissionsStat: PermissionsStat = PermissionsStat.NONE_GRANTED;
  callBack: Callback<void> = () => {
  }

  aboutToAppear(): void {
    switch (this.permissionsStat) {
      case PermissionsStat.VIDEO_PERMISSIONS_GRANTED: {
        this.tipMsg = $r('app.string.no_audio_permission_dialog')
        break
      }
      case PermissionsStat.AUDIO_PERMISSIONS_GRANTED: {
        this.tipMsg = $r('app.string.no_video_permission_dialog')
        break
      }
      case PermissionsStat.NONE_GRANTED: {
        this.tipMsg = $r('app.string.no_all_permission_dialog')
        break
      }
    }
  }

  build() {
    Column() {
      Row() {
        Image($r('app.media.ic_close'))
          .id(`${TAG}_Column_Row_1_Image`)
          .width($r('app.float.w_15'))
          .height($r('app.float.w_15'))
          .margin({ right: $r('app.float.w_21') })
          .onClick(() => {
            this.controller?.close()
          })
      }
      .id(`${TAG}_Column_Row_1`)
      .width(StyleConstants.PERCENTAGE_100)
      .height($r('app.float.w_42'))
      .alignItems(VerticalAlign.Center)
      .justifyContent(FlexAlign.End)

      Text(this.tipMsg)
        .id(`${TAG}_Column_Text`)
        .width(StyleConstants.PERCENTAGE_100)
        .textAlign(TextAlign.Center)
        .fontSize($r('app.float.font_22'))
        .fontColor($r('app.color.bg_white'))
        .padding({ left: $r('app.float.w_16'), right: $r('app.float.w_16') })
        .layoutWeight(1)

      Row() {
        Text($r('app.string.ok'))
          .id(`${TAG}_Column_Row_2_Text`)
          .width($r('app.float.w_158'))
          .fontSize($r('app.float.font_22'))
          .fontColor($r('app.color.selectedColor'))
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.callBack()
            this.controller?.close()
          })
      }
      .id(`${TAG}_Column_Row_2`)
      .width(StyleConstants.PERCENTAGE_100)
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
      .margin({ bottom: $r('app.float.w_18') })
    }
    .id(`${TAG}_Column`)
    .width(StyleConstants.PERCENTAGE_100)
    .height(StyleConstants.PERCENTAGE_100)
    .justifyContent(FlexAlign.Start)
    .backgroundColor($r('app.color.settingBgColor'))
  }
}