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

const VOLUME_DIALOG_HEIGHT = 240
const VOLUME_DIALOG_WIDTH = 48
const VOLUME_COMPONENT_HEIGHT = 40
const VOLUME_COMPONENT_WIDTH = 40


const SPEED_DIALOG_HEIGHT = 216
const SPEED_DIALOG_WIDTH = 96
const SPEED_COMPONENT_HEIGHT = 40
const SPEED_COMPONENT_WIDTH = 58


export function volumeDialogOffsetCalc(dx: number, dy: number): Offset {
  return {
    dx: dx - (VOLUME_DIALOG_WIDTH - VOLUME_COMPONENT_WIDTH) / 2,
    dy: dy - VOLUME_DIALOG_HEIGHT - VOLUME_COMPONENT_HEIGHT
  }
}

export function speedDialogOffsetCalc(dx: number, dy: number): Offset {
  return {
    dx: dx - (SPEED_DIALOG_WIDTH - SPEED_COMPONENT_WIDTH) / 2,
    dy: dy - SPEED_DIALOG_HEIGHT - SPEED_COMPONENT_HEIGHT
  }
}

