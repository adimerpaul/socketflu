const socketIdEl = document.getElementById("socketId");
const userIdEl = document.getElementById("userId");
const logEl = document.getElementById("log");

const usernameEl = document.getElementById("username");
const passwordEl = document.getElementById("password");
const registerBtn = document.getElementById("registerBtn");
const loginBtn = document.getElementById("loginBtn");

const targetUserIdEl = document.getElementById("targetUserId");
const userMessageEl = document.getElementById("userMessage");
const sendUserBtn = document.getElementById("sendUserBtn");

const targetSocketIdEl = document.getElementById("targetSocketId");
const socketMessageEl = document.getElementById("socketMessage");
const sendSocketBtn = document.getElementById("sendSocketBtn");

let currentUserId = null;
let currentSocketId = null;

function log(message) {
  const line = `[${new Date().toLocaleTimeString()}] ${message}\n`;
  logEl.textContent = line + logEl.textContent;
}

function updateStatus() {
  socketIdEl.textContent = currentSocketId || "-";
  userIdEl.textContent = currentUserId || "-";
}

async function apiPost(url, data) {
  const res = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(data),
  });
  const payload = await res.json().catch(() => ({}));
  if (!res.ok) {
    const message = payload.error || "Error inesperado.";
    throw new Error(message);
  }
  return payload;
}

registerBtn.addEventListener("click", async () => {
  try {
    const username = usernameEl.value.trim();
    const password = passwordEl.value;
    const data = await apiPost("/api/register", { username, password });
    currentUserId = data.userId;
    socket.emit("register-socket", { userId: currentUserId });
    updateStatus();
    log(`Registrado como ${data.username} (id ${data.userId}).`);
  } catch (err) {
    log(`Registro falló: ${err.message}`);
  }
});

loginBtn.addEventListener("click", async () => {
  try {
    const username = usernameEl.value.trim();
    const password = passwordEl.value;
    const data = await apiPost("/api/login", { username, password });
    currentUserId = data.userId;
    socket.emit("register-socket", { userId: currentUserId });
    updateStatus();
    log(`Login ok: ${data.username} (id ${data.userId}).`);
  } catch (err) {
    log(`Login falló: ${err.message}`);
  }
});

sendUserBtn.addEventListener("click", async () => {
  try {
    const targetUserId = Number(targetUserIdEl.value);
    const message = userMessageEl.value.trim();
    const data = await apiPost("/api/send-to-user", {
      targetUserId,
      message,
    });
    log(`Enviado a userId ${targetUserId} (socket ${data.socketId}).`);
  } catch (err) {
    log(`Envio a usuario falló: ${err.message}`);
  }
});

sendSocketBtn.addEventListener("click", async () => {
  try {
    const socketId = targetSocketIdEl.value.trim();
    const message = socketMessageEl.value.trim();
    await apiPost("/api/send-to-socket", { socketId, message });
    log(`Enviado a socket ${socketId}.`);
  } catch (err) {
    log(`Envio a socket falló: ${err.message}`);
  }
});

const socket = io();

socket.on("connect", () => {
  currentSocketId = socket.id;
  updateStatus();
  log(`Socket conectado: ${socket.id}`);
});

socket.on("socket-id", (payload) => {
  if (payload && payload.socketId) {
    currentSocketId = payload.socketId;
    updateStatus();
  }
});

socket.on("registered", (payload) => {
  if (payload && payload.userId) {
    log(`Socket registrado para userId ${payload.userId}.`);
  }
});

socket.on("private-message", (payload) => {
  const message = payload && payload.message ? payload.message : "(sin mensaje)";
  log(`Mensaje privado: ${message}`);
});

socket.on("error-message", (msg) => {
  log(`Socket error: ${msg}`);
});
