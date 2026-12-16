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

import { Log } from '../utils/Log';
import * as UserPreferenceDao from '../dao/UserPreferenceDao';
import { USER_PREFERENCES_SETTING_KEY } from '../config/DatabaseConfig';
import { PreferenceUtils } from '../utils/PreferenceUtils';

const TAG = 'UserPreferenceService';

export class UserPreferenceService {
  private static instance: UserPreferenceService;

  private constructor() {
  }

  public static getInstance(): UserPreferenceService {
    if (!UserPreferenceService.instance) {
      UserPreferenceService.instance = new UserPreferenceService();
    }
    return UserPreferenceService.instance;
  }

  async insertRememberRecentMedia(enabled: boolean): Promise<boolean> {
    try {
      const value = PreferenceUtils.toString(enabled);
      const result =
        await UserPreferenceDao.insertUserPreference(USER_PREFERENCES_SETTING_KEY.REMEMBER_RECENT_MEDIA, value);
      return result > 0;
    } catch (error) {
      Log.showError(TAG, `Error inserting remember recent media: ${JSON.stringify(error)}`);
      return false;
    }
  }

  async setRememberRecentMedia(enabled: boolean): Promise<boolean> {
    try {
      const value = PreferenceUtils.toString(enabled);
      const result =
        await UserPreferenceDao.setUserPreference(USER_PREFERENCES_SETTING_KEY.REMEMBER_RECENT_MEDIA, value);
      return result > 0;
    } catch (error) {
      Log.showError(TAG, `Error setting remember recent media: ${JSON.stringify(error)}`);
      return false;
    }
  }

  async getRememberRecentMedia(): Promise<string | undefined> {
    try {
      const result =
        await UserPreferenceDao.getUserPreference(USER_PREFERENCES_SETTING_KEY.REMEMBER_RECENT_MEDIA);
      return result;
    } catch (error) {
      Log.showError(TAG, `Error getting remember recent media: ${JSON.stringify(error)}`);
      return;
    }
  }
}
