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

import { collections } from '@kit.ArkTS';
import { PLAY_LIST_FILES_COLUMNS, PLAY_LIST_FILES_TABLE } from '../config/DatabaseConfig';
import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseHelper } from './DatabaseHelper';
import { databaseErrorMessage } from '../constants/DatabaseConstans';
import { PlayListFile } from '../bean/PlayListFile';

/**
 * 插入播放列表文件
 * @param files - 播放列表文件数组
 * @returns 插入的记录数
 */
@Concurrent
export async function insertPlayListFiles(files: collections.Array<PlayListFile>): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const buckets: ValuesBucket[] = [];
  for (const file of files) {
    const bucket: ValuesBucket = {} as ValuesBucket;
    bucket[PLAY_LIST_FILES_COLUMNS.FILE_PATH] = file.filePath;
    bucket[PLAY_LIST_FILES_COLUMNS.FILE_NAME] = file.fileName;
    bucket[PLAY_LIST_FILES_COLUMNS.FILE_SIZE] = file.fileSize;
    bucket[PLAY_LIST_FILES_COLUMNS.FILE_TYPE] = file.fileType;
    bucket[PLAY_LIST_FILES_COLUMNS.SOURCE_TYPE] = file.sourceType;
    bucket[PLAY_LIST_FILES_COLUMNS.SORT_ORDER] = file.sortOrder;
    buckets.push(bucket);
  }

  return await rdbStore.batchInsert(PLAY_LIST_FILES_TABLE, buckets);
}

/**
 * 更新播放列表文件
 * @param files - 播放列表文件数组
 * @returns 更新的记录数
 */
@Concurrent
export async function updatePlayListFiles(files: collections.Array<PlayListFile>): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }
  let updateCount = 0;
  for (const file of files) {
    const updatePredicates = new relationalStore.RdbPredicates(PLAY_LIST_FILES_TABLE);
    updatePredicates.equalTo(PLAY_LIST_FILES_COLUMNS.FILE_PATH, file.filePath);

    const bucket: ValuesBucket = {} as ValuesBucket;
    bucket[PLAY_LIST_FILES_COLUMNS.FILE_PATH] = file.filePath;
    bucket[PLAY_LIST_FILES_COLUMNS.FILE_NAME] = file.fileName;
    bucket[PLAY_LIST_FILES_COLUMNS.FILE_SIZE] = file.fileSize;
    bucket[PLAY_LIST_FILES_COLUMNS.FILE_TYPE] = file.fileType;
    bucket[PLAY_LIST_FILES_COLUMNS.SOURCE_TYPE] = file.sourceType;
    bucket[PLAY_LIST_FILES_COLUMNS.SORT_ORDER] = file.sortOrder;

    await rdbStore.update(bucket, updatePredicates);
    updateCount++;
  }
  return updateCount;
}

/**
 * 删除播放列表文件
 * @param filePath - 要删除的文件路径
 * @returns 删除的记录数
 */
@Concurrent
export async function deleteFile(filePath: string): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(PLAY_LIST_FILES_TABLE);
  predicates.equalTo(PLAY_LIST_FILES_COLUMNS.FILE_PATH, filePath);

  const count = await rdbStore.delete(predicates);
  return count;
}

/**
 * 获取播放列表所有文件（按排序值排序）
 * @returns 播放列表文件数组
 */
@Concurrent
export async function getAllPlayListFiles(): Promise<collections.Array<PlayListFile>> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(PLAY_LIST_FILES_TABLE);
  predicates.orderByAsc(PLAY_LIST_FILES_COLUMNS.SORT_ORDER);
  const resultSet = await rdbStore.query(predicates);

  const result = new collections.Array<PlayListFile>();

  try {
    for (let i = 0; i < resultSet.rowCount; i++) {
      resultSet.goToRow(i);
      result.push(new PlayListFile({
        filePath: resultSet.getString(resultSet.getColumnIndex(PLAY_LIST_FILES_COLUMNS.FILE_PATH)),
        fileName: resultSet.getString(resultSet.getColumnIndex(PLAY_LIST_FILES_COLUMNS.FILE_NAME)),
        fileSize: resultSet.getLong(resultSet.getColumnIndex(PLAY_LIST_FILES_COLUMNS.FILE_SIZE)),
        fileType: resultSet.getLong(resultSet.getColumnIndex(PLAY_LIST_FILES_COLUMNS.FILE_TYPE)),
        sourceType: resultSet.getLong(resultSet.getColumnIndex(PLAY_LIST_FILES_COLUMNS.SOURCE_TYPE)),
        sortOrder: resultSet.getDouble(resultSet.getColumnIndex(PLAY_LIST_FILES_COLUMNS.SORT_ORDER)),
      }))
    }
    return result;
  } finally {
    resultSet.close();
  }
}

/**
 * 获取播放列表项数量
 * @returns 项数量
 */
@Concurrent
export async function getPlaylistCount(): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(PLAY_LIST_FILES_TABLE);
  const resultSet = await rdbStore.query(predicates);
  try {
    return resultSet.rowCount;
  } finally {
    resultSet.close();
  }
}

/**
 * 清空播放列表
 * @returns 删除的记录数
 */
@Concurrent
export async function clearPlaylist(): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(PLAY_LIST_FILES_TABLE);
  const count = await rdbStore.delete(predicates);
  return count;
}
