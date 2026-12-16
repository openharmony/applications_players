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

import { Log, MediaItem, StyleConstants } from '@ohos/pc_common'
import { VideoListVM } from '../vm/VideoListVM'
import { FileItemComponent } from './FileItemComponent'
import { ToolBarList } from './ToolBarList'
import { uniformTypeDescriptor } from '@kit.ArkData'

const TAG = 'FileList'

@ComponentV2
export struct FileList {
  videoListVM: VideoListVM = VideoListVM.getInstance()

  build() {
    Column() {
      if (this.videoListVM.isShowTool()) {
        ToolBarList({
          videoListVM: this.videoListVM,
          selectState: this.videoListVM.getSelectAllState()
        })
        List() {
          Repeat<MediaItem>(this.videoListVM.playerResList)
            .onMove((from: number, to: number) => {
              this.videoListVM.onPlayerResListMove(from, to);
            })
            .each((obj) => {
              ListItem() {
                FileItemComponent({ index: obj.index, mediaItem: obj.item, videoListVM: this.videoListVM })
              }
            })
            .key((item: MediaItem, index: number) => {
              return item.uri;
            })
            .virtualScroll({ totalCount: this.videoListVM.playerResList.length })
        }
        .id(`${TAG}_Column_Player_List`)
        .width(StyleConstants.PERCENTAGE_100)
        .layoutWeight(1)
        .padding({ left: $r('app.float.w_16'), right: $r('app.float.w_15') })
        .enableScrollInteraction(true)
        .scrollBar(BarState.Auto)
        .scrollBarColor('#33ffffff')
        .scrollBarWidth('5vp')
        .visibility(this.videoListVM.isPlayList ? Visibility.Visible : Visibility.None)

        List() {
          Repeat<MediaItem>(this.videoListVM.mediaResList).each((obj) => {
            FileItemComponent({ index: obj.index, mediaItem: obj.item, videoListVM: this.videoListVM })
          })
            .virtualScroll()
        }
        .id(`${TAG}_Column_MediaRes_List`)
        .width(StyleConstants.PERCENTAGE_100)
        .layoutWeight(1)
        .padding({ left: $r('app.float.w_16'), right: $r('app.float.w_15') })
        .enableScrollInteraction(true)
        .scrollBar(BarState.Auto)
        .scrollBarColor('#33ffffff')
        .scrollBarWidth('5vp')
        .visibility(this.videoListVM.isPlayList ? Visibility.None : Visibility.Visible)
      } else {
        Column() {
          Image($r('app.media.empty'))
            .width($r('app.float.w_93'))
            .width($r('app.float.w_83'))
            .margin({ bottom: $r('app.float.w_8') })
          Text($r('app.string.no_files'))
            .fontSize($r('app.float.font_18'))
            .fontColor($r('app.color.empty_text_color'))
        }
        .width(StyleConstants.PERCENTAGE_100)
        .padding({ top: $r('app.float.w_115') })
        .justifyContent(FlexAlign.Center)
      }
    }
    .id(`${TAG}_Column`)
    .width(StyleConstants.PERCENTAGE_100)
    .layoutWeight(1)
    .allowDrop([uniformTypeDescriptor.UniformDataType.VIDEO, uniformTypeDescriptor.UniformDataType.AUDIO])
    .onDrop((dragEvent) => {
      Log.showInfo(TAG, 'onDrop')
      try {
        let data: UnifiedData = dragEvent.getData();
        if (!data) {
          return
        }
        this.videoListVM.handleMediaDropAndPlaylist(data.getRecords())
        dragEvent.setResult(DragResult.DRAG_SUCCESSFUL)
        dragEvent.dragBehavior = DragBehavior.COPY
      } catch (e) {
        Log.showError(TAG,
          `getData failed, code = ${(e as BusinessError).code}, message = ${(e as BusinessError).message}`);
      }
    })
  }
}