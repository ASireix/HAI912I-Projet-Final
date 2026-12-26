// =====================================================================
//  TTGO_IoT.ino — Contrôleur principal
//  API REST sur ESP32 TTGO T-Display : capteurs (température, lumière, vibrations)
//  et LED RGB pilotable (manuel / automatique par seuil).
// =====================================================================
#include "config.h"
#include "secrets.h"
#include "sensors.h"
#include "led_control.h"
#include "wifi_manager.h"
#include "buttons.h"
#include "api_handlers.h"
#include "display.h"
#include "tests.h"

unsigned long lastSensorRead = 0;
unsigned long lastDisplay = 0;
unsigned long lastVibration = 0;

void setup() {
  Serial.begin(115200);
  delay(200);
  analogReadResolution(12);

  runUnitTests();      // logique validée avant tout accès matériel

  ledInit();
  buttonsInit();
  displayInit();
  wifiInit();
  apiInit();
  vibrationInit();
  lastSensorRead = millis();
  updateSensors();
}

// Boucle non bloquante : aucune attente, tout est cadencé par millis()
void loop() {
  unsigned long now = millis();

  if (pollVibration()) {
    lastVibration = now;
    if (!vibrationAlertActive) {
      vibrationAlertActive = true;
      applyLed();
      displayPainFace();
    }
  }
  if (vibrationAlertActive && now - lastVibration >= VIBRATION_ALERT_MS) {
    vibrationAlertActive = false;
    applyLed();
    tft.fillScreen(TFT_BLACK);
    displayUpdate();
    lastDisplay = now;
  }

  wifiLoop(now);
  server.handleClient();
  buttonsLoop(now);

  if (now - lastSensorRead >= SENSOR_PERIOD_MS) {
    lastSensorRead = now;
    updateSensors();
    updateAuto();
  }

  if (!vibrationAlertActive && now - lastDisplay >= DISPLAY_PERIOD_MS) {
    lastDisplay = now;
    displayUpdate();
  }
}
