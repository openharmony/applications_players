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

import { abilityAccessCtrl, bundleManager, common, Permissions } from '@kit.AbilityKit';
import { Log } from './Log';
import { PermissionsStat } from '../constants/Constans';

const TAG = 'PermissionUtils'

const videoPermissions: Permissions[] = [
  'ohos.permission.READ_IMAGEVIDEO',
  'ohos.permission.WRITE_IMAGEVIDEO'
];

const audioPermissions: Permissions[] = [
  'ohos.permission.READ_AUDIO',
  'ohos.permission.WRITE_AUDIO'
];

const permissions: Permissions[] = [
  ...videoPermissions, ...audioPermissions
];

export function reqPermissionsFromUser(context: common.UIAbilityContext,
  callback: (stat: PermissionsStat, dialogShown: boolean) => void): void {
  const atManager = abilityAccessCtrl.createAtManager();
  let finished = false
  try {
    atManager.requestPermissionsFromUser(context, permissions, (error, data) => {
      if (finished) {
        return
      }
      finished = true
      if (error) {
        callback(PermissionsStat.NONE_GRANTED, false)
        return
      }
      const grantStatus: number[] = data.authResults
      Log.showInfo(TAG, 'grantStatus: ' + JSON.stringify(grantStatus))
      const videoGranted = grantStatus[0] === 0 && grantStatus[1] === 0
      const audioGranted = grantStatus[2] === 0 && grantStatus[3] === 0
      let stat = PermissionsStat.NONE_GRANTED
      if (videoGranted && audioGranted) {
        stat = PermissionsStat.ALL_PERMISSIONS_GRANTED
      } else if (videoGranted) {
        stat = PermissionsStat.VIDEO_PERMISSIONS_GRANTED
      } else if (audioGranted) {
        stat = PermissionsStat.AUDIO_PERMISSIONS_GRANTED
      }
      // 透传本次系统弹窗结果，避免用户拒绝后连续弹出设置引导。
      const dialogShown = data.dialogShownResults?.some((shown: boolean): boolean => shown) ?? false
      callback(stat, dialogShown)
    })
  } catch (e) {
    callback(PermissionsStat.NONE_GRANTED, false)
  }
}

export function jumpSettingsPrivacy(context: common.UIAbilityContext) {
  try {
    let want: Want = {
      bundleName: 'com.ohos.settings',
      abilityName: 'com.ohos.settings.MainAbility',
      uri: 'settings://privacy_settings'
    }
    Log.showWarn(TAG, 'startAbility start: ')
    context?.startAbility(want)
  } catch (e) {
    // Default to APP Settings if the settings page fails to load or is unavailable on device
    Log.showWarn(TAG, 'startAbility error: ' + JSON.stringify(e))
  }
}

async function checkPermissionsGrant(permissions: Permissions[]): Promise<boolean> {
  let atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
  // 获取应用程序的accessTokenID
  let tokenId: number = 0;
  try {
    let bundleInfo: bundleManager.BundleInfo =
      await bundleManager.getBundleInfoForSelf(
        bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION
      );
    tokenId = bundleInfo.appInfo.accessTokenId;
  } catch (error) {
    const err: BusinessError = error as BusinessError;
    console.error(`Failed to get bundle info for self, code: ${err.code}, message: ${err.message}`);
    return false;
  }
  // 逐个校验权限
  for (const permission of permissions) {
    try {
      const grantStatus = await atManager.checkAccessToken(tokenId, permission);
      if (grantStatus !== abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED) {
        return false;
      }
    } catch (error) {
      const err: BusinessError = error as BusinessError;
      console.error(`Failed to check access token, code: ${err.code}, message: ${err.message}`);
      return false;
    }
  }
  return true;
}

export async function hasAudioPermission() {
  return await checkPermissionsGrant(audioPermissions)
}

export async function hasVideoPermission() {
  return await checkPermissionsGrant(videoPermissions)
}