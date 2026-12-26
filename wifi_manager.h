#pragma once
// =====================================================================
//  wifi_manager.h — Connexion et reconnexion Wi-Fi non bloquantes
// =====================================================================
#include <WiFi.h>
#include "config.h"
#include "secrets.h"

unsigned long lastWifiAttempt = 0;
bool wasConnected = false;

void wifiInit() {
  WiFi.onEvent([](WiFiEvent_t, WiFiEventInfo_t info) {
    Serial.printf("[WIFI] Deconnexion (raison %u)\n",
                  static_cast<unsigned>(info.wifi_sta_disconnected.reason));
  }, ARDUINO_EVENT_WIFI_STA_DISCONNECTED);
  WiFi.onEvent([](WiFiEvent_t) {
    Serial.println("[WIFI] Associe au point d'acces, attente d'une adresse IP");
  }, ARDUINO_EVENT_WIFI_STA_CONNECTED);
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  lastWifiAttempt = millis();
  Serial.printf("[WIFI] Connexion a %s...\n", WIFI_SSID);
}

// À appeler dans loop() : ne bloque jamais (capteurs et LED continuent sans réseau)
void wifiLoop(unsigned long now) {
  bool connected = WiFi.status() == WL_CONNECTED;
  if (connected && !wasConnected) {
    Serial.printf("[WIFI] Connecte, IP = %s\n", WiFi.localIP().toString().c_str());
  }
  if (!connected && wasConnected) Serial.println("[WIFI] Connexion perdue");
  wasConnected = connected;

  if (!connected && now - lastWifiAttempt >= WIFI_RETRY_MS) {
    lastWifiAttempt = now;
    Serial.println("[WIFI] Nouvelle tentative...");
    WiFi.disconnect();
    WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  }
}
