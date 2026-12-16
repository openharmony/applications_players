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

export const TAG_MEDIA_FILE_DAO = 'MediaFileDao';

export const TAG_PLAYBACK_STATUS_DAO = 'PlaybackStatusDao';

export const TAG_PLAY_LIST_FILE_DAO = 'PlayListFileDao';

export const TAG_USER_PREFERENCE_DAO = 'UserPreferenceDao';

interface DatabaseErrorMessage {
  DATABASE_NOT_INITIALIZED: string;
  OPERATION_FAILED: string;
  QUERY_FAILED: string;
  INSERT_FAILED: string;
  UPDATE_FAILED: string;
  DELETE_FAILED: string;
}

export const databaseErrorMessage: DatabaseErrorMessage = {
  DATABASE_NOT_INITIALIZED: 'Database not initialized',
  OPERATION_FAILED: 'Database operation failed',
  QUERY_FAILED: 'Query execution failed',
  INSERT_FAILED: 'Insert operation failed',
  UPDATE_FAILED: 'Update operation failed',
  DELETE_FAILED: 'Delete operation failed'
};
