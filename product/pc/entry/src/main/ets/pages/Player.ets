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

import { FileType, Log, StyleConstants } from '@ohos/pc_common'
import { BottomPlayerTool } from '../components/BottomPlayerTool'
import { PlayerVM } from '../vm/PlayerVM'
import { unifiedDataChannel, uniformTypeDescriptor } from '@kit.ArkData'
import { AudioPlayComponent } from '../components/AudioPlayComponent'
import { PopupViewComponents } from '../components/PopupViewComponents'

const TAG = 'video_Player'

@ComponentV2
export struct Player {
  @Consumer('isExpand') isExpand: boolean = true
  @Local isHover: boolean = false
  isUserHidden: boolean = false
  private playerVM: PlayerVM = PlayerVM.getInstance()

  aboutToAppear(): void {
    this.playerVM.setContext(this.getUIContext())
  }

  @Monitor('playerVM.isFullscreen')
  fullscreenChange() {
    if (this.playerVM.isFullscreen) {
      this.isExpand = false
    } else {
      // 如果是用户隐藏,退出全屏时不显示列表
      this.isExpand = !this.isUserHidden
    }
  }

  @Builder
  popupBuilder() {
    PopupViewComponents({
      showText: this.isExpand ? $r('app.string.tip_sidebar_collapse') : $r('app.string.tip_sidebar_expand')
    })
  }

  getDataFromUdmfRetry(event: DragEvent, callback: (data: DragEvent) => void) {
    Log.showInfo(TAG, 'getDataFromUdmfRetry')
    try {
      let data: UnifiedData = event.getData();
      if (!data) {
        return false;
      }
      let records: unifiedDataChannel.UnifiedRecord[] = data.getRecords();
      if (!records || records.length <= 0) {
        return false;
      }
      callback(event);
      return true;
    } catch (e) {
      console.error(`getData failed, code = ${(e as BusinessError).code}, message = ${(e as BusinessError).message}`);
      return false;
    }
  }

  build() {
    Stack({ alignContent: Alignment.BottomStart }) {
      Stack({ alignContent: Alignment.TopStart }) {
        if (this.playerVM.isBottomLayoutVisible) {
          Image(this.isExpand ? $r('app.media.ic_foldup') : $r('app.media.ic_expand'))
            .id(`${TAG}_Stack_Stack_Image`)
            .width($r('app.float.w_20'))
            .height($r('app.float.w_18'))
            .margin($r('app.float.w_12'))
            .zIndex(4)
            .bindPopup(this.isHover, {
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
              this.isHover = isHover
            })
            .onClick(() => {
              this.isHover = false
              this.isExpand = !this.isExpand
              this.isUserHidden = !this.isExpand // 如果收起了，就认为用户隐藏
            })
        }
        XComponent({
          type: XComponentType.SURFACE, controller: this.playerVM.xComponentController
        })
          .onLoad(() => {
            this.playerVM.setSurfaceId(this.playerVM.xComponentController.getXComponentSurfaceId())
          })
          .id(`${TAG}_Stack_Stack_xComponent`)
          .allowDrop([uniformTypeDescriptor.UniformDataType.VIDEO, uniformTypeDescriptor.UniformDataType.AUDIO])
          .onDrop((dragEvent) => {
            Log.showInfo(TAG, 'onDrop')
            try {
              let data: UnifiedData = dragEvent.getData();
              if (!data) {
                return
              }
              this.playerVM.handleMediaDropAndPlay(data.getRecords())
              dragEvent.setResult(DragResult.DRAG_SUCCESSFUL)
              dragEvent.dragBehavior = DragBehavior.COPY
            } catch (e) {
              Log.showError(TAG,
                `getData failed, code = ${(e as BusinessError).code}, message = ${(e as BusinessError).message}`);
            }
          })
          .onMouse((event?: MouseEvent) => {
            if (this.playerVM.isFullscreen) {
              this.playerVM.autoHideBottomLayout()
            }
          })
          .width(StyleConstants.PERCENTAGE_100)
          .height(StyleConstants.PERCENTAGE_100)
          .backgroundColor(Color.Black)
          .zIndex(1)
          .gesture(TapGesture({ count: 2 }).onAction((event) => {
            this.playerVM.setFullscreen()
          }))
          .gesture(TapGesture({ count: 1 }).onAction((event) => {
            if (this.playerVM.isFullscreen) {
              this.playerVM.playOrPauseClick()
              return
            }
            if (this.playerVM.isBottomLayoutVisible) {
              this.playerVM.hideBottomLayout()
              return
            }
            this.playerVM.autoHideBottomLayout()
          }))
        AudioPlayComponent()
          .zIndex(this.playerVM.playingMediaType == FileType.AUDIO ? 2 : 0)
          .gesture(TapGesture({ count: 2 }).onAction((event) => {
            this.playerVM.setFullscreen()
          }))
        Stack()
          .width(StyleConstants.PERCENTAGE_100)
          .height(StyleConstants.PERCENTAGE_100)
          .backgroundColor($r('app.color.video_mask_background'))
          .zIndex(this.playerVM.isMasked ? 3 : 0)

      }
      .id(`${TAG}_Stack_Stack`)
      .width(StyleConstants.PERCENTAGE_100)
      .height(StyleConstants.PERCENTAGE_100)
      .align(Alignment.TopStart)
      .backgroundColor(Color.Black)
      .zIndex(1)

      BottomPlayerTool()
    }
    .id(`${TAG}_Stack`)
    .layoutWeight(1)
    .height(StyleConstants.PERCENTAGE_100)
    .onAreaChange((oldArea: Area, newArea: Area) => {
      Log.showInfo(TAG, `onAreaChange, newArea : ${JSON.stringify(newArea)}`)
      this.playerVM.setVideoLayoutSize(newArea.width as number, newArea.height as number)
    })
  }
}