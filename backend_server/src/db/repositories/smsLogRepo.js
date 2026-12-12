/**
 * SMS Log Repository - Barati Swimming Academy
 * Stores and retrieves web & mobile SMS dispatch logs (AES-256-GCM encrypted).
 */

import { getDatabase } from '../database.js';
import { encryptField, decryptField } from '../../security/crypto.js';

export class SmsLogRepository {
  constructor(db, cryptoEngine) {
    this._db = db || null;
    this.crypto = cryptoEngine || { encryptField, decryptField };
    this._initialized = false;
  }

  get db() {
    const conn = this._db || getDatabase();
    if (!this._initialized) {
      conn.exec(`
        CREATE TABLE IF NOT EXISTS sms_logs (
          id TEXT PRIMARY KEY,
          school_id TEXT NOT NULL,
          phone_encrypted TEXT NOT NULL,
          recipient_name_encrypted TEXT NOT NULL,
          event_type TEXT NOT NULL,
          message_encrypted TEXT NOT NULL,
          provider TEXT NOT NULL DEFAULT 'web_panel',
          status TEXT NOT NULL DEFAULT 'sent',
          created_at TEXT NOT NULL DEFAULT (CURRENT_TIMESTAMP)
        );
        CREATE INDEX IF NOT EXISTS idx_sms_logs_created ON sms_logs(created_at DESC);
      `);
      this._initialized = true;
    }
    return conn;
  }

  _mapRow(row) {
    if (!row) return null;
    return {
      id: row.id,
      schoolId: row.school_id,
      phone: this.crypto.decryptField(row.phone_encrypted),
      recipientName: this.crypto.decryptField(row.recipient_name_encrypted),
      eventType: row.event_type,
      message: this.crypto.decryptField(row.message_encrypted),
      provider: row.provider,
      status: row.status,
      createdAt: row.created_at,
    };
  }

  create({ id, schoolId = 'barati-pool', phone, recipientName = '', eventType = 'manual', message, provider = 'web_panel', status = 'sent' }) {
    const recordId = id || `sms-${Date.now()}-${Math.floor(Math.random() * 10000)}`;
    this.db.prepare(`
      INSERT INTO sms_logs (
        id, school_id, phone_encrypted, recipient_name_encrypted, event_type, message_encrypted, provider, status
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    `).run(
      recordId,
      String(schoolId),
      this.crypto.encryptField(String(phone || '')),
      this.crypto.encryptField(String(recipientName || '')),
      String(eventType || 'manual'),
      this.crypto.encryptField(String(message || '')),
      String(provider || 'web_panel'),
      String(status || 'sent')
    );
    return this.findById(recordId);
  }

  findById(id) {
    const row = this.db.prepare('SELECT * FROM sms_logs WHERE id = ?').get(id);
    return this._mapRow(row);
  }

  findAll({ limit = 200, offset = 0 } = {}) {
    const safeLimit = Math.min(Math.max(Number(limit) || 200, 1), 1000);
    const safeOffset = Math.max(Number(offset) || 0, 0);
    const rows = this.db.prepare(`
      SELECT * FROM sms_logs
      ORDER BY created_at DESC
      LIMIT ? OFFSET ?
    `).all(safeLimit, safeOffset);
    return rows.map((r) => this._mapRow(r));
  }
}

export const smsLogRepo = new SmsLogRepository();
