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

import { VideoListVM } from '../vm/VideoListVM'
import { curves, PromptAction } from '@kit.ArkUI';
import { PopupHoverId, StyleConstants } from '@ohos/pc_common';
import { common } from '@kit.AbilityKit';
import { PopupViewComponents } from './PopupViewComponents';

const TAG = 'TitleNav'

@ComponentV2
export struct TitleNav {
  @Local rotateValue: number = 0;
  animate: boolean = false;
  animateTimer?: number;
  videoListVM: VideoListVM = VideoListVM.getInstance()
  uiContext: UIContext = this.getUIContext();
  promptAction: PromptAction = this.uiContext.getPromptAction();
  @Local hoverId: string = ''

  @Builder
  popupBuilder(name: Resource) {
    PopupViewComponents({
      showText: name
    })
  }

  build() {
    Stack({ alignContent: Alignment.Bottom }) {
      Row() {
        Row() {
          Text($r('app.string.play_list'))
            .width(this.videoListVM.isPlayList ? $r('app.float.w_80') : $r('app.float.w_72'))
            .height($r('app.float.w_58'))
            .fontSize(this.videoListVM.isPlayList ? $r('app.float.font_20') : $r('app.float.font_18'))
            .fontColor(this.videoListVM.isPlayList ? $r('app.color.bg_white') : $r('app.color.navBar_font_color'))
            .margin({ right: $r('app.float.w_20') })
            .border({
              width: { bottom: this.videoListVM.isPlayList ? $r('app.float.w_2') : 0 },
              style: BorderStyle.Solid,
              color: $r('app.color.bg_white')
            })
            .onClick(() => {
              this.videoListVM.setIsPlayList(true);
            })
          Text($r('app.string.media_list'))
            .width(this.videoListVM.isPlayList ? $r('app.float.w_54') : $r('app.float.w_60'))
            .height($r('app.float.w_58'))
            .maxFontSize(this.videoListVM.isPlayList ? $r('app.float.font_18') : $r('app.float.font_20'))
            .minFontSize($r('app.float.font_16'))
            .fontColor(this.videoListVM.isPlayList ? $r('app.color.navBar_font_color') : $r('app.color.bg_white'))
            .border({
              width: { bottom: this.videoListVM.isPlayList ? 0 : $r('app.float.w_2') },
              style: BorderStyle.Solid,
              color: $r('app.color.bg_white')
            })
            .onClick(() => {
              this.videoListVM.setIsPlayList(false);
            })
        }
        .width($r('app.float.w_183'))

        Row() {
          Image($r('app.media.ic_refresh'))
            .id(`${TAG}_Stack_Row_Row_Image_1`)
            .width($r('app.float.w_20'))
            .height($r('app.float.w_20'))
            .rotate({ angle: this.rotateValue })
            .animation({ curve: curves.springMotion() })
            .bindPopup(this.hoverId == PopupHoverId.REFRESH, {
              builder: this.popupBuilder($r('app.string.tip_scan')), // 气泡的内容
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
              this.hoverId = isHover ? PopupHoverId.REFRESH : PopupHoverId.NONE
            })
            .onClick(() => {
              if (this.animate) {
                return
              }
              this.animate = true;
              this.animateTimer = setInterval(() => {
                this.rotateValue += 90;
              }, 200)
              const context = this.uiContext.getHostContext() as common.UIAbilityContext;
              this.videoListVM.scanMediaLibrary(context).then((count: number) => {
                // 权限不足的时候不toast
                if (count === -1) {
                  this.stopAnimation()
                  return
                }
                setTimeout(() => {
                  this.stopAnimation()
                  this.promptAction.openToast({
                    message: $r('app.string.toast_scan_result', count),
                    duration: 2000,
                  });
                }, 800)
              }).catch(() => {
                this.stopAnimation()
              })
            })
          Image($r('app.media.ic_import'))
            .id(`${TAG}_Stack_Row_Row_Image_2`)
            .width($r('app.float.w_20'))
            .height($r('app.float.w_20'))
            .margin({ left: $r('app.float.w_20') })
            .bindPopup(this.hoverId == PopupHoverId.IMPORT, {
              builder: this.popupBuilder($r('app.string.tip_import')), // 气泡的内容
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
              this.hoverId = isHover ? PopupHoverId.IMPORT : PopupHoverId.NONE
            })
            .onClick(() => {
              this.videoListVM.selectAndImportFile().then((count: number) => {
                // 文件管理器未选择文件时认定为取消, 不弹框
                if (count <= -1) {
                  return
                }
                setTimeout(() => {
                  this.promptAction.openToast({
                    message: $r('app.string.toast_import_result', count),
                    duration: 2000,
                  });
                }, 500)
              })
            })
        }
        .id(`${TAG}_Stack_Row_Row`)
        .visibility(this.videoListVM.isPlayList ? Visibility.Hidden : Visibility.Visible)
      }
      .id(`${TAG}_Stack_Row`)
      .width(StyleConstants.PERCENTAGE_100)
      .height($r('app.float.w_60'))
      .padding({ left: $r('app.float.w_20'), right: $r('app.float.w_20') })
      .justifyContent(FlexAlign.SpaceBetween)

      Divider()
        .id(`${TAG}_Stack_Divider`)
        .width(StyleConstants.PERCENTAGE_100)
        .height($r('app.float.w_2'))
        .color($r('app.color.divider_color'))
    }
    .id(`${TAG}_Stack`)
    .width(StyleConstants.PERCENTAGE_100)
    .height($r('app.float.w_60'))
  }

  aboutToAppear(): void {
  }

  aboutToDisappear(): void {
    this.stopAnimation();
  }

  /**
   * 停止动画并清理定时器
   */
  private stopAnimation(): void {
    if (this.animateTimer !== undefined) {
      clearInterval(this.animateTimer);
      this.animateTimer = undefined;
    }
    this.animate = false;
  }
}