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
import { UserPreferenceService } from '../services/UserPreferenceService';
import { PreferenceUtils } from '../utils/PreferenceUtils';

const TAG = 'UserPreferenceController';

export class UserPreferenceController {
  private static instance: UserPreferenceController;
  private userPreferenceService: UserPreferenceService;

  private constructor() {
    this.userPreferenceService = UserPreferenceService.getInstance();
  }

  public static getInstance(): UserPreferenceController {
    if (!UserPreferenceController.instance) {
      UserPreferenceController.instance = new UserPreferenceController();
    }
    return UserPreferenceController.instance;
  }

  async initRememberRecentMedia(): Promise<boolean> {
    try {
      const result = await this.userPreferenceService.getRememberRecentMedia();
      Log.showInfo(TAG, `Remember recent media enabled: ${result}`);
      if (result === undefined) {
        const enabled = await this.insertRememberRecentMedia(true);
        return enabled;
      }
      return PreferenceUtils.toBoolean(result);
    } catch (error) {
      Log.showError(TAG, `Error initializing remember recent media: ${JSON.stringify(error)}`);
      return false;
    }
  }

  async insertRememberRecentMedia(enabled: boolean): Promise<boolean> {
    try {
      Log.showInfo(TAG, `Inserting remember recent media: ${enabled}`);
      return await this.userPreferenceService.insertRememberRecentMedia(enabled);
    } catch (error) {
      Log.showError(TAG, `Error inserting remember recent media: ${JSON.stringify(error)}`);
      return false;
    }
  }

  async setRememberRecentMedia(enabled: boolean): Promise<boolean> {
    try {
      Log.showInfo(TAG, `Setting remember recent media to ${enabled}`);
      return await this.userPreferenceService.setRememberRecentMedia(enabled);
    } catch (error) {
      Log.showError(TAG, `Error setting remember recent media: ${JSON.stringify(error)}`);
      return false;
    }
  }

  async getRememberRecentMedia(): Promise<boolean> {
    try {
      Log.showInfo(TAG, 'Getting remember recent media');
      const enabled = await this.userPreferenceService.getRememberRecentMedia();
      return PreferenceUtils.toBoolean(enabled ?? '');
    } catch (error) {
      Log.showError(TAG, `Error getting remember recent media: ${JSON.stringify(error)}`);
      return false;
    }
  }
}
