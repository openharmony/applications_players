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

import { VideoListVM } from '../vm/VideoListVM';
import { DeleteDialog, PopupHoverId, SelectState, StyleConstants } from '@ohos/pc_common';
import { PopupViewComponents } from './PopupViewComponents';
import { PromptAction } from '@kit.ArkUI';

const TAG = 'ToolBarList'

@ComponentV2
export struct ToolBarList {
  @Require @Param videoListVM: VideoListVM;
  @Require @Param selectState: SelectState;
  @Local selectText: string = '';
  @Local hoverId: string = ''
  uiContext: UIContext = this.getUIContext();
  promptAction: PromptAction = this.uiContext.getPromptAction();
  private deleteDialogController?: CustomDialogController;
  private selectUpdateCallback: Callback<void> = () => {
    this.selectText = this.videoListVM.getSelectText();
  };

  @Builder
  popupBuilder(name: string | Resource) {
    PopupViewComponents({
      showText: name
    })
  }

  build() {
    Row() {
      Row() {
        Image(this.getSelectIcon(this.selectState))
          .id(`${TAG}_Row_Row_1_Image`)
          .width($r('app.float.w_16'))
          .height($r('app.float.w_16'))
          .margin({ right: $r('app.float.w_6') })
        Text($r('app.string.select_all'))
          .id(`${TAG}_Row_Row_1_Text`)
          .fontSize($r('app.float.font_16'))
          .fontColor($r('app.color.bg_white'))
      }
      .id(`${TAG}_Row_Row_1`)
      .flexShrink(0)
      .onClick(() => {
        this.videoListVM.stateSelect(this.selectState);
      })

      Row() {
        Text(this.selectText)
          .id(`${TAG}_Row_Row_3_Text`)
          .flexShrink(1)
          .maxLines(1)
          .minFontSize($r('app.float.font_12'))
          .maxFontSize($r('app.float.font_16'))
          .fontColor($r('app.color.bg_white'))
      }
      .id(`${TAG}_Row_Row_3`)
      .layoutWeight(1)

      Row() {
        Image($r('app.media.ic_delete'))
          .id(`${TAG}_Row_Row_2_Image_1`)
          .width($r('app.float.w_32'))
          .height($r('app.float.w_32'))
          .borderRadius(StyleConstants.PERCENTAGE_50)
          .margin({
            left: $r('app.float.w_12'),
            right: this.videoListVM.isPlayList ? 0 : $r('app.float.w_12')
          })
          .bindPopup(this.hoverId == PopupHoverId.DELETE, {
            builder: this.popupBuilder($r('app.string.delete')), // 气泡的内容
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
            this.hoverId = isHover ? PopupHoverId.DELETE : PopupHoverId.NONE
          })
          .onClick(() => {
            this.hoverId = PopupHoverId.NONE
            if (this.videoListVM.isPlayList) {
              this.videoListVM.deletePlayList();
            } else {
              this.openDeleteDialog();
            }
          })
          .visibility(this.selectState !== SelectState.NOT_SELECTED ? Visibility.Visible : Visibility.None)
        Image($r('app.media.ic_add'))
          .id(`${TAG}_Row_Row_2_Image_2`)
          .width($r('app.float.w_32'))
          .height($r('app.float.w_32'))
          .borderRadius(StyleConstants.PERCENTAGE_50)
          .visibility(this.videoListVM.isPlayList || this.selectState === SelectState.NOT_SELECTED ? Visibility.None :
            Visibility.Visible)
          .bindPopup(this.hoverId == PopupHoverId.ADD, {
            builder: this.popupBuilder($r('app.string.add_to_playlist')), // 气泡的内容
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
            this.hoverId = isHover ? PopupHoverId.ADD : PopupHoverId.NONE
          })
          .onClick(() => {
            this.hoverId = PopupHoverId.NONE
            const count = this.videoListVM.addToPlayList();
            setTimeout(() => {
              this.promptAction.openToast({
                message: $r('app.string.toast_add_result', count),
                duration: 2000,
              });
            }, 500)
          })

      }
      .id(`${TAG}_Row_Row_2`)
      .flexShrink(0)
    }
    .id(`${TAG}_Row`)
    .width(StyleConstants.PERCENTAGE_100)
    .height($r('app.float.w_54'))
    .padding({ left: $r('app.float.w_24'), right: $r('app.float.w_16') })
  }

  aboutToAppear(): void {
    this.videoListVM.setSelectUpdateCallback(this.selectUpdateCallback);
    this.selectUpdateCallback();
  }

  aboutToDisappear(): void {
    // 组件销毁后不能再被单例回调，避免访问已失效的组件状态。
    this.videoListVM.setSelectUpdateCallback(() => {
    });
    this.deleteDialogController?.close();
    this.deleteDialogController = undefined;
  }

  getSelectIcon(state: SelectState) {
    switch (state) {
      case SelectState.NOT_SELECTED:
        return $r('app.media.ic_no_select');
      case SelectState.SELECT_SOME:
        return $r('app.media.ic_not_selectall');
      case SelectState.SELECT_ALL:
        return $r('app.media.ic_select');
    }
  }

  openDeleteDialog() {
    if (!this.deleteDialogController) {
      this.initDeleteDialogController();
    }
    this.deleteDialogController?.open();
  }

  private initDeleteDialogController() {
    this.deleteDialogController = new CustomDialogController({
      builder: DeleteDialog({
        cancel: () => {
          this.deleteDialogController?.close();
        },
        confirm: (isRealDelete: boolean) => {
          this.videoListVM.deleteMediaRes(isRealDelete);
          this.deleteDialogController?.close();
        }
      }),
      autoCancel: false,
      isModal: true,
      width: $r('app.float.w_397'),
      height: $r('app.float.w_158'),
      cornerRadius: $r('app.float.w_12'),
      borderColor: $r('app.color.settingBorderColor'),
      borderWidth: $r('app.float.w_1'),
      backgroundColor: $r('app.color.settingBgColor')
    });
  }
}