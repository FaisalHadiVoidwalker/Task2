const path = require('path');
const crypto = require('crypto');
const express = require('express');
const sqlite3 = require('sqlite3').verbose();

const app = express();
const PORT = process.env.PORT || 3000;
const DB_PATH = process.env.DB_PATH || path.join(__dirname, 'database.db');
const VALID_STATUS = ['normal', 'warning', 'compromised', 'offline'];
const APP_TIME_ZONE = 'Asia/Jakarta';
const JWT_SECRET = process.env.JWT_SECRET || 'task2-development-secret';
const JWT_TTL_SECONDS = Number(process.env.JWT_TTL_SECONDS || 60 * 60 * 24);
const PASSWORD_MIN_LENGTH = 6;
const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const db = new sqlite3.Database(DB_PATH, (error) => {
  if (error) {
    console.error('Gagal membuka database:', error.message);
    process.exit(1);
  }

  console.log(`SQLite terhubung: ${DB_PATH}`);
});

app.use(express.json());

function runAsync(sql, params = []) {
  return new Promise((resolve, reject) => {
    db.run(sql, params, function onRun(error) {
      if (error) {
        reject(error);
        return;
      }

      resolve({
        lastID: this.lastID,
        changes: this.changes,
      });
    });
  });
}

function allAsync(sql, params = []) {
  return new Promise((resolve, reject) => {
    db.all(sql, params, (error, rows) => {
      if (error) {
        reject(error);
        return;
      }

      resolve(rows);
    });
  });
}

function execAsync(sql) {
  return new Promise((resolve, reject) => {
    db.exec(sql, (error) => {
      if (error) {
        reject(error);
        return;
      }

      resolve();
    });
  });
}

async function withTransaction(work) {
  await execAsync('BEGIN TRANSACTION');

  try {
    const result = await work();
    await execAsync('COMMIT');
    return result;
  } catch (error) {
    try {
      await execAsync('ROLLBACK');
    } catch (rollbackError) {
      console.error('Rollback gagal:', rollbackError.message);
    }

    throw error;
  }
}

function createHttpError(statusCode, message) {
  const error = new Error(message);
  error.statusCode = statusCode;
  return error;
}

function isValidStatus(status) {
  return VALID_STATUS.includes(status);
}

function isValidIpAddress(value) {
  const parts = value.toString().trim().split('.');

  return (
    parts.length === 4 &&
    parts.every((part) => {
      if (!/^\d{1,3}$/.test(part)) {
        return false;
      }

      const number = Number(part);
      return Number.isInteger(number) && number >= 0 && number <= 255;
    })
  );
}

function nowLocalSql() {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: APP_TIME_ZONE,
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
    second: '2-digit',
    hourCycle: 'h23',
  })
    .formatToParts(new Date())
    .reduce((result, part) => {
      if (part.type !== 'literal') {
        result[part.type] = part.value;
      }

      return result;
    }, {});

  return `${parts.year}-${parts.month}-${parts.day} ${parts.hour}:${parts.minute}:${parts.second}`;
}

function normalizeNode(row) {
  return {
    id: row.id,
    name: row.name,
    ipAddress: row.ip_address,
    status: row.status,
    createdAt: row.created_at,
  };
}

function normalizeUser(row) {
  return {
    id: row.id.toString(),
    name: row.name,
    email: row.email,
    createdAt: row.created_at,
  };
}

function hashPassword(password, salt = crypto.randomBytes(16).toString('hex')) {
  const hash = crypto
    .pbkdf2Sync(password, salt, 100000, 64, 'sha512')
    .toString('hex');

  return `${salt}:${hash}`;
}

function verifyPassword(password, storedPassword) {
  const [salt, storedHash] = storedPassword.split(':');

  if (!salt || !storedHash) {
    return false;
  }

  const candidateHash = hashPassword(password, salt).split(':')[1];
  const storedBuffer = Buffer.from(storedHash, 'hex');
  const candidateBuffer = Buffer.from(candidateHash, 'hex');

  return (
    storedBuffer.length === candidateBuffer.length &&
    crypto.timingSafeEqual(storedBuffer, candidateBuffer)
  );
}

function encodeJwtPart(value) {
  return Buffer.from(JSON.stringify(value)).toString('base64url');
}

function signJwt(payload) {
  const issuedAt = Math.floor(Date.now() / 1000);
  const header = { alg: 'HS256', typ: 'JWT' };
  const body = {
    ...payload,
    iat: issuedAt,
    exp: issuedAt + JWT_TTL_SECONDS,
  };
  const unsignedToken = `${encodeJwtPart(header)}.${encodeJwtPart(body)}`;
  const signature = crypto
    .createHmac('sha256', JWT_SECRET)
    .update(unsignedToken)
    .digest('base64url');

  return `${unsignedToken}.${signature}`;
}

function verifyJwt(token) {
  const [header, payload, signature] = token.split('.');

  if (!header || !payload || !signature) {
    throw createHttpError(401, 'Token tidak valid');
  }

  const unsignedToken = `${header}.${payload}`;
  const expectedSignature = crypto
    .createHmac('sha256', JWT_SECRET)
    .update(unsignedToken)
    .digest('base64url');
  const expectedBuffer = Buffer.from(expectedSignature);
  const signatureBuffer = Buffer.from(signature);

  if (
    expectedBuffer.length !== signatureBuffer.length ||
    !crypto.timingSafeEqual(expectedBuffer, signatureBuffer)
  ) {
    throw createHttpError(401, 'Token tidak valid');
  }

  let decodedPayload;

  try {
    decodedPayload = JSON.parse(
      Buffer.from(payload, 'base64url').toString('utf8'),
    );
  } catch (error) {
    throw createHttpError(401, 'Token tidak valid');
  }

  if (decodedPayload.exp && decodedPayload.exp < Math.floor(Date.now() / 1000)) {
    throw createHttpError(401, 'Token kedaluwarsa');
  }

  return decodedPayload;
}

async function authenticate(req, res, next) {
  const authHeader = req.get('Authorization') || '';
  const match = authHeader.match(/^Bearer\s+(.+)$/i);

  if (!match) {
    return res.status(401).json({ message: 'Token tidak ditemukan' });
  }

  try {
    const payload = verifyJwt(match[1]);
    const rows = await allAsync(
      `
        SELECT id, name, email, created_at
        FROM users
        WHERE id = ?
      `,
      [payload.sub],
    );

    if (rows.length === 0) {
      return res.status(401).json({ message: 'User tidak ditemukan' });
    }

    req.user = normalizeUser(rows[0]);
    return next();
  } catch (error) {
    return res.status(error.statusCode || 401).json({
      message: error.message || 'Token tidak valid',
    });
  }
}

async function getNodeHistory(req, res) {
  const nodeId = Number(req.params.id);

  if (!Number.isInteger(nodeId) || nodeId <= 0) {
    return res.status(400).json({ message: 'ID node tidak valid' });
  }

  try {
    const rows = await allAsync(
      `
        SELECT status, timestamp
        FROM node_history
        WHERE node_id = ?
        ORDER BY timestamp DESC, id DESC
      `,
      [nodeId],
    );

    res.json(rows);
  } catch (error) {
    res.status(500).json({ message: 'Gagal mengambil riwayat' });
  }
}

async function initializeDatabase() {
  await execAsync('PRAGMA foreign_keys = ON');

  await execAsync(`
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    );
  `);

  await execAsync(`
    CREATE TABLE IF NOT EXISTS nodes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      ip_address TEXT NOT NULL,
      status TEXT NOT NULL DEFAULT 'offline',
      created_at DATETIME DEFAULT CURRENT_TIMESTAMP
    );
  `);

  await execAsync(`
    CREATE TABLE IF NOT EXISTS node_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      node_id INTEGER NOT NULL,
      status TEXT NOT NULL,
      timestamp DATETIME DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (node_id) REFERENCES nodes(id)
    );
  `);
}

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok' });
});

app.post('/api/auth/register', async (req, res) => {
  const email = req.body.email?.toString().trim().toLowerCase() ?? '';
  const password = req.body.password?.toString() ?? '';
  const name = req.body.name?.toString().trim() || email.split('@')[0];

  if (!EMAIL_PATTERN.test(email)) {
    return res.status(400).json({ message: 'Format email tidak valid' });
  }

  if (password.length < PASSWORD_MIN_LENGTH) {
    return res.status(400).json({
      message: `Password minimal ${PASSWORD_MIN_LENGTH} karakter`,
    });
  }

  try {
    const user = await withTransaction(async () => {
      const createdAt = nowLocalSql();
      const result = await runAsync(
        `
          INSERT INTO users (name, email, password_hash, created_at)
          VALUES (?, ?, ?, ?)
        `,
        [name, email, hashPassword(password), createdAt],
      );

      return {
        id: result.lastID.toString(),
        name,
        email,
        createdAt,
      };
    });
    const token = signJwt({ sub: user.id, email: user.email });

    res.status(201).json({
      message: 'Registrasi berhasil',
      token,
      user,
    });
  } catch (error) {
    if (error.code === 'SQLITE_CONSTRAINT') {
      return res.status(409).json({ message: 'Email sudah terdaftar' });
    }

    res.status(500).json({ message: 'Registrasi gagal' });
  }
});

app.post('/api/auth/login', async (req, res) => {
  const email = req.body.email?.toString().trim().toLowerCase() ?? '';
  const password = req.body.password?.toString() ?? '';

  if (!EMAIL_PATTERN.test(email) || password.length === 0) {
    return res.status(400).json({ message: 'Email atau password tidak valid' });
  }

  try {
    const rows = await allAsync(
      `
        SELECT id, name, email, password_hash, created_at
        FROM users
        WHERE email = ?
      `,
      [email],
    );
    const userRow = rows[0];

    if (!userRow || !verifyPassword(password, userRow.password_hash)) {
      return res.status(401).json({ message: 'Email atau password salah' });
    }

    const user = normalizeUser(userRow);
    const token = signJwt({ sub: user.id, email: user.email });

    res.json({
      message: 'Login berhasil',
      token,
      user,
    });
  } catch (error) {
    res.status(500).json({ message: 'Login gagal' });
  }
});

app.get('/api/auth/me', authenticate, (req, res) => {
  res.json({ user: req.user });
});

app.get('/api/nodes', authenticate, async (req, res) => {
  try {
    const rows = await allAsync(
      `
        SELECT id, name, ip_address, status, created_at
        FROM nodes
        ORDER BY id DESC
      `,
    );

    res.json(rows.map(normalizeNode));
  } catch (error) {
    res.status(500).json({ message: 'Gagal mengambil data node' });
  }
});

app.post('/api/nodes', authenticate, async (req, res) => {
  const { name, ipAddress, status } = req.body;

  if (!name || !name.toString().trim()) {
    return res.status(400).json({ message: 'Nama node wajib diisi' });
  }

  if (!ipAddress || !ipAddress.toString().trim()) {
    return res.status(400).json({ message: 'IP address wajib diisi' });
  }

  if (!isValidIpAddress(ipAddress)) {
    return res.status(400).json({ message: 'Format IP address tidak valid' });
  }

  if (!status || !isValidStatus(status)) {
    return res.status(400).json({ message: 'Status tidak valid' });
  }

  try {
    const result = await withTransaction(async () => {
      const insertNode = await runAsync(
        `
          INSERT INTO nodes (name, ip_address, status, created_at)
          VALUES (?, ?, ?, ?)
        `,
        [name.toString().trim(), ipAddress.toString().trim(), status, nowLocalSql()],
      );

      await runAsync(
        `
          INSERT INTO node_history (node_id, status, timestamp)
          VALUES (?, ?, ?)
        `,
        [insertNode.lastID, status, nowLocalSql()],
      );

      return insertNode.lastID;
    });

    res.status(201).json({
      message: 'Node berhasil ditambahkan',
      id: result,
      name: name.toString().trim(),
      ipAddress: ipAddress.toString().trim(),
      status,
    });
  } catch (error) {
    res.status(500).json({ message: 'Gagal menambahkan node' });
  }
});

app.put('/api/nodes/:id', authenticate, async (req, res) => {
  const nodeId = Number(req.params.id);
  const { status } = req.body;

  if (!Number.isInteger(nodeId) || nodeId <= 0) {
    return res.status(400).json({ message: 'ID node tidak valid' });
  }

  if (!status || !isValidStatus(status)) {
    return res.status(400).json({ message: 'Status tidak valid' });
  }

  try {
    await withTransaction(async () => {
      const updateResult = await runAsync(
        `
          UPDATE nodes
          SET status = ?
          WHERE id = ?
        `,
        [status, nodeId],
      );

      if (updateResult.changes === 0) {
        throw createHttpError(404, 'Node tidak ditemukan');
      }

      await runAsync(
        `
          INSERT INTO node_history (node_id, status, timestamp)
          VALUES (?, ?, ?)
        `,
        [nodeId, status, nowLocalSql()],
      );
    });

    res.json({
      message: 'Node berhasil diperbarui',
      nodeId,
      status,
    });
  } catch (error) {
    if (error.statusCode) {
      return res.status(error.statusCode).json({ message: error.message });
    }

    res.status(500).json({ message: 'Gagal update node' });
  }
});

app.get('/api/nodes/:id/history', authenticate, getNodeHistory);

app.use((req, res) => {
  res.status(404).json({ message: 'Route tidak ditemukan' });
});

initializeDatabase()
  .then(() => {
    app.listen(PORT, () => {
      console.log(`Server berjalan di http://localhost:${PORT}`);
    });
  })
  .catch((error) => {
    console.error('Gagal inisialisasi database:', error.message);
    process.exit(1);
  });
