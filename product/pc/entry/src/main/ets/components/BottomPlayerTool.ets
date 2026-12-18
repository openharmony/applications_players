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
  getLoopIcon,
  Log,
  LoopPlayState,
  PlaySpeed,
  PopupHoverId,
  SpeedDialog,
  StyleConstants,
  VolumeDialog
} from '@ohos/pc_common'
import { PlayerVM } from '../vm/PlayerVM'
import { componentUtils } from '@kit.ArkUI'
import { speedDialogOffsetCalc, volumeDialogOffsetCalc } from '../utils/DialogUtils'
import { PopupViewComponents } from './PopupViewComponents'
import { IndexVM } from '../vm/IndexVM'

const TAG = 'BottomPlayerTool'
const NAME_MARQUEE_STEP = 6
const NAME_MARQUEE_LOOP = -1

@ComponentV2
export struct BottomPlayerTool {
  private playerVM: PlayerVM = PlayerVM.getInstance()
  private indexVM: IndexVM = IndexVM.getInstance()
  private volumeDialogController: CustomDialogController | undefined = undefined
  private speedDialogController: CustomDialogController | undefined = undefined
  @Local isClickVolume: boolean = false
  @Local isClickSpeed: boolean = false
  @Local offsetDx: number = 0
  @Local offsetDy: number = 0
  @Local isPlayNameShow: boolean = false

  @Builder
  popupBuilder() {
    PopupViewComponents({
      showText: this.playerVM.getBottomPlayerPopupText()
    })
  }

  getSoundRes() {
    if (this.playerVM.volumeIsMute || this.playerVM.volumeValue <= 0) {
      return $r('app.media.ic_mute')
    }
    if (this.playerVM.volumeValue <= 33) {
      return $r('app.media.ic_sound_low')
    }
    if (this.playerVM.volumeValue <= 66) {
      return $r('app.media.ic_sound_medium')
    }
    return $r('app.media.ic_sound_high')
  }

  build() {
    Column() {
      Row() {
        Text(this.playerVM.playTimeFormat)
          .id(`${TAG}_Column_Row_Text_1`)
          .width($r('app.float.w_80'))
          .fontSize($r('app.float.font_20'))
          .fontColor($r('app.color.durationFontColor'))
          .bindPopup(this.playerVM.bottomPlayerHoverId == PopupHoverId.PLAY_TIME, {
            builder: this.popupBuilder(), // 气泡的内容
            placement: Placement.Top, // 气泡的弹出位置
            popupColor: Color.White, // 气泡的背景色
            backgroundBlurStyle: BlurStyle.NONE,
            mask: false,
            arrowWidth: 10,
            arrowHeight: 6,
            radius: $r('app.float.w_6'),
            showInSubWindow: false,
          })
          .onHover((isHover) => {
            this.playerVM.bottomPlayerHoverId = isHover ? PopupHoverId.PLAY_TIME : PopupHoverId.NONE
          })
        Slider({
          value: this.playerVM.playTime,
          min: 0,
          max: this.playerVM.totalTime,
          step: 1000,
          style: SliderStyle.OutSet
        })
          .id(`${TAG}_Column_Row_Slider`)
          .layoutWeight(1)
          .blockColor($r('app.color.bg_white'))
          .trackColor($r('app.color.trackColor'))
          .selectedColor($r('app.color.selectedColor'))
          .enabled(this.playerVM.playMediaName != '')
          .onChange((value: number, mode: SliderChangeMode) => {
            this.playerVM.autoHideBottomLayout()
            this.playerVM.playSliderChange(value, mode)
          })
        Text(this.playerVM.totalTimeFormat)
          .id(`${TAG}_Column_Row_Text_2`)
          .width($r('app.float.w_80'))
          .fontSize($r('app.float.font_20'))
          .fontColor($r('app.color.durationFontColor'))
          .bindPopup(this.playerVM.bottomPlayerHoverId == PopupHoverId.TOTAL_TIME, {
            builder: this.popupBuilder(), // 气泡的内容
            placement: Placement.Top, // 气泡的弹出位置
            popupColor: Color.White, // 气泡的背景色
            backgroundBlurStyle: BlurStyle.NONE,
            mask: false,
            arrowWidth: 10,
            arrowHeight: 6,
            radius: $r('app.float.w_6'),
            showInSubWindow: false,
          })
          .onHover((isHover) => {
            this.playerVM.bottomPlayerHoverId = isHover ? PopupHoverId.TOTAL_TIME : PopupHoverId.NONE
          })
      }
      .id(`${TAG}_Column_Row`)
      .width(StyleConstants.PERCENTAGE_100)
      .height($r('app.float.w_54'))
      .alignItems(VerticalAlign.Center)
      .justifyContent(FlexAlign.SpaceBetween)
      .padding({ left: $r('app.float.w_25'), right: $r('app.float.w_22') })

      Row() {
        Row() {
          Text(this.playerVM.playMediaName)
            .id(`${TAG}_Column_Stack_Row_Text`)
            .width(StyleConstants.PERCENTAGE_100)
            .fontSize($r('app.float.font_24'))
            .fontColor($r('app.color.bg_white'))
            .padding({ right: $r('app.float.w_10') })
            .maxLines(1)
            .textOverflow({
              overflow: (this.playerVM.isPlaying || this.isPlayNameShow) ? TextOverflow.MARQUEE : TextOverflow.Ellipsis
            })
            .marqueeOptions({
              start: this.playerVM.isPlaying || this.isPlayNameShow,
              fromStart: true,
              step: NAME_MARQUEE_STEP,
              loop: NAME_MARQUEE_LOOP,
              delay: 0,
              fadeout: false,
              marqueeStartPolicy: MarqueeStartPolicy.DEFAULT
            })
            .onMarqueeStateChange((state: MarqueeState) => {
              if (state == MarqueeState.START) {
                // "收到状态: START";
              } else if (state == MarqueeState.BOUNCE) {
                // "收到状态: BOUNCE";
              } else if (state == MarqueeState.FINISH) {
                // "收到状态: FINISH";
              }
            })
            .onHover((isHover: boolean) => {
              Log.showInfo(TAG, `isHover: ${isHover}`)
              this.isPlayNameShow = isHover
            })
        }
        .id(`${TAG}_Column_Stack_Row_1`)
        .width(StyleConstants.PERCENTAGE_35)
        .constraintSize({ minWidth: $r('app.float.w_210'), maxWidth: $r('app.float.w_302') })
        .height($r('app.float.w_32'))
        .align(Alignment.Start)

        Row() {
          Image($r('app.media.ic_previous'))
            .id(`${TAG}_Column_Stack_Row_2_Image_1`)
            .width($r('app.float.w_23'))
            .height($r('app.float.w_21'))
            .enabled(this.indexVM.isPreviousEnabled)
            .opacity(this.indexVM.isPreviousEnabled ? 1 : 0.6)
            .bindPopup(this.playerVM.bottomPlayerHoverId == PopupHoverId.PREVIOUS, {
              builder: this.popupBuilder(), // 气泡的内容
              placement: Placement.Top, // 气泡的弹出位置
              popupColor: Color.White, // 气泡的背景色
              backgroundBlurStyle: BlurStyle.NONE,
              mask: false,
              arrowWidth: 10,
              arrowHeight: 6,
              radius: $r('app.float.w_6'),
              showInSubWindow: false,
            })
            .onHover((isHover) => {
              this.playerVM.bottomPlayerHoverId = isHover ? PopupHoverId.PREVIOUS : PopupHoverId.NONE
            })
            .onClick(() => {
              this.playerVM.autoHideBottomLayout()
              this.playerVM.previousClick()
            })
          Image(this.playerVM.isPlaying ? $r('app.media.ic_pause') : $r('app.media.ic_play'))
            .id(`${TAG}_Column_Stack_Row_2_Image_2`)
            .width($r('app.float.w_60'))
            .height($r('app.float.w_60'))
            .margin({ left: $r('app.float.w_40'), right: $r('app.float.w_40') })
            .enabled(this.indexVM.isPlayEnabled)
            .opacity(this.indexVM.isPlayEnabled ? 1 : 0.6)
            .bindPopup(this.playerVM.bottomPlayerHoverId == PopupHoverId.PLAY_TOGGLE, {
              builder: this.popupBuilder(), // 气泡的内容
              placement: Placement.Top, // 气泡的弹出位置
              popupColor: Color.White, // 气泡的背景色
              backgroundBlurStyle: BlurStyle.NONE,
              mask: false,
              arrowWidth: 10,
              arrowHeight: 6,
              radius: $r('app.float.w_6'),
              showInSubWindow: false,
            })
            .onHover((isHover) => {
              this.playerVM.bottomPlayerHoverId = isHover ? PopupHoverId.PLAY_TOGGLE : PopupHoverId.NONE
            })
            .onClick(() => {
              this.playerVM.autoHideBottomLayout()
              this.playerVM.playOrPauseClick()
            })
          Image($r('app.media.ic_next'))
            .id(`${TAG}_Column_Stack_Row_2_Image_3`)
            .width($r('app.float.w_23'))
            .height($r('app.float.w_21'))
            .enabled(this.indexVM.isNextEnabled)
            .opacity(this.indexVM.isNextEnabled ? 1 : 0.6)
            .bindPopup(this.playerVM.bottomPlayerHoverId == PopupHoverId.NEXT, {
              builder: this.popupBuilder(), // 气泡的内容
              placement: Placement.Top, // 气泡的弹出位置
              popupColor: Color.White, // 气泡的背景色
              backgroundBlurStyle: BlurStyle.NONE,
              mask: false,
              arrowWidth: 10,
              arrowHeight: 6,
              radius: $r('app.float.w_6'),
              showInSubWindow: false,
            })
            .onHover((isHover) => {
              this.playerVM.bottomPlayerHoverId = isHover ? PopupHoverId.NEXT : PopupHoverId.NONE
            })
            .onClick(() => {
              this.playerVM.autoHideBottomLayout()
              this.playerVM.nextClick()
            })
        }
        .id(`${TAG}_Column_Stack_Row_2`)
        .align(Alignment.Center)
        .justifyContent(FlexAlign.Center)
        .layoutWeight(1)

        Row() {
          Column() {
            Text(this.playerVM.playSpeed == PlaySpeed.SPEED_1_00_X ? $r('app.string.speed_Multiplier') :
              `${this.playerVM.playSpeed}`)
              .id(`${TAG}_Column_Stack_Row_3_Text`)
              .fontSize($r('app.float.font_20'))
              .fontColor($r('app.color.bg_white'))
              .textAlign(TextAlign.Center)
              .bindPopup(this.playerVM.bottomPlayerHoverId == PopupHoverId.PLAY_SPEED, {
                builder: this.popupBuilder(), // 气泡的内容
                placement: Placement.Top, // 气泡的弹出位置
                popupColor: Color.White, // 气泡的背景色
                backgroundBlurStyle: BlurStyle.NONE,
                mask: false,
                arrowWidth: 10,
                arrowHeight: 6,
                radius: $r('app.float.w_6'),
                showInSubWindow: false,
              })
              .onHover((isHover) => {
                this.playerVM.bottomPlayerHoverId = isHover ? PopupHoverId.PLAY_SPEED : PopupHoverId.NONE
              })
          }
          .id(`${TAG}_Column_Stack_Row_3_Column`)
          .width($r('app.float.w_58'))
          .height($r('app.float.w_40'))
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            // 弹框打开时长显底部控制栏
            this.playerVM.showBottomLayout()
            const info = this.getComponentInfo(`${TAG}_Column_Stack_Row_3_Column`)
            this.offsetDx = info.windowOffset.x
            this.offsetDy = info.windowOffset.y
            this.openSpeedDialog()
          })


          Image(getLoopIcon(this.playerVM.loopPlayState))
            .id(`${TAG}_Column_Stack_Row_3_Row_1_Image`)
            .width($r('app.float.w_40'))
            .height($r('app.float.w_40'))
            .bindPopup(this.playerVM.bottomPlayerHoverId == PopupHoverId.LOOP_MODE, {
              builder: this.popupBuilder(), // 气泡的内容
              placement: Placement.Top, // 气泡的弹出位置
              popupColor: Color.White, // 气泡的背景色
              backgroundBlurStyle: BlurStyle.NONE,
              mask: false,
              arrowWidth: 10,
              arrowHeight: 6,
              radius: $r('app.float.w_6'),
              showInSubWindow: false,
            })
            .onHover((isHover) => {
              this.playerVM.bottomPlayerHoverId = isHover ? PopupHoverId.LOOP_MODE : PopupHoverId.NONE
            })
            .onClick(() => {
              this.playerVM.autoHideBottomLayout()
              let state: LoopPlayState = this.playerVM.getLoopPlayState(this.playerVM.loopPlayState)
              this.playerVM.setLoopPlayState(state)
            })

          Image(this.getSoundRes())
            .id(`${TAG}_Column_Stack_Row_3_Row_2_Image`)
            .width($r('app.float.w_40'))
            .height($r('app.float.w_40'))
            .bindPopup(this.playerVM.bottomPlayerHoverId == PopupHoverId.VOLUME, {
              builder: this.popupBuilder(), // 气泡的内容
              placement: Placement.Top, // 气泡的弹出位置
              popupColor: Color.White, // 气泡的背景色
              backgroundBlurStyle: BlurStyle.NONE,
              mask: false,
              arrowWidth: 10,
              arrowHeight: 6,
              radius: $r('app.float.w_6'),
              showInSubWindow: false,
            })
            .onHover((isHover) => {
              this.playerVM.bottomPlayerHoverId = isHover ? PopupHoverId.VOLUME : PopupHoverId.NONE
            })
            .onClick(() => {
              // 弹框打开时长显底部控制栏
              this.playerVM.showBottomLayout()
              const info = this.getComponentInfo(`${TAG}_Column_Stack_Row_3_Row_2_Image`)
              this.offsetDx = info.windowOffset.x
              this.offsetDy = info.windowOffset.y
              this.openVolumeDialog()
            })

          Image(this.playerVM.isFullscreen ? $r('app.media.ic_exit_fullscreen') : $r('app.media.ic_fullscreen'))
            .id(`${TAG}_Column_Stack_Row_3_Row_3_Image`)
            .width($r('app.float.w_40'))
            .height($r('app.float.w_40'))
            .bindPopup(this.playerVM.bottomPlayerHoverId == PopupHoverId.FULLSCREEN, {
              builder: this.popupBuilder(), // 气泡的内容
              placement: Placement.Top, // 气泡的弹出位置
              popupColor: Color.White, // 气泡的背景色
              backgroundBlurStyle: BlurStyle.NONE,
              mask: false,
              arrowWidth: 10,
              arrowHeight: 6,
              radius: $r('app.float.w_6'),
              showInSubWindow: false,
            })
            .onHover((isHover) => {
              this.playerVM.bottomPlayerHoverId = isHover ? PopupHoverId.FULLSCREEN : PopupHoverId.NONE
            })
            .onClick(() => {
              this.playerVM.setFullscreen()
            })
        }
        .id(`${TAG}_Column_Stack_Row_3`)
        .width(StyleConstants.PERCENTAGE_30)
        .constraintSize({
          minWidth: $r('app.float.w_210'),
          maxWidth: $r('app.float.wh_240')
        })
        .justifyContent(FlexAlign.SpaceBetween)
      }
      .id(`${TAG}_Column_Stack`)
      .width(StyleConstants.PERCENTAGE_100)
      .padding({ left: $r('app.float.w_25'), right: $r('app.float.w_22') })
    }
    .id(`${TAG}_Column`)
    .width(StyleConstants.PERCENTAGE_100)
    .height($r('app.float.w_146'))
    .align(Alignment.Bottom)
    .backgroundColor($r('app.color.player_tool_background'))
    .translate({
      y: this.playerVM.isBottomLayoutVisible ? '0px' : '146px'
    })
    .opacity(this.playerVM.isBottomLayoutVisible ? 1 : 0)
    .animation({
      duration: 300,
      curve: Curve.EaseOut
    })
    .zIndex(2)
  }

  getComponentInfo(id: string): componentUtils.ComponentInfo {
    return this.getUIContext().getComponentUtils().getRectangleById(id);
  }

  openVolumeDialog() {
    this.volumeDialogController = new CustomDialogController({
      builder: VolumeDialog({
        volumeValue: this.playerVM.volumeValue,
        volumeIsMute: this.playerVM.volumeIsMute,
        volumeSliderChange: (value: number) => {
          this.playerVM.volumeSliderChange(value)
        },
        volumeMuteClick: () => {
          this.playerVM.volumeMuteClick()
        },
      }),
      onWillDismiss: () => {
        this.volumeDialogController?.close()
        this.volumeDialogController = undefined
        // 弹框关闭时计时关闭底部控制栏
        this.playerVM.autoHideBottomLayout()
      },
      autoCancel: true,
      isModal: true,
      width: $r('app.float.w_48'),
      height: $r('app.float.wh_240'),
      offset: volumeDialogOffsetCalc(px2vp(this.offsetDx), px2vp(this.offsetDy)),
      openAnimation: { duration: 100, curve: 'linear' },
      closeAnimation: { duration: 100, curve: 'linear' },
      alignment: DialogAlignment.TopStart,
      cornerRadius: $r('app.float.w_12'),
      borderColor: $r('app.color.settingBorderColor'),
      borderWidth: $r('app.float.w_1'),
      backgroundColor: $r('app.color.settingBgColor')
    })
    this.volumeDialogController.open()
  }

  openSpeedDialog() {
    this.speedDialogController = new CustomDialogController({
      builder: SpeedDialog({
        playerSpeed: this.playerVM.playSpeed,
        playbackRateClick: (value: PlaySpeed) => {
          this.playerVM.setPlaybackRate(value)
          this.playerVM.autoHideBottomLayout()
        },
      }),
      onWillDismiss: () => {
        // 弹框关闭时计时关闭底部控制栏
        this.playerVM.autoHideBottomLayout()
        this.speedDialogController?.close()
        this.speedDialogController = undefined
      },
      autoCancel: true,
      isModal: true,
      width: $r('app.float.w_96'),
      height: $r('app.float.wh_216'),
      offset: speedDialogOffsetCalc(px2vp(this.offsetDx), px2vp(this.offsetDy)),
      openAnimation: { duration: 100, curve: 'linear' },
      closeAnimation: { duration: 100, curve: 'linear' },
      alignment: DialogAlignment.TopStart,
      cornerRadius: $r('app.float.w_12'),
      borderColor: $r('app.color.settingBorderColor'),
      borderWidth: $r('app.float.w_1'),
      backgroundColor: $r('app.color.settingBgColor')
    })
    this.speedDialogController.open()
  }
}