#pragma once
// =====================================================================
//  sensors.h — Acquisition, filtrage et conversion des capteurs
// =====================================================================
#include <Arduino.h>
#include <math.h>
#include "config.h"

struct Sensor {
  int id;
  const char* name;
  const char* type;
  const char* unit;
  float value;          // NAN si lecture invalide
  unsigned long ts;     // ms depuis le démarrage
};

constexpr int VIBRATION_SENSOR_ID = 3;
Sensor sensors[] = {
  {1, "temp_1",  "temperature", "C", NAN, 0},
  {2, "light_1", "light",       "%", NAN, 0},
  {VIBRATION_SENSOR_ID, "vibration_1", "vibration", "", NAN, 0},
};
const int SENSOR_COUNT = sizeof(sensors) / sizeof(sensors[0]);

portMUX_TYPE vibrationMux = portMUX_INITIALIZER_UNLOCKED;
volatile bool vibrationPending = false;
bool vibrationSinceRead = false;

void IRAM_ATTR onVibration() {
  portENTER_CRITICAL_ISR(&vibrationMux);
  vibrationPending = true;
  portEXIT_CRITICAL_ISR(&vibrationMux);
}

void vibrationInit() {
  pinMode(PIN_VIBRATION, INPUT_PULLUP);
  attachInterrupt(digitalPinToInterrupt(PIN_VIBRATION), onVibration, FALLING);
}

bool takeVibration() {
  // Lire et réinitialiser ensemble, pour préserver les fronts concurrents.
  portENTER_CRITICAL(&vibrationMux);
  bool pending = vibrationPending;
  vibrationPending = false;
  portEXIT_CRITICAL(&vibrationMux);
  return pending;
}

bool pollVibration() {
  const bool detected = takeVibration();
  vibrationSinceRead |= detected;
  return detected;
}

// ---------- Fonctions de conversion pures (testables sans matériel) ----------

// NTC : R_ntc = R_fixed * V / (Vref - V), puis équation Beta
float ntcCelsiusFromMv(float mv) {
  if (mv <= 0 || mv >= VREF_MV) return NAN;          // capteur débranché / court-circuit
  float r = NTC_R_FIXED * mv / (VREF_MV - mv);
  float invT = 1.0f / (NTC_T_NOMINAL + 273.15f) + logf(r / NTC_R_NOMINAL) / NTC_BETA;
  return 1.0f / invT - 273.15f;
}

// TMP36 : 500 mV à 0 °C, 10 mV/°C
float tmp36CelsiusFromMv(float mv) {
  return (mv - 500.0f) / 10.0f;
}

// LDR (montage : 3.3V -- LDR -- ADC -- R_fixe -- GND) : plus de lumière => tension plus haute
float lightPercentFromMv(float mv) {
  return constrain(mv / VREF_MV * 100.0f, 0.0f, 100.0f);
}

// ---------- Lecture matérielle ----------

float readAvgMv(int pin) {
  long sum = 0;
  for (int i = 0; i < SENSOR_SAMPLES; i++) sum += analogReadMilliVolts(pin);  // calibré
  return sum / (float)SENSOR_SAMPLES;
}

Sensor* findSensor(int id) {
  for (int i = 0; i < SENSOR_COUNT; i++)
    if (sensors[i].id == id) return &sensors[i];
  return nullptr;
}

void updateSensors() {
  unsigned long now = millis();

  const bool detected = vibrationSinceRead;
  vibrationSinceRead = false;
  Sensor& vibration = *findSensor(VIBRATION_SENSOR_ID);
  vibration.value = detected ? 1.0f : 0.0f;
  vibration.ts = now;

  float tMv = readAvgMv(PIN_TEMP);
#if TEMP_SENSOR_TYPE == TEMP_SENSOR_NTC
  sensors[0].value = ntcCelsiusFromMv(tMv);
#else
  sensors[0].value = tmp36CelsiusFromMv(tMv);
#endif
  sensors[0].ts = now;

  float lMv = readAvgMv(PIN_LIGHT);
  sensors[1].value = lightPercentFromMv(lMv);
  sensors[1].ts = now;

  Serial.printf("[SENSOR] temp=%.2f C (%.0f mV) | light=%.1f %% (%.0f mV) | vibration=%d\n",
                sensors[0].value, tMv, sensors[1].value, lMv, detected ? 1 : 0);
}
