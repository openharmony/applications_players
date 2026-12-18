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

// 数据库版本
export const DATABASE_VERSION = 1;

// 数据库名称
export const DATABASE_NAME = 'MediaPlayer.db';

// 媒体文件表
export const MEDIA_FILES_TABLE = 'media_files';

interface MediaFilesColumns {
  FILE_ID: string;
  FILE_PATH: string;
  FILE_NAME: string;
  FILE_SIZE: string;
  FILE_TYPE: string;
  SOURCE_TYPE: string;
}

// 媒体文件表列
export const MEDIA_FILES_COLUMNS: MediaFilesColumns = {
  FILE_ID: 'file_id',
  FILE_PATH: 'file_path',
  FILE_NAME: 'file_name',
  FILE_SIZE: 'file_size',
  FILE_TYPE: 'file_type',
  SOURCE_TYPE: 'source_type'
};

// 播放列表项表
export const PLAY_LIST_FILES_TABLE = 'play_list_files';

interface PlayListFilesColumns {
  ITEM_ID: string;
  FILE_PATH: string;
  SORT_ORDER: string;
  FILE_NAME: string;
  FILE_SIZE: string;
  FILE_TYPE: string;
  SOURCE_TYPE: string;
}

// 播放列表项表列
export const PLAY_LIST_FILES_COLUMNS: PlayListFilesColumns = {
  ITEM_ID: 'item_id',
  FILE_PATH: 'file_path',
  SORT_ORDER: 'sort_order',
  FILE_NAME: 'file_name',
  FILE_SIZE: 'file_size',
  FILE_TYPE: 'file_type',
  SOURCE_TYPE: 'source_type'
};

// 播放状态表
export const PLAYBACK_STATUS_TABLE = 'playback_status';

interface PlaybackStatusColumns {
  ITEM_URI: string;
  PLAY_POSITION: string;
  LAST_PLAY_TIME: string;
  PLAY_STATE: string;
}

// 播放状态表列
export const PLAYBACK_STATUS_COLUMNS: PlaybackStatusColumns = {
  ITEM_URI: 'item_uri',
  PLAY_POSITION: 'play_position',
  LAST_PLAY_TIME: 'last_play_time',
  PLAY_STATE: 'play_state'
};

// 用户设置表
export const USER_PREFERENCES_TABLE = 'user_preferences';

interface UserPreferencesColumns {
  SETTING_KEY: string;
  SETTING_VALUE: string;
  UPDATE_TIME: string;
}

// 用户设置表列
export const USER_PREFERENCES_COLUMNS: UserPreferencesColumns = {
  SETTING_KEY: 'setting_key',
  SETTING_VALUE: 'setting_value',
  UPDATE_TIME: 'update_time'
};

interface UserPreferencesSettingKey {
  REMEMBER_RECENT_MEDIA: string;
}

// 用户设置项
export const USER_PREFERENCES_SETTING_KEY: UserPreferencesSettingKey = {
  REMEMBER_RECENT_MEDIA: 'remember_recent_media',
};
