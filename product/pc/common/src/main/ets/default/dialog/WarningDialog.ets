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

import { ErrorMsg, PlayerErrorCode } from '../constants/PlayerConstants';
import { StyleConstants } from '../constants/StyleConstants';
import { Log } from '../utils/Log';

const TAG = 'WarningDialog'

@CustomDialog
export struct WarningDialog {
  controller?: CustomDialogController
  msg: string | Resource = ''
  errorMsg: ErrorMsg | null = null
  // 手机端可按弹框宽度均分按钮，默认仍保持 PC 的固定宽度。
  buttonWidth: Length = $r('app.float.w_158')
  cancel: () => void = () => {
  }
  // 单按钮确认与关闭操作分开，未指定时保留原有关闭行为。
  acknowledge: () => void = (): void => {
    this.cancel();
  }
  confirm: () => void = () => {
  }

  aboutToAppear(): void {
    Log.showInfo(TAG, ` aboutToAppear errorCode : ${this.errorMsg?.code}`);
    switch (this.errorMsg?.code) {
      case PlayerErrorCode.FILE_NOT_FOUND:
        this.msg = $r('app.string.file_not_found_desc')
        break
      case PlayerErrorCode.MEDIA_UNSUPPORTED_FORMAT:
        this.msg = $r('app.string.media_unsupported_format')
        break
      default:
        this.msg = $r('app.string.play_fail_desc')
        break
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
            this.cancel();
          })
      }
      .id(`${TAG}_Column_Row_1`)
      .width(StyleConstants.PERCENTAGE_100)
      .height($r('app.float.w_42'))
      .alignItems(VerticalAlign.Center)
      .justifyContent(FlexAlign.End)

      Text(this.msg)
        .id(`${TAG}_Column_Text`)
        .width(StyleConstants.PERCENTAGE_100)
        .textAlign(TextAlign.Center)
        .fontSize($r('app.float.font_22'))
        .fontColor($r('app.color.bg_white'))

      if (this.errorMsg?.code == PlayerErrorCode.FILE_NOT_FOUND) {
        this.cancelAndConfirmBuilder()
      } else {
        this.cancelBuilder()
      }

    }
    .id(`${TAG}_Column`)
    .width(StyleConstants.PERCENTAGE_100)
    .height(StyleConstants.PERCENTAGE_100)
    .backgroundColor($r('app.color.settingBgColor'))
  }

  @Builder
  cancelBuilder() {
    Row() {
      Text($r('app.string.ok'))
        .id(`${TAG}_Column_Row_2_Text`)
        .width(this.buttonWidth)
        .fontSize($r('app.float.font_22'))
        .fontColor($r('app.color.selectedColor'))
        .textAlign(TextAlign.Center)
        .onClick((): void => {
          this.acknowledge();
        })
    }
    .id(`${TAG}_Column_Row_2`)
    .width(StyleConstants.PERCENTAGE_100)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
    .margin({ top: $r('app.float.w_22') })
  }

  @Builder
  cancelAndConfirmBuilder() {
    Row() {
      Text($r('app.string.cancel'))
        .id(`${TAG}_Column_Row_2_Text`)
        .width(this.buttonWidth)
        .fontSize($r('app.float.font_22'))
        .fontColor($r('app.color.selectedColor'))
        .textAlign(TextAlign.Center)
        .onClick(() => {
          this.cancel();
        })

      Text($r('app.string.delete'))
        .id(`${TAG}_Column_Row_2_Text`)
        .width(this.buttonWidth)
        .fontSize($r('app.float.font_22'))
        .fontColor($r('app.color.delete_color'))
        .textAlign(TextAlign.Center)
        .onClick(() => {
          this.confirm();
        })
    }
    .id(`${TAG}_Column_Row_2`)
    .width(StyleConstants.PERCENTAGE_100)
    .justifyContent(FlexAlign.Center)
    .alignItems(VerticalAlign.Center)
    .margin({ top: $r('app.float.w_22') })
  }
}