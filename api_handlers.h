#pragma once
// =====================================================================
//  api_handlers.h — Serveur HTTP et routes de l'API REST (JSON)
// =====================================================================
#include <WebServer.h>
#include <ArduinoJson.h>   // v7
#include "sensors.h"
#include "led_control.h"

WebServer server(80);

// ---------- Utilitaires ----------

void logRequest(int code) {
  const char* m = server.method() == HTTP_GET ? "GET" :
                  server.method() == HTTP_POST ? "POST" :
                  server.method() == HTTP_OPTIONS ? "OPTIONS" : "OTHER";
  Serial.printf("[HTTP][%lums] %s %s -> %d\n", millis(), m, server.uri().c_str(), code);
}

void addCors() {
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.sendHeader("Access-Control-Allow-Methods", "GET, POST, OPTIONS");
  server.sendHeader("Access-Control-Allow-Headers", "Content-Type");
}

void sendJson(int code, JsonDocument& doc) {
  String out;
  serializeJson(doc, out);
  addCors();
  server.send(code, "application/json", out);
  logRequest(code);
}

void sendError(int code, const char* msg) {
  JsonDocument doc;
  doc["error"] = msg;
  sendJson(code, doc);
}

void setFloat(JsonObject o, const char* key, float v) {
  if (isnan(v)) o[key] = nullptr;
  else          o[key] = roundf(v * 100) / 100.0f;
}

// Lit et valide le corps JSON. Retourne false (et répond 400) si invalide.
bool parseBody(JsonDocument& doc) {
  if (!server.hasArg("plain")) { sendError(400, "Missing JSON body"); return false; }
  DeserializationError err = deserializeJson(doc, server.arg("plain"));
  if (err) { sendError(400, "Malformed JSON"); return false; }
  return true;
}

void fillSensor(JsonObject o, const Sensor& s) {
  o["id"] = s.id;
  o["name"] = s.name;
  o["type"] = s.type;
  o["unit"] = s.unit;
  setFloat(o, "value", s.value);
  o["timestamp"] = s.ts;
}

void fillLed(JsonObject o) {
  o["state"] = ledOn ? "ON" : "OFF";
  o["color"] = colorName(ledColor);
  o["mode"]  = autoMode ? "AUTO" : "MANUAL";
}

void fillThreshold(JsonObject o) {
  o["sensor_id"] = threshold.sensorId;
  o["value"]     = threshold.value;
  o["direction"] = threshold.onAbove ? "above" : "below";
  o["hysteresis"] = HYSTERESIS;
  o["auto_mode"] = autoMode;
}

// ---------- Handlers ----------

// GET /api/status
void handleStatus() {
  JsonDocument doc;
  JsonObject root = doc.to<JsonObject>();
  root["version"]   = FW_VERSION;
  root["uptime_ms"] = millis();
  root["wifi_ip"]   = WiFi.localIP().toString();
  root["wifi_rssi"] = WiFi.RSSI();
  root["free_heap"] = ESP.getFreeHeap();
  fillLed(root["led"].to<JsonObject>());
  fillThreshold(root["threshold"].to<JsonObject>());
  sendJson(200, doc);
}

// GET /api/sensors
void handleSensors() {
  JsonDocument doc;
  JsonArray arr = doc["sensors"].to<JsonArray>();
  for (int i = 0; i < SENSOR_COUNT; i++) fillSensor(arr.add<JsonObject>(), sensors[i]);
  sendJson(200, doc);
}

// GET /api/sensor?id=X
void handleSensor() {
  if (!server.hasArg("id")) return sendError(400, "Missing parameter: id");
  Sensor* s = findSensor(server.arg("id").toInt());
  if (!s) return sendError(404, "Sensor not found");
  JsonDocument doc;
  fillSensor(doc.to<JsonObject>(), *s);
  sendJson(200, doc);
}

// GET /api/led
void handleGetLed() {
  JsonDocument doc;
  fillLed(doc.to<JsonObject>());
  sendJson(200, doc);
}

// POST /api/led   {"state": "on" | "off" | "toggle"}  -> passe en mode manuel
void handlePostLed() {
  JsonDocument body;
  if (!parseBody(body)) return;
  const char* st = body["state"];
  if (!st) return sendError(400, "Missing field: state");

  if      (strcasecmp(st, "on") == 0)     setLed(true);
  else if (strcasecmp(st, "off") == 0)    setLed(false);
  else if (strcasecmp(st, "toggle") == 0) setLed(!ledOn);
  else return sendError(400, "state must be on, off or toggle");

  autoMode = false;
  JsonDocument doc;
  fillLed(doc.to<JsonObject>());
  sendJson(200, doc);
}

// POST /api/led/color   {"color": "RED" | "GREEN" | "BLUE"}
void handlePostColor() {
  JsonDocument body;
  if (!parseBody(body)) return;
  LedColor c;
  if (!parseColor(body["color"], c)) return sendError(400, "color must be RED, GREEN or BLUE");
  setLedColor(c);
  JsonDocument doc;
  fillLed(doc.to<JsonObject>());
  sendJson(200, doc);
}

// GET /api/threshold
void handleGetThreshold() {
  JsonDocument doc;
  fillThreshold(doc.to<JsonObject>());
  sendJson(200, doc);
}

// POST /api/threshold  {"sensor_id":1, "value":25, "direction":"above", "enabled":true}
void handlePostThreshold() {
  JsonDocument body;
  if (!parseBody(body)) return;

  if (!body["value"].is<float>()) return sendError(400, "Missing or invalid field: value");
  int id = body["sensor_id"] | threshold.sensorId;
  if (!findSensor(id)) return sendError(404, "Sensor not found");

  float v = body["value"];
  if (v < -50 || v > 150) return sendError(400, "value out of range [-50, 150]");

  const char* dir = body["direction"] | (threshold.onAbove ? "above" : "below");
  if (strcasecmp(dir, "above") != 0 && strcasecmp(dir, "below") != 0)
    return sendError(400, "direction must be above or below");

  threshold.sensorId = id;
  threshold.value    = v;
  threshold.onAbove  = strcasecmp(dir, "above") == 0;
  autoMode = body["enabled"] | true;
  updateAuto();

  JsonDocument doc;
  fillThreshold(doc.to<JsonObject>());
  sendJson(200, doc);
}

// Routes inconnues + pré-requêtes CORS (OPTIONS)
void handleNotFound() {
  if (server.method() == HTTP_OPTIONS) {
    addCors();
    server.send(204);
    logRequest(204);
    return;
  }
  sendError(404, "Route not found");
}

void apiInit() {
  server.on("/api/status",    HTTP_GET,  handleStatus);
  server.on("/api/sensors",   HTTP_GET,  handleSensors);
  server.on("/api/sensor",    HTTP_GET,  handleSensor);
  server.on("/api/led",       HTTP_GET,  handleGetLed);
  server.on("/api/led",       HTTP_POST, handlePostLed);
  server.on("/api/led/color", HTTP_POST, handlePostColor);
  server.on("/api/threshold", HTTP_GET,  handleGetThreshold);
  server.on("/api/threshold", HTTP_POST, handlePostThreshold);
  server.onNotFound(handleNotFound);
  server.begin();
  Serial.println("[HTTP] Serveur demarre sur le port 80");
}
