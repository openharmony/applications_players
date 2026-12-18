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
import { Log } from '../utils/Log';

const TAG = 'VolumeDialog'

@CustomDialog
export struct VolumeDialog {
  controller?: CustomDialogController
  @State volumeValue: number = 0
  @State volumeIsMute: boolean = false
  @State isHover: boolean = false
  volumeSliderChange: (value: number) => void = () => {
  }
  volumeMuteClick: () => void = () => {
  }

  aboutToAppear(): void {
    Log.showInfo(TAG, ` aboutToAppear `);
  }

  getSoundRes() {
    if (this.volumeIsMute || this.volumeValue <= 0) {
      return $r('app.media.ic_mute')
    }
    if (this.volumeValue <= 33) {
      return $r('app.media.ic_sound_low')
    }
    if (this.volumeValue <= 66) {
      return $r('app.media.ic_sound_medium')
    }
    return $r('app.media.ic_sound_high')
  }

  @Builder
  popupBuilder() {
    Row() {
      Text(this.volumeIsMute ? $r('app.string.tip_unmute') : $r('app.string.tip_mute'))
        .fontSize($r('app.float.font_16'))
        .fontColor($r('app.color.bg_ListColor'))
    }
    .constraintSize({ minHeight: $r('app.float.w_32'), maxWidth: '80%' })
    .padding({
      left: $r('app.float.w_6'),
      right: $r('app.float.w_6'),
      top: $r('app.float.w_6'),
      bottom: $r('app.float.w_6')
    })
  }

  build() {
    Column() {
      Text(this.volumeValue.toString())
        .fontSize($r('app.float.font_20'))
        .fontColor($r('app.color.bg_white'))
      Slider({
        value: this.volumeValue,
        min: StyleConstants.MEDIAPLAYER_VOLUME_MIN,
        max: StyleConstants.MEDIAPLAYER_VOLUME_MAX,
        style: SliderStyle.OutSet,
        direction: Axis.Vertical,
        reverse: true
      })
        .layoutWeight(1)
        .blockColor($r('app.color.bg_white'))
        .trackColor($r('app.color.trackColor'))
        .selectedColor($r('app.color.selectedColor'))
        .trackThickness($r('app.float.w_6'))
        .blockSize({
          width: $r('app.float.w_16'),
          height: $r('app.float.w_16')
        })
        .onChange((value: number, mode: SliderChangeMode) => {
          if (this.volumeValue == value) {
            return
          }
          this.volumeIsMute = false
          this.volumeValue = value
          this.volumeSliderChange(value)
        })
      Image(this.getSoundRes())
        .width($r('app.float.w_40'))
        .height($r('app.float.w_40'))
        .bindPopup(this.isHover, {
          builder: this.popupBuilder(), // 气泡的内容
          placement: Placement.Bottom, // 气泡的弹出位置
          popupColor: Color.White, // 气泡的背景色
          backgroundBlurStyle: BlurStyle.NONE,
          mask: false,
          arrowWidth: 10,
          arrowHeight: 6,
          radius: $r('app.float.w_6'),
          showInSubWindow: false,
        })
        .onHover((isHover) => {
          this.isHover = isHover
        })
        .onClick(() => {
          this.volumeIsMute = !this.volumeIsMute
          this.volumeMuteClick()
        })
    }
    .width($r('app.float.w_48'))
    .height($r('app.float.wh_240'))
    .padding({ top: $r('app.float.w_18') })
    .borderRadius($r('app.float.w_12'))
    .backgroundColor($r('app.color.volumeBgColor'))
  }
}