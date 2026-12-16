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

import { SettingDialog, StyleConstants } from '@ohos/pc_common';

const TAG = 'SettingBar'

@ComponentV2
export struct SettingBar {
  private settingDialogController?: CustomDialogController;

  build() {
    Row() {
      Row() {
        Image($r('app.media.ic_setting'))
          .id(`${TAG}_Row_Image`)
          .width($r('app.float.w_20'))
          .height($r('app.float.w_18'))
          .margin({ right: $r('app.float.w_5') })
        Text($r('app.string.setting'))
          .id(`${TAG}_Row_Text`)
          .fontSize($r('app.float.font_16'))
          .fontColor($r('app.color.bg_white'))
      }
      .onClick(() => {
        this.openSettingDialog()
      })
    }
    .id(`${TAG}_Row`)
    .width(StyleConstants.PERCENTAGE_100)
    .height($r('app.float.w_48'))
    .border({ color: $r('app.color.divider_color'), style: BorderStyle.Solid, width: { top: $r('app.float.w_1') } })
    .padding({ left: $r('app.float.w_22'), right: $r('app.float.w_22') })
  }

  aboutToDisappear(): void {
    this.settingDialogController?.close();
    this.settingDialogController = undefined;
  }

  private initSettingDialogController() {
    this.settingDialogController = new CustomDialogController({
      builder: SettingDialog({
        isSetting: true,
      }),
      autoCancel: false,
      isModal: true,
      width: $r('app.float.w_546'),
      height: $r('app.float.w_302'),
      cornerRadius: $r('app.float.w_12'),
      borderColor: $r('app.color.settingBorderColor'),
      borderWidth: $r('app.float.w_1'),
      backgroundColor: $r('app.color.settingBgColor')
    });
  }

  openSettingDialog() {
    if (!this.settingDialogController) {
      this.initSettingDialogController();
    }
    this.settingDialogController?.open();
  }
}