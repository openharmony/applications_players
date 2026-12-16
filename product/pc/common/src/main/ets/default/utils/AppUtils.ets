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

import { bundleManager } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { Log } from './Log';

const TAG = 'AppUtils'

export class AppUtils {
  private static bundleInfo?: bundleManager.BundleInfo;

  static async getBundleInfo() {
    if (AppUtils.bundleInfo) {
      return AppUtils.bundleInfo;
    }
    try {
      const bundleInfo = await bundleManager.getBundleInfoForSelf(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT
      );
      AppUtils.bundleInfo = bundleInfo;
      return bundleInfo;
    } catch (err) {
      Log.showError(TAG, `getBundleInfo error: ${JSON.stringify(err)}`)
      return undefined;
    }
  }

  // 仅封装系统亮屏接口，不绑定任一端的播放状态或生命周期。
  static async setWindowKeepScreenOn(mainWindow: window.Window, keepScreenOn: boolean): Promise<void> {
    try {
      await mainWindow.setWindowKeepScreenOn(keepScreenOn);
    } catch (error) {
      Log.showError(TAG, `setWindowKeepScreenOn error: ${JSON.stringify(error)}`);
    }
  }
}