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

import { PlaybackStatus } from '../bean/PlaybackStatus';
import { PLAYBACK_STATUS_COLUMNS, PLAYBACK_STATUS_TABLE } from '../config/DatabaseConfig';
import { databaseErrorMessage } from '../constants/DatabaseConstans';
import { DatabaseHelper } from './DatabaseHelper';
import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { collections } from '@kit.ArkTS';


/**
 * 清空数据库记录
 *
 * @param mediaFileArray
 * @return
 */
@Concurrent
export async function clearPlaybackStatus(): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }
  const predicates = new relationalStore.RdbPredicates(PLAYBACK_STATUS_TABLE);
  return await rdbStore.delete(predicates)
}

/**
 * 将媒体文件插入数据库
 *
 * @param mediaFileArray
 * @return
 */
@Concurrent
export async function insertPlaybackStatus(playbackStatus: PlaybackStatus): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }
  const bucket: ValuesBucket = {} as ValuesBucket;
  bucket[PLAYBACK_STATUS_COLUMNS.ITEM_URI] = playbackStatus.itemUri;
  bucket[PLAYBACK_STATUS_COLUMNS.PLAY_POSITION] = playbackStatus.playPosition;
  bucket[PLAYBACK_STATUS_COLUMNS.LAST_PLAY_TIME] = playbackStatus.lastPlayTime;
  bucket[PLAYBACK_STATUS_COLUMNS.PLAY_STATE] = playbackStatus.playState;

  return await rdbStore.insert(PLAYBACK_STATUS_TABLE, bucket,
    relationalStore.ConflictResolution.ON_CONFLICT_REPLACE);
}

/**
 * 获取所有媒体文件
 *
 * @return
 */
@Concurrent
export async function getPlaybackStatus(): Promise<collections.Array<PlaybackStatus>> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }
  const predicates = new relationalStore.RdbPredicates(PLAYBACK_STATUS_TABLE);
  // 取最后一条记录依赖明确的顺序，按最后播放时间排序。
  predicates.orderByAsc(PLAYBACK_STATUS_COLUMNS.LAST_PLAY_TIME);
  const resultSet = await rdbStore.query(predicates);
  const result = new collections.Array<PlaybackStatus>();
  try {
    for (let i = 0; i < resultSet.rowCount; i++) {
      resultSet.goToRow(i);
      result.push(new PlaybackStatus({
        itemUri: resultSet.getString(resultSet.getColumnIndex(PLAYBACK_STATUS_COLUMNS.ITEM_URI)),
        playPosition: resultSet.getLong(resultSet.getColumnIndex(PLAYBACK_STATUS_COLUMNS.PLAY_POSITION)),
        lastPlayTime: resultSet.getLong(resultSet.getColumnIndex(PLAYBACK_STATUS_COLUMNS.LAST_PLAY_TIME)),
        playState: resultSet.getLong(resultSet.getColumnIndex(PLAYBACK_STATUS_COLUMNS.PLAY_STATE)),
      }));
    }
    return result;
  } finally {
    resultSet.close();
  }
}