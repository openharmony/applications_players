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

export interface IUserPreference {
  setting_key: string;
  setting_value: string;
  update_time: number;
}

@Sendable
export class UserPreference implements IUserPreference {
  public setting_key: string;
  public setting_value: string;
  public update_time: number;

  constructor(value: IUserPreference) {
    this.setting_key = value.setting_key;
    this.setting_value = value.setting_value;
    this.update_time = value.update_time;
  }
}