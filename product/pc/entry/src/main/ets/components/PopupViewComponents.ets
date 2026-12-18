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

@ComponentV2
export struct PopupViewComponents {
  @Param @Require showText: string | Resource = ''

  build() {
    Row() {
      Text(this.showText).fontSize($r('app.float.font_16')).fontColor($r('app.color.bg_ListColor'))
    }
    .constraintSize({ minHeight: $r('app.float.w_32'), maxWidth: '80%' })
    .padding({
      left: $r('app.float.w_6'),
      right: $r('app.float.w_6'),
      top: $r('app.float.w_6'),
      bottom: $r('app.float.w_6')
    })
  }
}