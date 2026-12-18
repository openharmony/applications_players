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

import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { DatabaseHelper, FileManager, Log, MediaPlayerController } from '@ohos/pc_common';
import { PlayerVM } from '../vm/PlayerVM';
import { IndexVM } from '../vm/IndexVM';

const TAG = 'EntryAbility'

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    Log.showInfo(TAG, `Ability onCreate, want = %{public}s`, JSON.stringify(want.parameters))
    try {
      // 启动来源独立保存，避免待播放 URI 被消费后误触发权限申请。
      IndexVM.getInstance().isExternalLaunch = !!want.uri
      if (want.uri) {
        Log.showInfo(TAG, 'want.parameters.path = %{public}s', want.uri);
        MediaPlayerController.getInstance().setExternalMediaUri(want.uri)
      }
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
      DatabaseHelper.getInstance().initialize(this.context);
      FileManager.getInstance().init(this.context)
    } catch (err) {
      Log.showInfo(TAG, 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
  }

  onNewWant(want: Want) {
    try {
      Log.showInfo(TAG, `Ability onNewWant,  onNewWant = %{public}s`, JSON.stringify(want));
    } catch (err) {
      Log.showInfo(TAG, 'Failed to stringify want. Cause: %{public}s', JSON.stringify(err));
    }
    if (want.uri) {
      Log.showInfo(TAG, 'want.parameters.path = %{public}s', want.uri);
      MediaPlayerController.getInstance().setExternalMediaUri(want.uri)
    }
  }

  onDestroy(): void {
    Log.showInfo(TAG, '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    PlayerVM.getInstance().setMainWindow(windowStage.getMainWindowSync())
    Log.showInfo(TAG, '%{public}s', 'Ability onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        Log.showInfo(TAG, 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      Log.showInfo(TAG, 'Succeeded in loading the content.');
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    const playerVM = PlayerVM.getInstance()
    // 窗口销毁后系统会释放亮屏设置，丢弃尚未执行的窗口调用。
    playerVM.setMainWindow(undefined)
    playerVM.setAppForeground(false)
    Log.showInfo(TAG, 'Ability onWindowStageDestroy');
    try {
      MediaPlayerController.getInstance().saveLastPlaybackInfo().then(() => {
        DatabaseHelper.getInstance().close();
      }).catch((err: Error) => {
        Log.showInfo(TAG, 'Failed to save playback info. Cause: %{public}s', JSON.stringify(err))
      })
    } catch (err) {
      Log.showInfo(TAG, 'Failed to close database. Cause: %{public}s', JSON.stringify(err))
    }
  }

  onForeground(): void {
    // Ability has brought to foreground
    PlayerVM.getInstance().setAppForeground(true)
    Log.showInfo(TAG, 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    PlayerVM.getInstance().setAppForeground(false)
    Log.showInfo(TAG, 'Ability onBackground');
  }
}