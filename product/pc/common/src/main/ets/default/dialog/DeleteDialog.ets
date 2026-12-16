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

const TAG = 'DeleteDialog'

@CustomDialog
export struct DeleteDialog {
  controller?: CustomDialogController;
  cancel: () => void = () => {
  };
  confirm: (isRealDelete: boolean) => void = (isRealDelete: boolean) => {
  };
  @State isRealDelete: boolean = false;

  build() {
    Column() {
      Row() {
        Image($r('app.media.ic_close'))
          .id(`${TAG}_Column_Row_1_Image`)
          .width($r('app.float.w_15'))
          .height($r('app.float.w_15'))
          .margin({ right: $r('app.float.w_21') })
          .onClick(() => {
            this.controller?.close();
          })
      }
      .id(`${TAG}_Column_Row_1`)
      .width(StyleConstants.PERCENTAGE_100)
      .height($r('app.float.w_42'))
      .alignItems(VerticalAlign.Center)
      .justifyContent(FlexAlign.End)

      Text($r('app.string.delete_desc_tip'))
        .id(`${TAG}_Column_Text`)
        .fontSize($r('app.float.font_22'))
        .fontColor($r('app.color.bg_white'))
        .margin({ bottom: 42 })

      Row() {
        Text($r('app.string.cancel'))
          .id(`${TAG}_Column_Row_3_Text`)
          .width($r('app.float.w_158'))
          .fontSize($r('app.float.font_22'))
          .fontColor($r('app.color.selectedColor'))
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.cancel();
          })
        Divider()
          .id(`${TAG}_Column_Row_3_Divider`)
          .width($r('app.float.w_2'))
          .height($r('app.float.w_20'))
          .vertical(true)
          .color($r('app.color.divider_vertical_color'))
        Text($r('app.string.delete'))
          .id(`${TAG}_Column_Row_3_Text`)
          .width($r('app.float.w_158'))
          .fontSize($r('app.float.font_22'))
          .fontColor($r('app.color.delete_color'))
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.confirm(this.isRealDelete);
          })
      }
      .id(`${TAG}_Column_Row_3`)
      .width(StyleConstants.PERCENTAGE_100)
      .justifyContent(FlexAlign.Center)
      .alignItems(VerticalAlign.Center)
    }
    .id(`${TAG}_Column`)
    .width(StyleConstants.PERCENTAGE_100)
    .height(StyleConstants.PERCENTAGE_100)
    .backgroundColor($r('app.color.settingBgColor'))
  }
}