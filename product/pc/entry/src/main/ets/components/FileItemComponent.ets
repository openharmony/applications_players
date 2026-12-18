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

import { getMediaIcon, Log, MediaItem, StyleConstants } from '@ohos/pc_common'
import { VideoListVM } from '../vm/VideoListVM'
import { PlayerVM } from '../vm/PlayerVM'
import { PopupViewComponents } from './PopupViewComponents'

const TAG = 'FileItemComponent'
const NAME_MARQUEE_STEP = 6
const NAME_MARQUEE_LOOP = -1

@ComponentV2
export struct FileItemComponent {
  @Require @Param index: number
  @Require @Param mediaItem: MediaItem
  @Require @Param videoListVM: VideoListVM
  @Local isCheck: boolean = false
  @Local isHover: boolean = false
  @Local tapLock: boolean = false
  private playerVM: PlayerVM = PlayerVM.getInstance()

  @Computed
  get isNameScrolling(): boolean {
    return this.videoListVM.isPlayList && this.playerVM.isPlaying &&
      this.videoListVM.currentPlayUri === this.mediaItem.uri
  }

  @Builder
  inPlaylistBadge() {
    Row() {
      if (!this.videoListVM.isPlayList && this.mediaItem.inPlaylist) {
        Image($r('app.media.in_playlist'))
          .width($r('app.float.w_24'))
          .height($r('app.float.w_18'))
          .draggable(false)
      }
    }
    .width($r('app.float.w_24'))
    .height($r('app.float.w_18'))
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  popupBuilder(name: string) {
    PopupViewComponents({
      showText: name
    })
  }

  @Styles
  TimeoutPopup() {
    .bindPopup(this.isHover && !this.isNameScrolling, {
      builder: this.popupBuilder(this.mediaItem.name), // 气泡的内容
      placement: Placement.TopLeft, // 气泡的弹出位置
      popupColor: Color.White, // 气泡的背景色
      backgroundBlurStyle: BlurStyle.NONE,
      mask: false,
      arrowWidth: 10,
      arrowHeight: 6,
      radius: $r('app.float.w_6'),
      showInSubWindow: false,
      offset: { y: 20, x: 30 }
    })
  }

  build() {
    Row() {
      Image(this.mediaItem.isSelected ? $r('app.media.ic_select') : $r('app.media.ic_no_select'))
        .id(`${TAG}_Row_Row_Image_1`)
        .width($r('app.float.w_16'))
        .height($r('app.float.w_16'))
        .margin({ right: $r('app.float.w_16') })
        .onClick(() => {
          this.checkItem();
        })
      Row() {
        Image(getMediaIcon(this.mediaItem.type))
          .id(`${TAG}_Row_Row_Image_2`)
          .width($r('app.float.w_21'))
          .height($r('app.float.w_20'))
          .margin({ right: $r('app.float.w_8') })
        Text(this.mediaItem.name)
          .id(`${TAG}_Row_Row_Text`)
          .layoutWeight(1)
          .fontSize($r('app.float.font_16'))
          .fontColor($r('app.color.bg_white'))
          .maxLines(1)
          .wordBreak(WordBreak.BREAK_ALL)
          .textOverflow({ overflow: this.isNameScrolling ? TextOverflow.MARQUEE : TextOverflow.Ellipsis })
          .marqueeOptions({
            start: this.isNameScrolling,
            fromStart: true,
            step: NAME_MARQUEE_STEP,
            loop: NAME_MARQUEE_LOOP,
            marqueeStartPolicy: MarqueeStartPolicy.DEFAULT
          })
        Text(this.mediaItem.sizeFormat)
          .id(`${TAG}_Text`)
          .fontSize($r('app.float.font_16'))
          .fontColor($r('app.color.navBar_font_color'))
          .margin({ left: $r('app.float.w_16') })
      }
      .id(`${TAG}_Row_Row`)
      .layoutWeight(1)
      .height($r('app.float.w_50'))
      .onHover((isHover: boolean) => {
        this.isHover = isHover
      })
      .TimeoutPopup()
    }
    .id(`${TAG}_Row`)
    .height($r('app.float.w_50'))
    .width(StyleConstants.PERCENTAGE_100)
    .border({
      color: this.mediaItem.inPlaylist ? $r('app.color.fileItemBorderColor') : $r('app.color.fileItemBgColor'),
      width: 1
    })
    .borderRadius($r('app.float.w_8'))
    .backgroundColor(this.videoListVM.isSelect(this.mediaItem.uri) ? $r('app.color.selectedColor') :
      $r('app.color.fileItemBgColor'))
    .justifyContent(FlexAlign.SpaceBetween)
    .padding({ left: $r('app.float.w_8'), right: $r('app.float.w_18') })
    .margin({ bottom: $r('app.float.w_3') })
    .overlay(this.inPlaylistBadge(), { align: Alignment.BottomEnd })
    .gesture(TapGesture({ count: 1 }).onAction((event) => {
      if (this.tapLock) {
        return
      }
      this.tapLock = true
      if (this.videoListVM.isPlayList) {
        this.videoListVM.playMediaByUri(this.index, this.mediaItem)
      } else {
        this.checkItem();
      }
      // 300ms防呆 防双击
      setTimeout(() => {
        this.tapLock = false
      }, 300)
    }))
  }

  checkItem() {
    this.mediaItem.isSelected = !this.mediaItem.isSelected;
    this.videoListVM.checkFile(this.mediaItem);
  }
}