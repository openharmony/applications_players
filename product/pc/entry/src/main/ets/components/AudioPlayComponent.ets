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

import { StyleConstants } from '@ohos/pc_common'
import { PlayerVM } from '../vm/PlayerVM'
const TAG = 'AudioPlayComponent'

@ComponentV2
export struct AudioPlayComponent {
  private playerVM: PlayerVM = PlayerVM.getInstance()

  aboutToAppear(): void {

  }

  build() {
    Stack() {
      Image($r('app.media.film'))
        .height($r('app.float.w_209'))
        .width($r('app.float.w_209'))
        .rotate({ angle: this.playerVM.audioFilmRotate })
      Image($r('app.media.stylus'))
        .height($r('app.float.w_160'))
        .width($r('app.float.w_100'))
        .offset({ x: $r('app.float.stylus_offset_x'), y: $r('app.float.stylus_offset_y') })
    }
    .width(StyleConstants.PERCENTAGE_100)
    .height(StyleConstants.PERCENTAGE_100)
    .padding({ bottom: $r('app.float.w_146') })
    .backgroundColor(Color.Black)
  }
}