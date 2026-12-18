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
import { DatabaseHelper } from './DatabaseHelper';
import { databaseErrorMessage, TAG_USER_PREFERENCE_DAO as TAG } from '../constants/DatabaseConstans';
import { USER_PREFERENCES_COLUMNS, USER_PREFERENCES_TABLE } from '../config/DatabaseConfig';
import { relationalStore, ValuesBucket } from '@kit.ArkData';

@Concurrent
export async function insertUserPreference(key: string, value: string): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const valueBucket: ValuesBucket = {} as ValuesBucket;
  valueBucket[USER_PREFERENCES_COLUMNS.SETTING_KEY] = key;
  valueBucket[USER_PREFERENCES_COLUMNS.SETTING_VALUE] = value;
  valueBucket[USER_PREFERENCES_COLUMNS.UPDATE_TIME] = new Date().getTime();

  const count = await rdbStore.insert(USER_PREFERENCES_TABLE, valueBucket);

  return count;
}

@Concurrent
export async function setUserPreference(key: string, value: string): Promise<number> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(USER_PREFERENCES_TABLE);
  predicates.equalTo(USER_PREFERENCES_COLUMNS.SETTING_KEY, key);

  const valueBucket: ValuesBucket = {} as ValuesBucket;
  valueBucket[USER_PREFERENCES_COLUMNS.SETTING_KEY] = key;
  valueBucket[USER_PREFERENCES_COLUMNS.SETTING_VALUE] = value;
  valueBucket[USER_PREFERENCES_COLUMNS.UPDATE_TIME] = new Date().getTime();

  let count = await rdbStore.update(valueBucket, predicates);

  return count;
}

@Concurrent
export async function getUserPreference(key: string): Promise<string | undefined> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(USER_PREFERENCES_TABLE);
  predicates.equalTo(USER_PREFERENCES_COLUMNS.SETTING_KEY, key);

  const resultSet = await rdbStore.query(predicates);
  try {
    if (resultSet.rowCount > 0) {
      resultSet.goToFirstRow();
      return resultSet.getString(resultSet.getColumnIndex(USER_PREFERENCES_COLUMNS.SETTING_VALUE));
    }
    return;
  } finally {
    resultSet.close();
  }
}

@Concurrent
export async function getAllUserPreferences(): Promise<Map<string, string>> {
  const rdbStore = DatabaseHelper.getInstance().getRdbStore();
  if (!rdbStore) {
    throw new Error(databaseErrorMessage.DATABASE_NOT_INITIALIZED);
  }

  const predicates = new relationalStore.RdbPredicates(USER_PREFERENCES_TABLE);
  const resultSet = await rdbStore.query(predicates);
  const preferences = new Map<string, string>();

  try {
    for (let i = 0; i < resultSet.rowCount; i++) {
      resultSet.goToRow(i);
      const key = resultSet.getString(resultSet.getColumnIndex(USER_PREFERENCES_COLUMNS.SETTING_KEY));
      const value = resultSet.getString(resultSet.getColumnIndex(USER_PREFERENCES_COLUMNS.SETTING_VALUE));
      preferences.set(key, value);
    }
    return preferences;
  } finally {
    resultSet.close();
  }
}