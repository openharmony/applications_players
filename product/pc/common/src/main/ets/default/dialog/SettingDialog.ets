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

import { StyleConstants } from '../constants/StyleConstants';
import { UserPreferenceController } from '../controller/UserPreferenceController';
import { AppUtils } from '../utils/AppUtils';

const TAG = 'SettingDialog'

@CustomDialog
export struct SettingDialog {
  controller?: CustomDialogController;
  @State isSetting: boolean = true;
  @State versionName: string = '';

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Image($r('app.media.ic_close'))
        .id(`${TAG}_Stack_Image`)
        .width($r('app.float.w_15'))
        .height($r('app.float.w_15'))
        .margin({ right: $r('app.float.w_21') })
        .zIndex(2)
        .onClick(() => {
          this.controller?.close();
        })
      Column() {
        Column() {
          Text($r('app.string.privacy'))
            .id(`${TAG}_Column_Column_1_Text`)
            .width(StyleConstants.PERCENTAGE_100)
            .fontSize($r('app.float.font_20'))
            .fontColor($r('app.color.bg_white'))
            .margin({ bottom: $r('app.float.w_15') })
          Row() {
            Column() {
              Text($r('app.string.remember_recent'))
                .id(`${TAG}_Column_Column_1_Row_Column_Text_1`)
                .width(StyleConstants.PERCENTAGE_100)
                .fontSize($r('app.float.font_20'))
                .fontColor($r('app.color.bg_white'))
                .margin({ bottom: $r('app.float.w_10') })
              Text($r('app.string.remember_recent_desc'))
                .id(`${TAG}_Column_Column_1_Row_Column_Text_2`)
                .width(StyleConstants.PERCENTAGE_100)
                .fontSize($r('app.float.font_16'))
                .fontColor($r('app.color.navBar_font_color'))
            }
            .id(`${TAG}_Column_Column_1_Row_Column`)
            .layoutWeight(1)

            Image(this.isSetting ? $r('app.media.private_open') : $r('app.media.private_close'))
              .id(`${TAG}_Column_Column_1_Row_Image`)
              .width($r('app.float.w_48'))
              .height($r('app.float.w_28'))
              .onClick(() => {
                this.setRememberRecentMedia();
              })
          }
          .id(`${TAG}_Column_Column_1_Row`)
          .width(StyleConstants.PERCENTAGE_100)
          .height($r('app.float.w_80'))
          .justifyContent(FlexAlign.SpaceBetween)
          .backgroundColor($r('app.color.settingItemBgColor'))
          .padding($r('app.float.w_15'))
          .border({
            style: BorderStyle.Solid,
            color: $r('app.color.settingItemBorderColor'),
            radius: $r('app.float.w_8'),
            width: $r('app.float.w_1')
          })
        }
        .id(`${TAG}_Column_Column_1`)

        Column() {
          Text($r('app.string.about'))
            .width(StyleConstants.PERCENTAGE_100)
            .fontSize($r('app.float.font_20'))
            .fontColor($r('app.color.bg_white'))
            .margin({ bottom: $r('app.float.w_15') })
          Column() {
            Text($r('app.string.EntryAbility_label'))
              .width(StyleConstants.PERCENTAGE_100)
              .fontSize($r('app.float.font_20'))
              .fontColor($r('app.color.bg_white'))
              .margin({ bottom: $r('app.float.w_10') })
            Text($r('app.string.version_number', this.versionName))
              .width(StyleConstants.PERCENTAGE_100)
              .fontSize($r('app.float.font_16'))
              .fontColor($r('app.color.navBar_font_color'))
          }
          .width(StyleConstants.PERCENTAGE_100)
          .height($r('app.float.w_80'))
          .backgroundColor($r('app.color.settingItemBgColor'))
          .padding($r('app.float.w_15'))
          .border({
            style: BorderStyle.Solid,
            color: $r('app.color.settingItemBorderColor'),
            radius: $r('app.float.w_8'),
            width: $r('app.float.w_1')
          })
        }
        .id(`${TAG}_Column_Column_2`)
      }
      .id(`${TAG}_Column`)
      .width(StyleConstants.PERCENTAGE_100)
      .height(StyleConstants.PERCENTAGE_100)
      .justifyContent(FlexAlign.SpaceBetween)
      .zIndex(1)
    }
    .id(`${TAG}_Stack`)
    .width(StyleConstants.PERCENTAGE_100)
    .height(StyleConstants.PERCENTAGE_100)
    .backgroundColor($r('app.color.settingBgColor'))
    .padding({
      left: $r('app.float.w_20'),
      right: $r('app.float.w_20'),
      top: $r('app.float.w_26'),
      bottom: $r('app.float.w_28')
    })
  }

  aboutToAppear() {
    AppUtils.getBundleInfo().then((bundleInfo) => {
      if (bundleInfo) {
        this.versionName = bundleInfo.versionName;
      }
    })

    this.getRememberRecentMedia();
  }

  async getRememberRecentMedia() {
    this.isSetting = await UserPreferenceController.getInstance().getRememberRecentMedia();
  }

  async setRememberRecentMedia() {
    const enabled = !this.isSetting;
    UserPreferenceController.getInstance().setRememberRecentMedia(enabled).then((success: boolean) => {
      if (success) {
        this.isSetting = enabled;
      }
    });
  }
}