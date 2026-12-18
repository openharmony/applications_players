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

import relationalStore from '@ohos.data.relationalStore';
import { Log } from '../utils/Log';
import { DATABASE_NAME } from '../config/DatabaseConfig';
import { ALL_CREATE_TABLES_SQL } from '../config/CreateTableSql';
import { databaseErrorMessage } from '../constants/DatabaseConstans';

const TAG = 'DatabaseHelper';

export class DatabaseHelper {
  private static instance: DatabaseHelper;
  private storeConfig: relationalStore.StoreConfig;
  private rdbStore?: relationalStore.RdbStore;

  private constructor() {
    this.storeConfig = {
      name: DATABASE_NAME,
      securityLevel: relationalStore.SecurityLevel.S1
    };
  }

  public static getInstance(): DatabaseHelper {
    if (!DatabaseHelper.instance) {
      DatabaseHelper.instance = new DatabaseHelper();
    }
    return DatabaseHelper.instance;
  }

  public getRdbStore(): relationalStore.RdbStore | undefined {
    return this.rdbStore;
  }

  // 初始化数据库
  async initialize(context: Context): Promise<void> {
    try {
      this.rdbStore = await relationalStore.getRdbStore(context, this.storeConfig);
      await this.createTables();
      Log.showInfo(TAG, 'Database initialized successfully');
    } catch (error) {
      Log.showError(TAG, `Failed to initialize database: ${JSON.stringify(error)}`);
    }
  }

  // 创建所有表
  private async createTables(): Promise<void> {
    if (!this.rdbStore) {
      Log.showError(TAG, databaseErrorMessage.DATABASE_NOT_INITIALIZED);
      return;
    }

    for (const sql of ALL_CREATE_TABLES_SQL) {
      await this.rdbStore.executeSql(sql);
    }

    Log.showInfo(TAG, 'All tables created successfully');
  }

  // 关闭数据库连接
  async close(): Promise<void> {
    if (!this.rdbStore) {
      Log.showError(TAG, databaseErrorMessage.DATABASE_NOT_INITIALIZED);
      return;
    }

    try {
      await this.rdbStore.close();
    } catch (error) {
      Log.showError(TAG, `Failed to close database: ${JSON.stringify(error)}`);
    }

    this.rdbStore = undefined;
    Log.showInfo(TAG, 'Database closed');
  }
}
