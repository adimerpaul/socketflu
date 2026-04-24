const path = require("path");
const express = require("express");
const http = require("http");
const { Server } = require("socket.io");
const sqlite3 = require("sqlite3");
const { open } = require("sqlite");
const bcrypt = require("bcrypt");
const admin = require("firebase-admin");

require("dotenv").config();

const requiredEnv = ["SQLITE_PATH"];
const missing = requiredEnv.filter((key) => !process.env[key]);
if (missing.length > 0) {
  console.error(
    `Faltan variables de entorno: ${missing.join(
      ", "
    )}. Copia .env.example a .env y completa los valores.`
  );
  process.exit(1);
}

const app = express();
const server = http.createServer(app);
const io = new Server(server);

const PORT = Number(process.env.PORT || 3000);
const dbPath = path.resolve(process.env.SQLITE_PATH);
const firebaseServiceAccountPath = process.env.FIREBASE_SERVICE_ACCOUNT_PATH;
let db;
let firebaseMessaging = null;

if (firebaseServiceAccountPath) {
  try {
    const resolvedPath = path.resolve(firebaseServiceAccountPath);
    const serviceAccount = require(resolvedPath);
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount),
    });
    firebaseMessaging = admin.messaging();
    console.log(`[FCM] habilitado con credenciales en ${resolvedPath}`);
  } catch (err) {
    console.error("[FCM] error cargando credenciales, push deshabilitado:", err);
  }
} else {
  console.log("[FCM] deshabilitado: falta FIREBASE_SERVICE_ACCOUNT_PATH");
}

const userToSocket = new Map();
const socketToUser = new Map();

app.use(express.json());
app.use(express.urlencoded({ extended: false }));
app.use(express.static(path.join(__dirname, "public")));

const asyncHandler = (fn) => (req, res, next) =>
  Promise.resolve(fn(req, res, next)).catch(next);

async function sendPushToUser({ targetUserId, message, at }) {
  if (!firebaseMessaging) {
    return { sentCount: 0, reason: "fcm-disabled" };
  }

  const rows = await db.all(
    "SELECT token FROM device_tokens WHERE user_id = ?",
    targetUserId
  );
  if (!rows.length) {
    return { sentCount: 0, reason: "no-device-token" };
  }

  const sends = rows.map(({ token }) =>
    firebaseMessaging
      .send({
        token,
        notification: {
          title: "Nuevo mensaje",
          body: message,
        },
        data: {
          type: "private-message",
          toUserId: String(targetUserId),
          message,
          at,
        },
        android: { priority: "high" },
      })
      .then(() => ({ ok: true, token }))
      .catch((error) => ({ ok: false, token, error }))
  );

  const results = await Promise.all(sends);
  const invalidTokenRows = results.filter(
    (item) =>
      !item.ok &&
      item.error &&
      item.error.code === "messaging/registration-token-not-registered"
  );
  for (const row of invalidTokenRows) {
    await db.run("DELETE FROM device_tokens WHERE token = ?", row.token);
  }

  const sentCount = results.filter((item) => item.ok).length;
  return { sentCount, reason: sentCount > 0 ? "ok" : "push-failed" };
}

app.post(
  "/api/register",
  asyncHandler(async (req, res) => {
    const username = String(req.body.username || "").trim();
    const password = String(req.body.password || "");

    if (!username || !password) {
      console.log("[REGISTER] faltan datos");
      return res.status(400).json({ error: "Usuario y contraseña requeridos." });
    }

    const existing = await db.get(
      "SELECT id FROM users WHERE username = ?",
      username
    );
    if (existing) {
      console.log(`[REGISTER] usuario ya existe: ${username}`);
      return res.status(409).json({ error: "El usuario ya existe." });
    }

    const passwordHash = await bcrypt.hash(password, 10);
    const result = await db.run(
      "INSERT INTO users (username, password_hash) VALUES (?, ?)",
      username,
      passwordHash
    );

    console.log(`[REGISTER] ok userId=${result.lastID} username=${username}`);
    return res.json({ userId: result.lastID, username });
  })
);

app.post(
  "/api/login",
  asyncHandler(async (req, res) => {
    const username = String(req.body.username || "").trim();
    const password = String(req.body.password || "");

    if (!username || !password) {
      console.log("[LOGIN] faltan datos");
      return res.status(400).json({ error: "Usuario y contraseña requeridos." });
    }

    const user = await db.get(
      "SELECT id, password_hash FROM users WHERE username = ?",
      username
    );
    if (!user) {
      console.log(`[LOGIN] usuario no encontrado: ${username}`);
      return res.status(401).json({ error: "Credenciales inválidas." });
    }

    const ok = await bcrypt.compare(password, user.password_hash);
    if (!ok) {
      console.log(`[LOGIN] password incorrecto: ${username}`);
      return res.status(401).json({ error: "Credenciales inválidas." });
    }

    console.log(`[LOGIN] ok userId=${user.id} username=${username}`);
    return res.json({ userId: user.id, username });
  })
);

app.post(
  "/api/device-token",
  asyncHandler(async (req, res) => {
    const userId = Number(req.body.userId);
    const token = String(req.body.token || "").trim();

    if (!Number.isInteger(userId) || userId <= 0) {
      return res.status(400).json({ error: "userId inválido." });
    }
    if (!token) {
      return res.status(400).json({ error: "token requerido." });
    }

    await db.run(
      `
      INSERT INTO device_tokens (user_id, token, updated_at)
      VALUES (?, ?, datetime('now'))
      ON CONFLICT(token) DO UPDATE SET
        user_id = excluded.user_id,
        updated_at = datetime('now')
      `,
      userId,
      token
    );

    return res.json({ ok: true });
  })
);

app.post(
  "/api/send-to-user",
  asyncHandler(async (req, res) => {
    const targetUserId = Number(req.body.targetUserId);
    const message = String(req.body.message || "").trim();

    if (!Number.isInteger(targetUserId) || targetUserId <= 0) {
      console.log("[SEND-USER] targetUserId inválido");
      return res.status(400).json({ error: "targetUserId inválido." });
    }
    if (!message) {
      console.log("[SEND-USER] mensaje vacío");
      return res.status(400).json({ error: "Mensaje requerido." });
    }

    const payload = {
      toUserId: targetUserId,
      message,
      at: new Date().toISOString(),
    };
    const socketId = userToSocket.get(targetUserId);
    if (socketId) {
      io.to(socketId).emit("private-message", payload);
      console.log(
        `[SEND-USER] ok socket userId=${targetUserId} socketId=${socketId} msg="${message}"`
      );
      return res.json({ ok: true, delivery: "socket", socketId });
    }

    const pushResult = await sendPushToUser({
      targetUserId,
      message,
      at: payload.at,
    });
    if (pushResult.sentCount > 0) {
      console.log(
        `[SEND-USER] ok push userId=${targetUserId} sent=${pushResult.sentCount} msg="${message}"`
      );
      return res.json({
        ok: true,
        delivery: "push",
        sentCount: pushResult.sentCount,
      });
    }

    console.log(
      `[SEND-USER] sin entrega userId=${targetUserId} reason=${pushResult.reason}`
    );
    return res.status(404).json({
      error: "Usuario no conectado y sin token push registrado.",
    });
  })
);

app.post(
  "/api/send-to-socket",
  asyncHandler(async (req, res) => {
    const socketId = String(req.body.socketId || "").trim();
    const message = String(req.body.message || "").trim();

    if (!socketId) {
      console.log("[SEND-SOCKET] socketId vacío");
      return res.status(400).json({ error: "socketId requerido." });
    }
    if (!message) {
      console.log("[SEND-SOCKET] mensaje vacío");
      return res.status(400).json({ error: "Mensaje requerido." });
    }

    if (!io.sockets.sockets.has(socketId)) {
      console.log(`[SEND-SOCKET] socket no conectado ${socketId}`);
      return res.status(404).json({ error: "Socket no conectado." });
    }

    io.to(socketId).emit("private-message", {
      toSocketId: socketId,
      message,
      at: new Date().toISOString(),
    });

    console.log(`[SEND-SOCKET] ok socketId=${socketId} msg="${message}"`);
    return res.json({ ok: true });
  })
);

app.use((err, req, res, next) => {
  console.error("Error:", err);
  res.status(500).json({ error: "Error interno del servidor." });
});

io.on("connection", (socket) => {
  console.log(`[SOCKET] conectado socketId=${socket.id}`);
  socket.emit("socket-id", { socketId: socket.id });

  socket.on("register-socket", (payload) => {
    const userId = Number(payload && payload.userId);
    if (!Number.isInteger(userId) || userId <= 0) {
      console.log("[SOCKET] register-socket inválido");
      socket.emit("error-message", "userId inválido.");
      return;
    }

    const previousSocketId = userToSocket.get(userId);
    if (previousSocketId && previousSocketId !== socket.id) {
      socketToUser.delete(previousSocketId);
      console.log(
        `[SOCKET] userId=${userId} reemplaza socketId=${previousSocketId}`
      );
    }

    userToSocket.set(userId, socket.id);
    socketToUser.set(socket.id, userId);
    console.log(`[SOCKET] registrado userId=${userId} socketId=${socket.id}`);
    socket.emit("registered", { userId });
  });

  socket.on("disconnect", () => {
    const userId = socketToUser.get(socket.id);
    if (userId) {
      userToSocket.delete(userId);
      socketToUser.delete(socket.id);
      console.log(`[SOCKET] desconectado userId=${userId} socketId=${socket.id}`);
    } else {
      console.log(`[SOCKET] desconectado socketId=${socket.id}`);
    }
  });
});

async function init() {
  db = await open({
    filename: dbPath,
    driver: sqlite3.Database,
  });

  await db.exec(`
    CREATE TABLE IF NOT EXISTS users (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      username TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      created_at TEXT DEFAULT (datetime('now'))
    )
  `);

  await db.exec(`
    CREATE TABLE IF NOT EXISTS device_tokens (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL,
      token TEXT NOT NULL UNIQUE,
      updated_at TEXT DEFAULT (datetime('now'))
    )
  `);
  console.log(`[DB] SQLite listo en ${dbPath}`);
}

init()
  .then(() => {
    server.listen(PORT, () => {
      console.log(`Servidor listo en http://localhost:${PORT}`);
    });
  })
  .catch((err) => {
    console.error("Error inicializando la base de datos:", err);
    process.exit(1);
  });
