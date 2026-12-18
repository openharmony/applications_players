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
import { MediaFile } from '../bean/MediaFile';
import { MEDIA_FILES_COLUMNS, MEDIA_FILES_TABLE } from '../config/DatabaseConfig';
import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseHelper } from './DatabaseHelper';
import { databaseErrorMessage } from '../constants/DatabaseConstans';

/**
 * 将媒体文件插入数据库
 *
 * @param mediaFileArray
 * @return
 */
@Concurrent
export async function insertMediaFile(mediaFileArray: collections.Array<MediaFile>): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const buckets: ValuesBucket[] = [];
  for (const mediaFile of mediaFileArray) {
    const bucket: ValuesBucket = {} as ValuesBucket;
    bucket[MEDIA_FILES_COLUMNS.FILE_PATH] = mediaFile.filePath;
    bucket[MEDIA_FILES_COLUMNS.FILE_NAME] = mediaFile.fileName;
    bucket[MEDIA_FILES_COLUMNS.FILE_SIZE] = mediaFile.fileSize;
    bucket[MEDIA_FILES_COLUMNS.FILE_TYPE] = mediaFile.fileType;
    bucket[MEDIA_FILES_COLUMNS.SOURCE_TYPE] = mediaFile.sourceType;
    buckets.push(bucket);
  }

  return await rdbStore.batchInsert(MEDIA_FILES_TABLE, buckets);
}

/**
 * 按ID获取媒体文件
 *
 * @param fileId
 * @return
 */
@Concurrent
export async function getMediaFileById(fileId: number): Promise<MediaFile | undefined> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(MEDIA_FILES_TABLE);
  predicates.equalTo(MEDIA_FILES_COLUMNS.FILE_ID, fileId);
  const resultSet = await rdbStore.query(predicates);
  try {
    if (resultSet.rowCount === 0) {
      return;
    }
    resultSet.goToFirstRow();
    const mediaFile: MediaFile = new MediaFile({
      filePath: resultSet.getString(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_PATH)),
      fileName: resultSet.getString(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_NAME)),
      fileSize: resultSet.getLong(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_SIZE)),
      fileType: resultSet.getLong(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_TYPE)),
      sourceType: resultSet.getLong(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.SOURCE_TYPE)),
    });
    return mediaFile;
  } finally {
    resultSet.close();
  }
}

/**
 * 按路径获取媒体文件
 *
 * @param filePath
 * @return
 */
@Concurrent
export async function getMediaFileByPath(filePath: string): Promise<MediaFile | undefined> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(MEDIA_FILES_TABLE);
  predicates.equalTo(MEDIA_FILES_COLUMNS.FILE_PATH, filePath);
  const resultSet = await rdbStore.query(predicates);
  try {
    if (resultSet.rowCount === 0) {
      return;
    }
    resultSet.goToFirstRow();
    const mediaFile: MediaFile = new MediaFile({
      filePath: resultSet.getString(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_PATH)),
      fileName: resultSet.getString(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_NAME)),
      fileSize: resultSet.getLong(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_SIZE)),
      fileType: resultSet.getLong(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_TYPE)),
      sourceType: resultSet.getLong(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.SOURCE_TYPE)),
    });
    return mediaFile;
  } finally {
    resultSet.close();
  }
}

/**
 * 获取所有媒体文件
 *
 * @return
 */
@Concurrent
export async function getAllMediaFiles(): Promise<collections.Array<MediaFile>> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(MEDIA_FILES_TABLE);
  const resultSet = await rdbStore.query(predicates);

  const result = new collections.Array<MediaFile>();

  try {
    for (let i = 0; i < resultSet.rowCount; i++) {
      resultSet.goToRow(i);
      result.push(new MediaFile({
        filePath: resultSet.getString(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_PATH)),
        fileName: resultSet.getString(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_NAME)),
        fileSize: resultSet.getLong(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_SIZE)),
        fileType: resultSet.getLong(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.FILE_TYPE)),
        sourceType: resultSet.getLong(resultSet.getColumnIndex(MEDIA_FILES_COLUMNS.SOURCE_TYPE)),
      }));
    }
    return result;
  } finally {
    resultSet.close();
  }
}

/**
 * 删除媒体文件
 *
 * @param filePath
 * @return
 */
@Concurrent
export async function deleteMediaFile(filePath: string): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(MEDIA_FILES_TABLE);
  predicates.equalTo(MEDIA_FILES_COLUMNS.FILE_PATH, filePath);
  return await rdbStore.delete(predicates);
}

/**
 * 清空媒体文件
 *
 * @return
 */
@Concurrent
export async function clearFiles(): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(MEDIA_FILES_TABLE);
  const count = await rdbStore.delete(predicates);
  return count;
}