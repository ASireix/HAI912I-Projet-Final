#pragma once
// =====================================================================
//  led_control.h — État de la LED RGB, couleur, mode auto et seuil
// =====================================================================
#include <Arduino.h>
#include <math.h>
#include "config.h"
#include "sensors.h"

enum LedColor { COLOR_RED = 1, COLOR_GREEN = 2, COLOR_BLUE = 3 };

struct Threshold {
  int   sensorId;   // capteur surveillé
  float value;      // valeur seuil
  bool  onAbove;    // true : allume au-dessus du seuil, false : en dessous
};

bool      ledOn    = false;
LedColor  ledColor = COLOR_GREEN;
bool      autoMode = false;
bool      vibrationAlertActive = false;
Threshold threshold = {1, 25.0f, true};

// ---------- Fonctions pures ----------

const char* colorName(LedColor c) {
  switch (c) {
    case COLOR_RED:  return "RED";
    case COLOR_BLUE: return "BLUE";
    default:         return "GREEN";
  }
}

bool parseColor(const char* s, LedColor& out) {
  if (!s) return false;
  if (strcasecmp(s, "RED") == 0)   { out = COLOR_RED;   return true; }
  if (strcasecmp(s, "GREEN") == 0) { out = COLOR_GREEN; return true; }
  if (strcasecmp(s, "BLUE") == 0)  { out = COLOR_BLUE;  return true; }
  return false;
}

// Décision avec hystérésis : évite le clignotement autour du seuil
bool decideLed(bool current, float value, float thr, bool onAbove, float hyst) {
  if (isnan(value)) return current;                 // lecture invalide : on ne change rien
  bool high = value > thr + hyst;
  bool low  = value < thr - hyst;
  if (onAbove) { if (high) return true;  if (low) return false; }
  else         { if (low)  return true;  if (high) return false; }
  return current;                                   // dans la zone morte
}

// ---------- Matériel ----------

void writePin(int pin, bool on) {
  digitalWrite(pin, (on ^ LED_COMMON_ANODE) ? HIGH : LOW);
}

void applyLed() {
  const bool outputOn = vibrationAlertActive || ledOn;
  const LedColor outputColor = vibrationAlertActive ? COLOR_RED : ledColor;
  writePin(PIN_LED_R, outputOn && outputColor == COLOR_RED);
  writePin(PIN_LED_G, outputOn && outputColor == COLOR_GREEN);
  writePin(PIN_LED_B, outputOn && outputColor == COLOR_BLUE);
}

void setLed(bool on)          { ledOn = on;    applyLed(); }
void setLedColor(LedColor c)  { ledColor = c;  applyLed(); }

void ledInit() {
  pinMode(PIN_LED_R, OUTPUT);
  pinMode(PIN_LED_G, OUTPUT);
  pinMode(PIN_LED_B, OUTPUT);
  applyLed();
}

// Appelée après chaque mise à jour des capteurs
void updateAuto() {
  if (!autoMode) return;
  Sensor* s = findSensor(threshold.sensorId);
  if (!s) return;
  bool next = decideLed(ledOn, s->value, threshold.value, threshold.onAbove, HYSTERESIS);
  if (next != ledOn) {
    setLed(next);
    Serial.printf("[AUTO] LED -> %s (valeur=%.2f, seuil=%.2f)\n", next ? "ON" : "OFF", s->value, threshold.value);
  }
}
