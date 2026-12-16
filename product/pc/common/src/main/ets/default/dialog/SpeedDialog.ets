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

import { PlaySpeed } from '../constants/PlayerConstants'
import { StyleConstants } from '../constants/StyleConstants'

const TAG = 'SpeedDialog'

@CustomDialog
export struct SpeedDialog {
  controller?: CustomDialogController
  @State playerSpeed: string = PlaySpeed.SPEED_1_00_X
  speedList: PlaySpeed[] = [
    PlaySpeed.SPEED_0_25_X,
    PlaySpeed.SPEED_0_50_X,
    PlaySpeed.SPEED_1_00_X,
    PlaySpeed.SPEED_1_50_X,
    PlaySpeed.SPEED_2_00_X
  ]
  playbackRateClick: (speed: PlaySpeed) => void = () => {
  }

  build() {
    Column() {
      List() {
        ForEach(this.speedList, (item: PlaySpeed, index: number) => {
          ListItem() {
            Text(item)
              .width(StyleConstants.PERCENTAGE_100)
              .height($r('app.float.w_40'))
              .fontColor($r('app.color.bg_white'))
              .textAlign(TextAlign.Center)
              .backgroundColor(this.playerSpeed == item ? $r('app.color.divider_color') :
                $r('app.color.volumeBgColor'))
              .onClick(() => {
                this.playbackRateClick(item)
                this.controller?.close()
              })
          }
        }, (item: string) => item)
      }
      .height($r('app.float.wh_200'))
      .listDirection(Axis.Vertical) // 排列方向
    }
    .width($r('app.float.w_96'))
    .height($r('app.float.wh_216'))
    .borderRadius($r('app.float.w_12'))
    .backgroundColor($r('app.color.volumeBgColor'))
    .padding({ top: $r('app.float.w_8'), bottom: $r('app.float.w_8') })

  }
}