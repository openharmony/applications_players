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

export interface IPlaybackStatus {
  item_uri: string;
  play_position: number;
  last_play_time: number;
  play_state: number;
}

@Sendable
export class PlaybackStatus implements IPlaybackStatus {
  public item_uri: string;
  public play_position: number;
  public last_play_time: number;
  public play_state: number;

  constructor(value: IPlaybackStatus) {
    this.item_uri = value.item_uri;
    this.play_position = value.play_position;
    this.last_play_time = value.last_play_time;
    this.play_state = value.play_state;
  }
}